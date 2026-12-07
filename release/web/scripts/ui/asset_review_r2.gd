extends "res://scripts/ui/asset_final_review.gd"
## Reuses unchanged static assets and collision. Only water art and review sizing differ.
func _ready() -> void:
	super._ready()
	water_material.shader=load("res://scripts/ui/stream_r2.gdshader")
	set_review(1.0,0)

func set_review(scale_factor: float,bg: int) -> void:
	super.set_review(scale_factor,bg)
	# Honor the newly approved minimum sizes instead of repeating Final's 39px flowers.
	for i in [2,3]:
		var minimum: float=45.0 if i==2 else 50.0
		var maximum: float=65.0 if i==2 else 70.0
		var content_height: float=actors[i].texture.get_image().get_used_rect().size.y
		actors[i].scale=Vector2.ONE*clampf(HEIGHTS[i]*scale_factor,minimum,maximum)/content_height
	info.text="HUI / ART REVIEW R2 / WATER PENDING    scale %.2f    flowers 45-65px / rock 50-70px" % scale_factor

func bank_profile_uv(x: float) -> Vector2:
	return Vector2(0.50+0.10*sin(x*TAU)+0.04*sin(x*TAU*2.0+0.3),0.23+0.02*sin(x*TAU))

func water_contains_uv(uv: Vector2) -> bool:
	if uv.x<0.0 or uv.x>1.0 or uv.y<0.0 or uv.y>1.0:
		return false
	var bank:=bank_profile_uv(uv.x)
	var alpha:=1.0-smoothstep(bank.y-0.015,bank.y+0.014,absf(uv.y-bank.x))
	return alpha>0.5

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var uv: Vector2=(event.position-water.position)/water.size
		if water_contains_uv(uv):
			trigger_ripple(uv)
