extends CharacterBody2D
## Isolated integration helper. Source pose limitations remain in the catalog.
var metadata: Dictionary={}
var sprite:=AnimatedSprite2D.new()
var pigment:=ShaderMaterial.new()
var species:="fox"
var age:=0.0
var color_strength:=1.0
var direction:=1.0
var manual:=false
func configure(row: Dictionary,display_height: float=90.0) -> void:
 metadata=row.duplicate(true)
 species=str(row.asset_id).split(".")[3]
 sprite.sprite_frames=load(row.runtime_path)
 var dims: Array=row.dimensions
 sprite.centered=false
 sprite.offset=-Vector2(float(dims[0])*float(row.pivot[0]),float(dims[1])*float(row.pivot[1]))
 sprite.scale=Vector2.ONE*display_height/maxf(1.0,float(dims[1])-32.0)
 pigment.shader=load("res://assets/runtime/m4b/effects/progressive.gdshader")
 sprite.material=pigment
 add_child(sprite)
 sprite.frame_changed.connect(update_layers)
 sprite.animation_changed.connect(update_layers)
 var names:=sprite.sprite_frames.get_animation_names()
 sprite.play("idle" if "idle" in names else "walk" if "walk" in names else names[0])
 update_layers()
 var collision:=CollisionShape2D.new()
 var shape:=CapsuleShape2D.new()
 shape.radius=9.0
 shape.height=28.0
 collision.shape=shape
 collision.rotation=PI/2.0
 collision.position=Vector2(0,-5)
 add_child(collision)
func set_state(state: String) -> bool:
 if sprite.sprite_frames==null or not sprite.sprite_frames.has_animation(state):return false
 sprite.play(state)
 update_layers()
 return true
func update_layers() -> void:
 if metadata.is_empty():return
 var layers: Array=metadata.technical.frame_color_layers.get(str(sprite.animation),[])
 if layers.is_empty():return
 var item: Dictionary=layers[mini(sprite.frame,layers.size()-1)]
 pigment.set_shader_parameter("line_texture",load(item.line))
 pigment.set_shader_parameter("mask_texture",load(item.mask))
 pigment.set_shader_parameter("color_strength",color_strength)
func _physics_process(delta: float) -> void:
 age+=delta
 if manual:
  velocity=Input.get_vector("ui_left","ui_right","ui_up","ui_down")*120.0
  if absf(velocity.x)>1.0:direction=signf(velocity.x)
  if velocity.length()>1.0:set_state("walk")
  elif sprite.animation==&"walk":set_state("idle")
  move_and_slide()
 # Body breathing/hover complements authored poses; never called a full walk cycle.
 var hover:=species in ["bee","dragonfly","butterfly"]
 sprite.position.y=sin(age*(5.0 if hover else 2.0))*(2.4 if hover else 0.6)
 sprite.scale.x=absf(sprite.scale.x)*direction
 update_layers()
