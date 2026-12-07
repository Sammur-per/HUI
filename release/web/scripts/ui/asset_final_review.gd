extends Node2D
## Independent development fixture. No formal player/save/world code dependencies.
var actors: Array[Sprite2D] = []
var player: CharacterBody2D
var rock: StaticBody2D
var water: ColorRect
var water_material: ShaderMaterial
var clock_seconds := 0.0
var scripted_clock := false
var touch_age := -1.0
var show_collision := true
var backgrounds := [Color("f1e6ce"),Color("d4d9c3"),Color("314c4a")]
var background_color := Color("f1e6ce")
var info: Label
var interaction_count := 0
var collision_overlay: Node2D
const IDS := ["hui.tree.ancient.v1","hui.fox.idle.v1","hui.flower.white.v1","hui.rock.large.v1"]
const POINTS := [Vector2(210,460),Vector2(425,480),Vector2(585,490),Vector2(700,510)]
const HEIGHTS := [160.0,110.0,60.0,70.0]

func texture(id: String) -> ImageTexture:
	return ImageTexture.create_from_image(Image.load_from_file("res://asset_library/processed/final/"+id+"/color.png"))

func _ready() -> void:
	# Low contrast, irregularly spaced treeline, separate from foreground candidates.
	for entry in [[Vector2(85,260),0.43],[Vector2(315,270),0.58],[Vector2(610,240),0.36],[Vector2(760,285),0.50]]:
		var distant:=Sprite2D.new()
		distant.texture=texture("hui.tree.ancient.v1")
		distant.centered=false
		distant.offset=Vector2(-160,-232)
		distant.position=entry[0]
		distant.scale=Vector2.ONE*entry[1]
		distant.modulate=Color(0.85,0.90,0.79,0.16)
		add_child(distant)
	for i in range(4):
		var sprite := Sprite2D.new()
		sprite.texture = texture(IDS[i])
		# Common (160,232) pivot, unmodified canvas, preserve aspect ratio.
		sprite.centered = false
		sprite.offset = Vector2(-160,-232)
		if i==1:
			sprite.offset=Vector2(-195,-232)
		sprite.position = POINTS[i]
		add_child(sprite)
		actors.append(sprite)
	water=ColorRect.new()
	water.position=Vector2(815,240)
	water.size=Vector2(430,300)
	water_material=ShaderMaterial.new()
	water_material.shader=load("res://scripts/ui/final_stream.gdshader")
	water.material=water_material
	add_child(water)
	var stone := Sprite2D.new()
	stone.texture=texture("hui.rock.large.v1")
	stone.scale=Vector2.ONE*0.32
	stone.position=Vector2(978,366)
	add_child(stone)
	rock=StaticBody2D.new()
	rock.position=POINTS[3]+Vector2(0,-12)
	var collision:=CollisionShape2D.new()
	var shape:=CapsuleShape2D.new()
	shape.radius=13
	shape.height=88
	collision.shape=shape
	collision.rotation=PI/2
	rock.add_child(collision)
	add_child(rock)
	collision_overlay=Node2D.new()
	collision_overlay.position=rock.position
	collision_overlay.z_index=20
	var points:=PackedVector2Array()
	for side in range(2):
		for n in range(13):
			var angle: float=-PI/2+float(n)/12*PI+side*PI
			points.append(Vector2(31 if side==0 else -31,0)+Vector2(cos(angle),sin(angle))*13)
	var fill:=Polygon2D.new()
	fill.polygon=points
	fill.color=Color(0.83,0.42,0.16,0.24)
	collision_overlay.add_child(fill)
	var border:=Line2D.new()
	points.append(points[0])
	border.points=points
	border.width=1.5
	border.default_color=Color("b77d55")
	collision_overlay.add_child(border)
	add_child(collision_overlay)
	player=CharacterBody2D.new()
	player.position=POINTS[1]
	var player_collision:=CollisionShape2D.new()
	var circle:=CircleShape2D.new()
	circle.radius=10
	player_collision.shape=circle
	player.add_child(player_collision)
	add_child(player)
	info=Label.new()
	info.position=Vector2(38,24)
	info.add_theme_font_size_override("font_size",22)
	info.add_theme_color_override("font_color",Color("314c4a"))
	add_child(info)
	set_review(1.0,0)
	print("FINAL_REVIEW_READY five assets; collision fixture; stream layers")

func set_review(scale_factor: float,bg: int) -> void:
	background_color=backgrounds[bg]
	collision_overlay.visible=show_collision
	for i in range(4):
		var rect:=actors[i].texture.get_image().get_used_rect()
		actors[i].scale=Vector2.ONE*HEIGHTS[i]/float(rect.size.y)*scale_factor
	info.text="HUI / M4-A FINAL / PENDING REVIEW    scale %.2f    WASD: fox   click water: ripple" % scale_factor
	info.add_theme_color_override("font_color",Color("f1e6ce") if bg==2 else Color("314c4a"))
	queue_redraw()

func set_phase(seconds: float) -> void:
	clock_seconds=seconds
	water_material.set_shader_parameter("phase",TAU*fmod(seconds,12.0)/12.0)

func trigger_ripple(uv: Vector2) -> void:
	touch_age=0.0
	water_material.set_shader_parameter("touch_uv",uv)
	water_material.set_shader_parameter("touch_age",touch_age)
	interaction_count+=1

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and Rect2(water.position,water.size).has_point(event.position):
		var uv: Vector2=(event.position-water.position)/water.size
		var center:=0.50+0.10*sin(uv.x*TAU)+0.04*sin(uv.x*TAU*2.0+0.3)
		if absf(uv.y-center)<0.23:
			trigger_ripple(uv)

func _process(delta: float) -> void:
	if not scripted_clock:
		set_phase(clock_seconds+delta)
		if touch_age>=0.0:
			touch_age+=delta
			water_material.set_shader_parameter("touch_age",touch_age)
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if not scripted_clock:
		var movement:=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		player.velocity=movement.normalized()*140.0
		player.move_and_slide()
		actors[1].position=player.position
		if player.position.distance_to(Vector2(840,410))<45.0 and touch_age<0.0:
			trigger_ripple(Vector2(0.08,0.56))

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),background_color)
	var rng:=RandomNumberGenerator.new()
	rng.seed=12981
	for i in range(180):
		var p:=Vector2(rng.randf_range(20,1250),rng.randf_range(100,680))
		draw_line(p,p+Vector2(rng.randf_range(-3,3),-rng.randf_range(2,6)),Color(0.47,0.52,0.37,0.15),1.0,true)
	for center in [Vector2(200,450),Vector2(580,485),Vector2(700,510)]:
		draw_ellipse_shadow(center)
	if show_collision and rock!=null:
		draw_style_box(collision_style(),Rect2(rock.position-Vector2(44,13),Vector2(88,26)))
	draw_string(ThemeDB.fallback_font,Vector2(38,670),"NORMAL: tree160 / fox110 / flowers60 / rock70 logical px. River is procedural, not source-tile scrolling.",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("a4ad91"))

func draw_ellipse_shadow(point: Vector2) -> void:
	draw_set_transform(point,0,Vector2(1,0.22))
	draw_circle(Vector2.ZERO,46,Color(0.35,0.38,0.29,0.08))
	draw_set_transform(Vector2.ZERO)

func collision_style() -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(0.85,0.5,0.2,0.12)
	style.border_color=Color("b77d55")
	style.set_border_width_all(1)
	style.set_corner_radius_all(13)
	return style
