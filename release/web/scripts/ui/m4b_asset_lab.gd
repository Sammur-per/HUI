extends Node2D
## F6-only pack fixture, no formal world, save or AI integration.
const PackScript=preload("res://scripts/core/m4b_assets.gd")
const ActorScript=preload("res://scripts/ui/m4b_actor.gd")
var pack=PackScript.new()
var stage:=Node2D.new()
var actors: Array=[]
var title:=Label.new()
var detail:=Label.new()
var area_index:=0
var areas: Array=[]
var phase:=0.0
var scripted_clock:=false
var water: ColorRect
var touch_age:=-1.0
var player: CharacterBody2D
var audio:=AudioStreamPlayer.new()
var clicks:=0
var coloring:=1.0
func _ready() -> void:
 areas=JSON.parse_string(FileAccess.get_file_as_string("res://asset_library/registry/m4b/regions.json"))
 var paper:=Polygon2D.new()
 paper.polygon=PackedVector2Array([Vector2.ZERO,Vector2(1280,0),Vector2(1280,720),Vector2(0,720)])
 paper.color=Color("f1e6ce")
 add_child(paper)
 add_child(stage)
 var backdrop: Node=pack.instantiate("hui.m4b.scenery.day.v1")
 add_child(backdrop)
 move_child(backdrop,1)
 title.position=Vector2(30,18)
 title.add_theme_font_size_override("font_size",27)
 title.add_theme_color_override("font_color",Color("314c4a"))
 add_child(title)
 detail.position=Vector2(30,64)
 detail.add_theme_color_override("font_color",Color("526457"))
 add_child(detail)
 add_child(audio)
 var next:=Button.new()
 next.text="下一区域 / Tab"
 next.position=Vector2(1050,20)
 next.size=Vector2(200,48)
 next.pressed.connect(func():show_area((area_index+1)%areas.size()))
 add_child(next)
 show_area(0)
func clear_stage() -> void:
 for child in stage.get_children():
  stage.remove_child(child)
  child.queue_free()
 actors.clear()
 water=null
 player=null
func picture(id: String,at: Vector2,height: float,strength: float=1.0) -> Sprite2D:
 var row: Dictionary=pack.metadata(id)
 if row.is_empty():return null
 var texture: Texture2D=pack.get_resource(id)
 if texture==null:return null
 var s:=Sprite2D.new()
 s.texture=texture
 s.centered=false
 s.offset=-Vector2(float(row.dimensions[0])*float(row.pivot[0]),float(row.dimensions[1])*float(row.pivot[1]))
 var image:=texture.get_image()
 var used:=image.get_used_rect()
 s.scale=Vector2.ONE*height/maxf(1,float(used.size.y))
 s.position=at
 if row.color_layers.has("line"):
  var mat:=ShaderMaterial.new()
  mat.shader=load("res://assets/runtime/m4b/effects/progressive.gdshader")
  mat.set_shader_parameter("line_texture",load(row.color_layers.line))
  mat.set_shader_parameter("mask_texture",load(row.color_layers.mask))
  mat.set_shader_parameter("color_strength",strength)
  s.material=mat
 stage.add_child(s)
 return s
func actor(species: String,at: Vector2,height: float=65.0) -> CharacterBody2D:
 var row: Dictionary=pack.metadata("hui.m4b.animation."+species+".v1")
 var a:=CharacterBody2D.new()
 a.set_script(ActorScript)
 a.configure(row,height)
 a.position=at
 stage.add_child(a)
 actors.append(a)
 return a
