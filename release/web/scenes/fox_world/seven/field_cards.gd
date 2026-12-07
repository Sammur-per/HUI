extends Node2D
const SHEET = preload("res://assets/fox_world/field_cards/knowledge_sheet.jpg")
const POINTS = [Vector2(185,118),Vector2(310,154),Vector2(505,181),Vector2(609,251),Vector2(964,139),Vector2(681,211),Vector2(1341,73),Vector2(1340,125),Vector2(1291,175),Vector2(1174,291),Vector2(1370,410),Vector2(822,305),Vector2(750,480),Vector2(851,422),Vector2(185,407)]
const LEFT = [20,325,629,935,1238]
const TOP = [15,353,680]
var forest
var stars:Array[Button]=[]
var found:Dictionary={}
var modal:CanvasLayer
func _ready()->void:
	forest=get_parent()
	z_index=90
	var plate:Sprite2D=forest.get_node("ForestPanorama")
	for i in POINTS.size():
		var button:=Button.new()
		button.flat=true
		button.text="✦"
		button.add_theme_color_override("font_color",Color("#ffdc89"))
		button.add_theme_constant_override("outline_size",3)
		button.add_theme_font_size_override("font_size",42)
		button.custom_minimum_size=Vector2(64,64)
		button.position=plate.to_global(POINTS[i]/Vector2(1536,512)*plate.texture.get_size())-Vector2(32,32)
		button.hide()
		add_child(button)
		stars.append(button)
		found[i]=DirAccess.dir_exists_absolute(marker(i))
		button.pressed.connect(open_card.bind(i))
	var layer:=CanvasLayer.new()
	layer.layer=65
	add_child(layer)
	var hint:=Control.new()
	layer.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hint.modulate.a=0.
	hint.draw.connect(draw_hint.bind(hint))
	guide=hint

var guide:Control
func draw_hint(hint:Control)->void:
	if hint.modulate.a<.01:return
	var v:=hint.size
	var box:=Rect2(v*Vector2(.305,.15),v*Vector2(.39,.145))
	var target:=stars[0].get_global_transform_with_canvas()*(stars[0].size*.5)
	var tip:=target.clamp(Vector2(36,90),v-Vector2(36,40))
	var dir:=box.get_center().direction_to(tip)
	var end:=tip-dir*36.
	var gold:=Color("#ac8747")
	if not box.has_point(tip):
		hint.draw_line(box.get_center(),end,gold,2.,true)
		hint.draw_polyline(PackedVector2Array([end-dir*13.+dir.orthogonal()*6.,end,end-dir*13.-dir.orthogonal()*6.]),gold,2.5,true)
	if tip.distance_to(target)<1.:hint.draw_arc(tip,34.+4.*sin(Time.get_ticks_msec()*.0031),0,TAU,48,gold,2.,true)
	hint.draw_style_box(guide_style,box)
	hint.draw_string(ThemeDB.fallback_font,box.position+Vector2(0,box.size.y*.46),"寻找森林中的第一束微光",HORIZONTAL_ALIGNMENT_CENTER,box.size.x,30,Color("#39493e"))
	hint.draw_string(ThemeDB.fallback_font,box.position+Vector2(0,box.size.y*.83),"靠近并触碰，开启知微。",HORIZONTAL_ALIGNMENT_CENTER,box.size.x,23,Color("#514a39"))

var guide_style:=ChapterStyle.paper()
func marker(i:int)->String:
	return forest.archive.directory+"/field_cards/discovered_%02d"%(i+1)
func _process(delta:float)->void:
	guide.modulate.a=move_toward(guide.modulate.a,1. if forest.awakened and not forest.paused_world and not forest.knowledge_open and not found[0] else 0.,delta*4.)
	guide.queue_redraw()
	queue_redraw()
	for i in stars.size():
		var b:=stars[i]
		var distance:float=forest.player.position.distance_to(b.position+b.size*.5)
		var active:bool=forest.awakened and not forest.paused_world and not forest.knowledge_open and distance<360
		var glow:=1.0-smoothstep(120.,360.,distance)
		var phase:=Time.get_ticks_msec()*.002+i
		var target:=glow*(.77 if found[i] else .73+.27*sin(phase*1.55)) if active else 0.
		b.modulate.a=move_toward(b.modulate.a,target,delta*3.)
		b.visible=active and b.modulate.a>.01
		b.disabled=distance>175
func open_card(i:int)->void:
	if is_instance_valid(modal) or stars[i].disabled or forest.paused_world:return
	if not found[i] and not forest.archive.protected_slot:
		found[i]=DirAccess.make_dir_recursive_absolute(marker(i))==OK
	forest.set_paused(true)
	forest.knowledge_open=true
	forest.overlay.hide()
	modal=CanvasLayer.new()
	modal.layer=96
	add_child(modal)
	var dismiss:=Button.new()
	dismiss.flat=true
	modal.add_child(dismiss)
	dismiss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dismiss.pressed.connect(close_card)
	var rect:=TextureRect.new()
	var atlas:=AtlasTexture.new()
	atlas.atlas=SHEET
	atlas.region=Rect2(LEFT[i%5],TOP[floori(i/5.)],278,249)
	rect.texture=atlas
	rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	var side:=minf(get_viewport_rect().size.y*.87,get_viewport_rect().size.x*.94)
	dismiss.add_child(rect)
	rect.size=Vector2.ONE*side
	rect.position=(get_viewport_rect().size-rect.size)*.5
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var close:=Button.new()
	close.text="×"
	dismiss.add_child(close)
	close.position=rect.position+Vector2(side-15,-14)
	close.pressed.connect(close_card)
func close_card()->void:
	if not is_instance_valid(modal):return
	modal.queue_free()
	modal=null
	forest.knowledge_open=false
	forest.overlay.show()
	forest.set_paused(false)

func _draw()->void:
	if stars.is_empty() or not forest.awakened or forest.paused_world or forest.knowledge_open:return
	var first:bool=not found[0]
	if not first and not forest.gesture.active:return
	var foot:Vector2=forest.player.position
	var nearest:=INF
	var dest:=Vector2.ZERO
	for i in stars.size():
		if found[i]:continue
		var spot:=stars[i].position+stars[i].size*.5
		if spot.distance_to(foot)<nearest:
			nearest=spot.distance_to(foot)
			dest=spot
		if first:break
	if nearest==INF:return
	if nearest<32.:return
	var direction:=foot.direction_to(dest)
	var time:=Time.get_ticks_msec()*.001
	var length:=minf(nearest-24.,235.)
	var rim:=Color("#66451ef0")
	var core:=Color("#ffe69b")
	for strand in 2:
		var points:=PackedVector2Array()
		var t:=fmod(time*.58+strand*.5,1.)
		for j in 18:
			var u:=t*.64+j*.019
			points.append(foot+direction*(24.+u*length)+direction.orthogonal()*sin(u*7.-time*2.)*9.)
		draw_polyline(points,rim,8.,true)
		draw_polyline(points,core,4.5,true)
		var head:=points[-1]
		var tangent:=points[-3].direction_to(head)
		var wing:=minf(12.,length*.15)
		var arrow:=PackedVector2Array([head-tangent*wing+tangent.orthogonal()*wing*.6,head,head-tangent*wing-tangent.orthogonal()*wing*.6])
		draw_polyline(arrow,rim,8.,true)
		draw_polyline(arrow,Color("#fff5c9"),4.5,true)