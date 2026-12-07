class_name RArtLayerAccess
extends FoxWorldAssetAccess
## Adds scoped layer access to the existing shared cache, no raw-path business API.
func _init(pack: HuiAssetPack, configuration: FoxWorldContracts) -> void:
	super(pack, configuration)

func texture_layers(entity_id: String) -> Dictionary:
	var result := resolve_entity(entity_id)
	if not result.ok:
		return {}
	var row := metadata(result.asset_id)
	if row.kind != "texture":
		return {}
	var layers := {}
	for key: String in ["color", "line", "mask"]:
		var texture := _pack._cached_load(row.color_layers.get(key, ""))
		if not texture is Texture2D:
			return {}
		layers[key] = texture
	return layers
