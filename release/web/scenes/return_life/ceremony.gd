extends CanvasLayer
## Four acts use only the frozen visit list and captured views, never invented events.
var forest:Node
var stage_label:Label
var picture:TextureRect
var paper:TextureRect
var music:AudioStreamPlayer
var phase:=""
var sound_levels:Array=[]

class ReturnRipples extends Control:
	var progress:=0.0
	func _draw()->void:
		var centre:=size*.5
		for i in 4:
			var u:=clampf(progress-float(i)*.10,0.0,1.0)
			if u>0.0 and u<1.0:
				draw_arc(centre,lerpf(size.length()*.56,5.,u),0,TAU,180,Color(.31,.39,.35,sin(u*PI)*.25),1.2,true)

func begin(owner_forest:Node)->void:
	forest=owner_forest
	layer=90
	var view:=Control.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(view)
	view.mouse_filter=Control.MOUSE_FILTER_STOP
	paper=TextureRect.new()
	paper.texture=preload("res://assets/ui/entrance_v2/paper.png")
	paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.modulate.a=0
	view.add_child(paper)
	picture=TextureRect.new()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.modulate.a=0
	view.add_child(picture)
	stage_label=Label.new()
	stage_label.add_theme_font_override("font",preload("res://assets/ui/fonts/NotoSerifSC.ttf"))
	stage_label.add_theme_font_size_override("font_size",28)
	stage_label.add_theme_color_override("font_color",Color("#314c4a"))
	stage_label.add_theme_stylebox_override("normal",preload("res://scripts/ui/chapter_style.gd").paper())
	stage_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	stage_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	stage_label.offset_top=-86
	stage_label.offset_bottom=-24
	view.add_child(stage_label)
	music=AudioStreamPlayer.new()
	music.stream=preload("res://assets/runtime/m4b/audio/original/08_huigui_V3.wav")
	music.bus="HuiMusic"
	add_child(music)
	MusicService.silence(.8)
	music.play()
	set_phase("辞别")
	for node in forest.find_children("*","AudioStreamPlayer2D",true,false):
		sound_levels.append([node,node.volume_db])
		var fade:=create_tween()
		fade.tween_property(node,"volume_db",-54.0,2.8)

func set_phase(value:String)->void:
	phase=value
	stage_label.text=value
	set_meta("return_phase",value)
	forest.set_meta("return_phase",value)
	print("HUI_RETURN_PHASE ",value)

func play_recollection(visits:Array,last_frame:Image,slot:String)->void:
	set_phase("展卷")
	var frames:Array[Texture2D]=[]
	for region:String in visits:
		var path:=slot+"/studies/"+region+".jpg"
		if FileAccess.file_exists(path):
			var image:=Image.load_from_file(path)
			if image and not image.is_empty():frames.append(ImageTexture.create_from_image(image))
	if frames.is_empty():frames.append(ImageTexture.create_from_image(last_frame))
	# Every recalled picture belongs to an actually visited region; no stock journey.
	var seconds:=12.0/frames.size()
	for texture in frames:
		picture.texture=texture
		picture.modulate.a=0
		var reveal:=create_tween()
		reveal.tween_property(picture,"modulate:a",1.0,minf(.8,seconds*.3))
		await reveal.finished
		await get_tree().create_timer(maxf(.05,seconds-minf(.8,seconds*.3))).timeout
	set_phase("留痕")
	var ripples:=ReturnRipples.new()
	ripples.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.get_parent().add_child(ripples)
	var fade:=create_tween().set_parallel(true)
	fade.tween_property(picture,"modulate:a",0.0,5.0)
	fade.tween_property(paper,"modulate:a",1.0,5.0)
	fade.tween_method(func(value:float):ripples.progress=value;ripples.queue_redraw(),0.0,1.3,8.0)
	await fade.finished
	stage_label.text="万物各有其生，而归途皆为洄。"
	await get_tree().create_timer(3.0).timeout
	ripples.queue_free()
	set_phase("成记")
	stage_label.text="这一程，留于画卷与手记。"
	await get_tree().create_timer(4.0).timeout
	music.stop()

func restore_sound()->void:
	for row in sound_levels:
		if is_instance_valid(row[0]):row[0].volume_db=row[1]
