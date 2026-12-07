extends Control
## Native PNG compositing: the background never contains rotating illustrations.
const FOLDER := "res://assets/ui/entrance_v2/"
const PERIODS := [150.0,110.0,80.0]
const DIRECTIONS := [1.0,-1.0,1.0]
const PAPER := Color("#F1E6CE")
var layout: Dictionary
var canvas: Node2D
var rings: Array[Node2D] = []
var ambient: Array[Dictionary] = []
var pigments: Array[Dictionary] = []
var local_motions: Array[Dictionary] = []
var medallion: Medallion
var effects: Ripples
var clock := 0.0
var ambient_clock := 0.0
var playing := true
var following_prologue := false
var focused := true

class Medallion extends Node2D:
	var phase := 0.0
	func _draw() -> void:
		var breath := sin(phase*TAU/6.1)
		draw_circle(Vector2.ZERO,70.0,Color("#F1E6CE"))
		draw_arc(Vector2.ZERO,69.0*(1.002+breath*0.008),0,TAU,160,Color(0.39,0.33,0.25,0.67+breath*0.10),1.2,true)
		draw_arc(Vector2.ZERO,73.0,0,TAU,160,Color(0.61,0.54,0.43,0.26),0.7,true)
		for y in [-51.0,51.0]:
			draw_line(Vector2(-3,y),Vector2(3,y),Color("#9C896D"),0.8,true)
			draw_line(Vector2(0,y-4),Vector2(0,y+4),Color("#9C896D"),0.8,true)

class Ripples extends Node2D:
	var elapsed := -1.0
	func _draw() -> void:
		if elapsed<0 or elapsed>1.2:
			return
		for i in 3:
			var u := clampf((elapsed-float(i)*0.12)/0.85,0,1)
			if u>0 and u<1:
				draw_arc(Vector2.ZERO,lerpf(70,510,u),0,TAU,180,Color(0.61,0.54,0.43,(1-u)*0.5),1.2,true)

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	layout=JSON.parse_string(FileAccess.get_file_as_string(FOLDER+"layout.json"))
	canvas=Node2D.new()
	canvas.name="IllustrationCanvas"
	add_child(canvas)
	var paper := sprite("paper.png",canvas,Vector2(836,470.5))
	paper.name="PaperBackground"
	var decorations := sprite("decorations.png",canvas,Vector2(836,470.5))
	decorations.name="StaticDecorations"
	var centre := Vector2(layout.center[0],layout.center[1])
	for key in ["outer","middle","inner"]:
		var ring := Node2D.new()
		ring.name=key.capitalize()+"Ring"
		ring.position=centre
		canvas.add_child(ring)
		rings.append(ring)
		# Pigment sits beneath stable ink. No ring-opacity breathing or ink shader.
		for item in layout.objects:
			if item.ring!=key or String(item.colour).is_empty():
				continue
			var colour := sprite(item.id+"-colour.png",ring,Vector2(item.position[0],item.position[1]))
			pigments.append({"node":colour,"period":[37.0,53.0,71.0][pigments.size()%3],"phase":float(pigments.size())*1.81})
		sprite(key+"-line.png",ring,Vector2.ZERO).name="LineArt"
		for item in layout.local_objects:
			if item.ring!=key:
				continue
			var moving := Node2D.new()
			moving.name=String(item.id).capitalize()+"Local"
			moving.position=Vector2(item.position[0],item.position[1])
			ring.add_child(moving)
			# Local pigment and line art share exactly the same transform.
			for pigment in pigments:
				if pigment.node.texture.resource_path.ends_with(item.id+"-colour.png"):
					pigment.node.reparent(moving,false)
					pigment.node.position=Vector2.ZERO
			sprite(item.id+"-local.png",moving,Vector2.ZERO)
			local_motions.append({"node":moving,"id":item.id,"rest":moving.position})
	for item in layout.ambient:
		var node := sprite(item.id,canvas,Vector2(item.position[0],item.position[1]))
		ambient.append({"node":node,"kind":item.kind,"phase":float(item.phase),"period":4.3+float(ambient.size()%6)*0.83})
	medallion=Medallion.new()
	medallion.name="CenterEntrance"
	medallion.position=centre
	canvas.add_child(medallion)
	var title := Label.new()
	title.text="入洄"
	title.position=Vector2(-70,-39)
	title.size=Vector2(140,64)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font",preload("res://assets/ui/fonts/NotoSerifSC.ttf"))
	title.add_theme_font_size_override("font_size",39)
	title.add_theme_color_override("font_color",Color("#64533F"))
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	medallion.add_child(title)
	var subtitle := Label.new()
	subtitle.text="E N T E R"
	subtitle.position=Vector2(-70,20)
	subtitle.size=Vector2(140,30)
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_override("font",preload("res://assets/ui/fonts/NotoSerifSC.ttf"))
	subtitle.add_theme_font_size_override("font_size",15)
	subtitle.add_theme_color_override("font_color",Color("#64533F"))
	subtitle.mouse_filter=Control.MOUSE_FILTER_IGNORE
	medallion.add_child(subtitle)
	effects=Ripples.new()
	effects.name="TransitionEffects"
	effects.position=centre
	canvas.add_child(effects)
	_apply()

