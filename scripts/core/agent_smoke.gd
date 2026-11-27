extends Node2D

@onready var player: CharacterBody2D = $player
@onready var prompt: Label = $hud/prompt
@onready var result: Label = $hud/result
var collected := false
var interaction_count := 0
const BERRY_POSITION := Vector2(850, 420)

func _ready() -> void:
	print("HUI_AGENT_SCENE_READY")

func _process(_delta: float) -> void:
	var nearby := player.position.distance_to(BERRY_POSITION) < 95.0
	prompt.visible = nearby and not collected
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		if not collected and player.position.distance_to(BERRY_POSITION) < 95.0:
			collected = true
			interaction_count += 1
			result.text = "收起一颗浆果。天黑之前，带一点吃的回去。"
			print("HUI_AGENT_INTERACTION_PASS count=", interaction_count)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("f1e6ce"))
	for i in 65:
		var point := Vector2(55 + (i * 137) % 1170, 165 + (i * 73) % 480)
		draw_line(point, point + Vector2(11, -3), Color("d8cfb8"), 1.0, true)
	draw_rect(Rect2(70, 170, 1140, 460), Color("a4ad91"), false, 2.0)
	for point in [Vector2(170, 230), Vector2(1080, 245), Vector2(220, 580), Vector2(1090, 580)]:
		draw_line(point, point + Vector2(0, -55), Color("b77d55"), 12.0, true)
		draw_circle(point + Vector2(-24, -70), 43, Color("a4ad91"))
		draw_circle(point + Vector2(23, -81), 49, Color("adb69c"))
		draw_circle(point + Vector2(0, -110), 38, Color("a4ad91"))
	draw_ellipse_shadow(Vector2(640, 560))
	draw_style_box(make_stone(), Rect2(595, 532, 90, 50))
	if not collected:
		for offset in [Vector2(-12, 0), Vector2(12, 0), Vector2(0, -16)]:
			draw_circle(BERRY_POSITION + offset, 12, Color("b77d55"))
			draw_line(BERRY_POSITION + Vector2(0, -27), BERRY_POSITION + Vector2(18, -35), Color("314c4a"), 2.0, true)

func draw_ellipse_shadow(point: Vector2) -> void:
	draw_set_transform(point, 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 54, Color(0.19, 0.3, 0.29, 0.10))
	draw_set_transform(Vector2.ZERO)

func make_stone() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("a4ad91")
	style.set_corner_radius_all(22)
	return style
