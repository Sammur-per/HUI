extends Control
const BOOK=preload("res://scripts/core/return_life/volumes.gd")
var key:=""
var observer:=Camera2D.new()
var world:Node
var status:=Label.new()
func _ready()->void:
	key=str(get_tree().get_meta("frozen_volume_id",""))
	MusicService.silence()
	var chrome:=CanvasLayer.new();chrome.layer=100;add_child(chrome)
	var back:=Button.new();back.text="返回收藏";back.position=Vector2(24,24);back.custom_minimum_size=Vector2(150,48);chrome.add_child(back)
	for mode in ["normal","hover","pressed","focus"]:
		var paper:=ChapterStyle.paper()
		if mode=="pressed":paper.bg_color=Color("#e1d3b6")
		back.add_theme_stylebox_override(mode,paper)
	back.add_theme_color_override("font_color",Color("#314c4a"))
	back.pressed.connect(func():get_tree().set_meta("returned_volume",key);get_tree().change_scene_to_file("res://scenes/return_life/gallery.tscn"))
	status.position=Vector2(195,24);status.custom_minimum_size.y=48
	status.add_theme_color_override("font_color",Color("#314c4a"))
	status.add_theme_stylebox_override("normal",ChapterStyle.paper())
	status.text="冻结世界 · 只读回看 · 拖动 / 滚轮缩放";chrome.add_child(status)
	var parts:=BOOK.read_frozen_world(key)
	if parts.is_empty():status.text="本卷没有可用冻结世界；旧画卷与手记保持不变";return
	get_tree().set_meta("frozen_world_parts",parts)
	world=load("res://scenes/fox_world/seven/forest.tscn").instantiate()
	add_child(world)
	for tick in 900:
		if world.get_meta("frozen_world_ready",false):break
		if world.get_meta("frozen_world_error",false):break
		await get_tree().process_frame
	get_tree().remove_meta("frozen_world_parts")
	if not world.get_meta("frozen_world_ready",false):
		world.queue_free();status.text="冻结世界无法恢复；不会修复或改写此卷";return
	stop_world_audio(world)
	world.process_mode=Node.PROCESS_MODE_DISABLED
	world.camera.enabled=false
	add_child(observer);observer.position=parts.world.position;observer.zoom=world.camera.zoom
	observer.make_current()
	print("FROZEN_VIEWER_READY readonly=true volume=",key)
func _input(event:InputEvent)->void:
	if not is_instance_valid(observer) or not observer.is_inside_tree():return
	if event is InputEventMouse and event.position.y<90:return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:observer.position-=event.relative/observer.zoom
	if event is InputEventScreenDrag:observer.position-=event.relative/observer.zoom
	if event is InputEventMagnifyGesture:observer.zoom=(observer.zoom*event.factor).clamp(Vector2(.2,.2),Vector2(3,3))
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:observer.zoom=(observer.zoom*1.15).clamp(Vector2(.2,.2),Vector2(3,3))
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:observer.zoom=(observer.zoom/1.15).clamp(Vector2(.2,.2),Vector2(3,3))
func stop_world_audio(node:Node)->void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:node.stop()
	for child in node.get_children():stop_world_audio(child)
func _exit_tree()->void:
	if is_instance_valid(observer) and observer.get_parent()==null:observer.free()
	if get_tree().has_meta("frozen_world_parts"):get_tree().remove_meta("frozen_world_parts")