func show_area(index: int) -> void:
 clear_stage()
 area_index=index
 var area: Dictionary=areas[index]
 title.text="洄 HUI · M4-B 素材实验室 · "+str(area.name_zh)
 detail.text="方向键移动 · 1/2/3 着色 · L 聆听 · S 循息 · K 知微 · R 洄归 · 点击水面 · 空格试听\n独立测试；动物关键姿态不等于完整动作；AI 调用关闭。"
 var ground: Node=pack.instantiate("hui.m4b.terrain.procedural.grass.v1")
 ground.position=Vector2(0,320)
 ground.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ground.size=Vector2(1280,400)
 ground.material=ground.material.duplicate()
 ground.material.set_shader_parameter("tile_size",ground.size)
 stage.add_child(ground)
 for i in range(5):
  var tree_id: String= ["hui.m4b.x01.oak.v1","hui.m4b.x01.pine.v1","hui.m4b.tree.ancient.a.v1","hui.m4b.tree.ancient.b.v1","hui.m4b.tree.ancient.c.v1"][i]
  picture(tree_id,Vector2(100+i*260,365),150 if i<2 else 230,.35)
 if area.id=="creek":
  water=pack.instantiate("hui.m4b.stream.r3.v1")
  water.position=Vector2(600,370)
  water.size=Vector2(600,280)
  water.material=water.material.duplicate()
  water.mouse_filter=Control.MOUSE_FILTER_IGNORE
  stage.add_child(water)
 for i in range(area.assets.size()):
  var id: String=area.assets[i]
  var row: Dictionary=pack.metadata(id)
  if row.get("kind")=="texture":
   var h:=60.0
   if row.category=="vegetation":h=110.0 if "tree" in id or "pine" in id or "oak" in id else 55.0
   if "den" in id or "cave" in id:h=140.0
   picture(id,Vector2(130+(i%6)*190,450+(i/6)*125),h,coloring)
 player=actor("fox",Vector2(450,635),85)
 player.manual=true
 for i in range(area.creatures.size()):actor(area.creatures[i],Vector2(650+i*150,615),48)
 var barrier:=StaticBody2D.new()
 barrier.position=Vector2(1050,625)
 var collision:=CollisionShape2D.new()
 var shape:=CapsuleShape2D.new()
 shape.radius=13
 shape.height=88
 collision.shape=shape
 collision.rotation=PI/2.0
 barrier.add_child(collision)
 stage.add_child(barrier)
 picture("hui.rock.large.v1",barrier.position,65)
 var footprint:=Polygon2D.new()
 footprint.color=Color(0.65,0.37,0.25,0.18)
 footprint.polygon=PackedVector2Array([Vector2(-44,-13),Vector2(44,-13),Vector2(44,13),Vector2(-44,13)])
 barrier.add_child(footprint)
 var caption:=Label.new()
 caption.position=Vector2(935,652)
 caption.text="独立碰撞足迹示意"
 caption.add_theme_color_override("font_color",Color("314c4a"))
 stage.add_child(caption)
func trigger_effect(kind: String,at: Vector2) -> void:
 var fx: Node=pack.instantiate("hui.m4b.effect."+kind+".v1")
 fx.position=at
 stage.add_child(fx)
 get_tree().create_timer(3).timeout.connect(func():if is_instance_valid(fx):fx.queue_free())
func touch_water(at: Vector2) -> bool:
 if water==null:return false
 var uv: Vector2=(at-water.position)/water.size
 var center:=.50+.10*sin(uv.x*TAU)+.04*sin(uv.x*TAU*2+.3)
 var width:=.23+.02*sin(uv.x*TAU)
 if uv.x<0 or uv.x>1 or absf(uv.y-center)>width:return false
 water.material.set_shader_parameter("touch_uv",uv)
 touch_age=0
 clicks+=1
 return true
func _process(delta: float) -> void:
 if not scripted_clock:phase+=delta*.45
 if touch_age>=0:touch_age+=delta
 if water!=null:
  water.material.set_shader_parameter("phase",phase)
  water.material.set_shader_parameter("touch_age",touch_age)
func _input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.pressed:
  if touch_water(event.position):get_viewport().set_input_as_handled()
 if event is InputEventScreenTouch and event.pressed:
  if touch_water(event.position):get_viewport().set_input_as_handled()
func _unhandled_input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed:
  match event.keycode:
   KEY_TAB:show_area((area_index+1)%areas.size())
   KEY_1,KEY_2,KEY_3:
    coloring={KEY_1:.22,KEY_2:.6,KEY_3:1.0}[event.keycode]
    show_area(area_index)
   KEY_L:trigger_effect("sound_wave",player.position);player.set_state("listen")
   KEY_S:trigger_effect("scent_flow",player.position);player.set_state("sniff")
   KEY_K:show_knowledge()
   KEY_R:show_return()
   KEY_SPACE:
    audio.stream=pack.get_resource("hui.m4b.audio.original.02_lingting.v1")
    audio.play()
func show_knowledge() -> void:
 var panel:=TextureRect.new()
 panel.texture=pack.get_resource("hui.m4b.x09.fox_sense_0.v1")
 panel.position=Vector2(320,120)
 panel.size=Vector2(640,430)
 panel.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 panel.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 stage.add_child(panel)
 var note:=Label.new()
 note.text="知识插画：科学准确性待核验；按 Tab 返回"
 note.position=Vector2(370,550)
 note.add_theme_color_override("font_color",Color("314c4a"))
 stage.add_child(note)
func show_return() -> void:
 var image:=get_viewport().get_texture().get_image()
 var page: Node=pack.instantiate("hui.m4b.ui.return_journal.v1")
 page.position=Vector2(130,100)
 page.size=Vector2(1000,600)
 stage.add_child(page)
 page.set_experience(ImageTexture.create_from_image(image),["实验室实际区域："+str(areas[area_index].name_zh),"水面触碰次数："+str(clicks)],[])
