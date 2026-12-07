class_name B2SaveStore
extends FoxWorldSaveStore
## Read compatible R1 v2 saves; write v3 without changing the five-act store.
const SAVE_VERSION := 3
const FORMAT := "hui-b2r1-json-f64-1"
func _read(path:String)->Dictionary:
	if DirAccess.dir_exists_absolute(path):return {"status":"protected","reason":"directory blocks file path"}
	if not FileAccess.file_exists(path):return {"status":"missing"}
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:return {"status":"protected","reason":"unreadable file"}
	if file.get_length()>MAX_BYTES:return {"status":"protected","reason":"size exceeds bounded reader"}
	var parser:=JSON.new()
	if parser.parse(file.get_as_text())!=OK:return {"status":"invalid","reason":"invalid JSON"}
	var value:Variant=parser.data
	if value is Dictionary:
		if value.get("version",0)==1:return {"status":"protected","reason":"legacy save never migrated"}
		if _future_version(value.get("version")):return {"status":"future"}
	var legacy: bool = value is Dictionary and value.get("version") == 2
	var envelope_schema: Dictionary = session.contracts.schemas.save
	if legacy:
		envelope_schema = envelope_schema.duplicate(true)
		envelope_schema.properties.version.enum = [2]
		envelope_schema.properties.format.enum = ["hui-b2r1-json-text-1"]
	if value is Dictionary and value.get("version") in [2, SAVE_VERSION] and value.get("format") not in envelope_schema.properties.format.enum:
		return {"status":"protected","reason":"unknown envelope format"}
	if not FoxWorldContracts.schema_errors(value,envelope_schema,"save").is_empty():return {"status":"invalid","reason":"invalid envelope schema"}
	var inner:=JSON.new()
	if inner.parse(value.state_json)!=OK:return {"status":"invalid","reason":"invalid state JSON"}
	var state:Variant=inner.data
	if state is Dictionary:
		if _future_version(state.get("schema_version")):return {"status":"future"}
		if state.get("world_version")!="fox-b2r1-v1" or state.get("asset_version")!="m4b-029b3fd" or state.get("layout_sha256")!=session.contracts.layout_sha:return {"status":"protected","reason":"content version/manifest needs explicit migration"}
	if value.state_json.sha256_text()!=value.checksum:return {"status":"invalid","reason":"checksum mismatch"}
	if not state is Dictionary or state.get("schema_version") != value.version:
		return {"status":"invalid","reason":"inconsistent envelope/session version"}
	if legacy:
		var legacy_schema: Dictionary = session.contracts.schemas.session.duplicate(true)
		legacy_schema.properties.schema_version.enum = [2]
		legacy_schema.properties.observed_entities.maxItems = 64
		if not FoxWorldContracts.schema_errors(state,legacy_schema,"state").is_empty():
			return {"status":"invalid","reason":"invalid v2 session"}
		state.schema_version = SAVE_VERSION
	else:
		_transform_numbers(state,session.contracts.schemas.session,false)
	if not FoxWorldContracts.schema_errors(state,session.contracts.schemas.session,"state").is_empty():return {"status":"invalid","reason":"invalid session schema"}
	for row:Dictionary in state.knowledge_records:
		if session.contracts.verified_pair(row.entity_instance_id,row.knowledge_id).is_empty():return {"status":"protected","reason":"knowledge review needs revalidation"}
	var errors:=session.contracts.validate_session(state)
	if not errors.is_empty():
		if legacy and errors==["session: contact/observation references differ"]:
			return {"status":"protected","reason":"v2 reference discrepancy requires review"}
		return {"status":"invalid","reason":"invalid session references"}
	return {"status":"valid","state":FoxWorldContracts.normalize(state,session.contracts.schemas.session)}

# Transform only schema-declared numbers. In v3 fractional binary64 values carry
# their eight little-endian bytes inside the checksummed JSON. Arrays retain order.
static func _transform_numbers(value: Variant, schema: Dictionary, writing: bool) -> Variant:
	if value is Dictionary:
		var properties: Dictionary = schema.get("properties", {})
		for key in value:
			if properties.has(key):
				value[key] = _transform_numbers(value[key], properties[key], writing)
	elif value is Array:
		var item_schema: Dictionary = schema.get("items", {})
		for index in value.size():
			value[index] = _transform_numbers(value[index], item_schema, writing)
	elif schema.get("type") is String and schema.type == "number":
		if writing and value is float and (value != floor(value) or absf(value) > 9007199254740991.0):
			var bytes := PackedByteArray()
			bytes.resize(8)
			bytes.encode_double(0, value)
			return "f64:" + bytes.hex_encode()
		if not writing and value is String and value.begins_with("f64:"):
			var bits: String = value.substr(4)
			if bits.length() == 16 and not bits.begins_with("+") and not bits.begins_with("-") and bits.is_valid_hex_number(false):
				var decoded := bits.hex_decode().decode_double(0)
				if is_finite(decoded):return decoded
	return value

static func _future_version(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value > SAVE_VERSION

func save() -> bool:
	if _busy:
		last_result = {"ok": false, "status": "busy"}
		return false
	if read_only or _path.is_empty():
		return _finish(false, "read_only")
	_busy = true
	var family := _family()
	if _protected_family(family):
		return false
	if family[""].status == "invalid":
		return _finish(false, "invalid_primary_requires_load")
	var state:=session.snapshot()
	var state_errors:=session.contracts.validate_session(state)
	if not state_errors.is_empty():
		return _finish(false,"invalid_session",{"errors":state_errors})
	_transform_numbers(state,session.contracts.schemas.session,true)
	var state_json:=JSON.stringify(state,"",true,true)
	var checksum:=state_json.sha256_text()
	var payload:=JSON.stringify({"version":SAVE_VERSION,"format":FORMAT,"checksum":checksum,"state_json":state_json},"",true,true)
	if payload.to_utf8_buffer().size() > MAX_BYTES:
		return _finish(false, "payload_too_large")
	if DirAccess.make_dir_recursive_absolute(_path.get_base_dir()) != OK:
		return _finish(false, "directory_write_failed")
	var preserved: Array[String] = []
	# Never silently overwrite a stale verified temp or a damaged backup.
	for suffix: String in [".tmp", ".bak"]:
		if family[suffix].status == "invalid" or (suffix == ".tmp" and family[suffix].status == "valid"):
			var kept := _preserve(_path + suffix, "corrupt" if family[suffix].status == "invalid" else "interrupted")
			if kept.is_empty():
				return _finish(false, "preservation_failed")
			preserved.append(kept)
	var temp := _path + ".tmp"
	var file := _open_temp(temp)
	if file == null:
		return _finish(false, "temporary_write_failed")
	file.store_string(payload)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or _read(temp).status != "valid":
		return _finish(false,"temporary_verification_failed",{"reason":_read(temp)})
	var backup := _path + ".bak"
	var moved := false
	if FileAccess.file_exists(_path):
		if _read(_path).status != "valid":
			return _finish(false, "primary_changed_during_save")
		if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup) != OK:
			return _finish(false, "backup_rotation_failed")
		if DirAccess.rename_absolute(_path, backup) != OK:
			return _finish(false, "primary_rotation_failed")
		moved = true
	if _promote_temp(temp, _path) != OK:
		if moved:
			DirAccess.rename_absolute(backup, _path)
		return _finish(false, "promotion_failed")
	return _finish(true, "saved", {"preserved": preserved})

func _open_temp(path: String) -> FileAccess:
	return FileAccess.open(path, FileAccess.WRITE)

func _promote_temp(temp: String, primary: String) -> Error:
	return DirAccess.rename_absolute(temp, primary)
