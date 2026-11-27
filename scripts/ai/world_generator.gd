class_name HUIWorldGenerator
extends Node
signal progress(message: String)
var busy := false
var endpoint := "http://127.0.0.1:8788"

func generate(prompt: String) -> Dictionary:
	if busy:return {"ok":false,"error":"已有世界正在生成。"}
	if prompt.strip_edges().is_empty() or prompt.length()>500:return {"ok":false,"error":"请用500字以内描述想体验的存在。"}
	busy=true
	progress.emit("正在理解身份与规划世界……")
	var request:=HTTPRequest.new()
	request.timeout=155
	request.body_size_limit=262144
	add_child(request)
	var err:=request.request(endpoint+"/api/worlds/generate",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify({"prompt":prompt}))
	if err!=OK:
		request.queue_free();busy=false
		return {"ok":false,"error":"未连接世界生成服务。可另行选择离线示例。"}
	var result: Array=await request.request_completed
	request.queue_free()
	busy=false
	if result[0]!=HTTPRequest.RESULT_SUCCESS:return {"ok":false,"error":"世界生成连接失败或超时。未使用离线内容冒充生成结果。"}
	var parsed: Variant=JSON.parse_string((result[3] as PackedByteArray).get_string_from_utf8())
	if not parsed is Dictionary or not parsed.get("ok",false):
		return {"ok":false,"error":str(parsed.get("message",parsed.get("error","生成失败。"))) if parsed is Dictionary else "生成服务响应无效。"}
	progress.emit("正在检查可达性、动作和体验目标……")
	var checked:=WorldSpec.validate(parsed.get("spec"))
	if not checked.ok:return {"ok":false,"error":"世界校验未通过："+str(checked.errors)}
	if checked.spec.get("provenance",{}).get("source","") != "ai":return {"ok":false,"error":"在线世界来源未通过验证。"}
	return {"ok":true,"spec":checked.spec,"cached":bool(parsed.get("cached",false)),"usage":parsed.get("usage",[])}

func offline_example() -> Dictionary:
	# Explicit opt-in only; the UI must label this as a local example.
	var spec: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/world_engine/offline_fox.json"))
	return WorldSpec.validate(spec)

func follow_up(spec: Dictionary, experience: Dictionary) -> Dictionary:
	if busy:return {"ok":false,"error":"请求正在进行。"}
	busy = true
	var request := HTTPRequest.new()
	request.timeout = 100
	request.body_size_limit = 65536
	add_child(request)
	var error := request.request(endpoint+"/api/worlds/event",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify({"spec":spec,"experience":experience}))
	if error != OK:
		request.queue_free();busy = false
		return {"ok":false,"error":"未连接林间事件服务，可以继续探索。"}
	var response: Array = await request.request_completed
	request.queue_free()
	busy = false
	if response[0] != HTTPRequest.RESULT_SUCCESS:return {"ok":false,"error":"林间事件暂未送达，可以继续探索。"}
	var value: Variant = JSON.parse_string((response[3] as PackedByteArray).get_string_from_utf8())
	if not value is Dictionary or not value.get("ok",false):return {"ok":false,"error":"林间事件服务暂不可用，可以继续探索。","error_code":str(value.get("error","invalid_response")) if value is Dictionary else "invalid_response"}
	var checked := HUIExperienceSpec.validate(value.get("event"),spec)
	if not checked.ok:return {"ok":false,"error":"林间事件未通过检查，原旅程保持不变。"}
	return {"ok":true,"event":checked.event,"usage":value.get("usage",[]),"cached":value.get("cached",false)}