func sprite(filename: String,parent: Node,at: Vector2) -> Sprite2D:
	var node := Sprite2D.new()
	node.texture=load(FOLDER+filename)
	node.position=at
	parent.add_child(node)
	return node

func fit(ratio: float) -> void:
	canvas.scale=Vector2.ONE*ratio

func seek(seconds: float) -> void:
	clock=seconds
	ambient_clock=seconds
	_apply()

func prologue_time(seconds: float) -> void:
	following_prologue=true
	var u:=clampf((seconds-43.0)/4.0,0,1)
	# Integral of smoothstep: velocity rises continuously into the live timeline.
	clock=4.0*(u*u*u-0.5*u*u*u*u)
	_apply()

func release_prologue() -> void:
	following_prologue=false

func start_enter() -> void:
	effects.elapsed=0.0

func _process(delta: float) -> void:
	if not playing or not focused or not is_visible_in_tree():
		return
	ambient_clock+=delta
	if not following_prologue:
		clock+=delta
	if effects.elapsed>=0:
		effects.elapsed+=delta
		if effects.elapsed>1.2:effects.elapsed=-1.
		effects.queue_redraw()
	_apply()

func _apply() -> void:
	for i in rings.size():
		rings[i].rotation=fposmod(clock*TAU/PERIODS[i]*DIRECTIONS[i],TAU)
	for item in ambient:
		var cycle := ambient_clock*TAU/float(item.period)+float(item.phase)
		if item.kind=="moon":
			cycle=ambient_clock*TAU/21.0+float(item.phase)*0.25
			item.node.modulate.a=0.86+0.14*sin(cycle)
		elif item.kind=="dot":
			item.node.modulate.a=0.75+0.25*sin(cycle*0.45)
		else:
			item.node.modulate.a=0.775+0.225*sin(cycle)
			item.node.scale=Vector2.ONE*(1.005+0.035*sin(cycle))
	for item in pigments:
		item.node.modulate.a=0.70+0.30*sin(ambient_clock*TAU/float(item.period)+float(item.phase))
	for item in local_motions:
		var node: Node2D=item.node
		if item.id=="butterfly":
			node.scale=Vector2(1,1+sin(ambient_clock*TAU/8.5)*0.025)
		elif item.id=="iris":
			node.rotation=sin(ambient_clock*TAU/11.3)*0.008
		else:
			node.position=item.rest+Vector2(0,sin(ambient_clock*TAU/9.7)*0.7)
	if is_instance_valid(medallion) and medallion.is_visible_in_tree():
		medallion.phase=ambient_clock
		medallion.queue_redraw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		focused=false
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		focused=true
