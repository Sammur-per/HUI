extends Control
## M5-A technical fixture only. No map, player input or production navigation.
var manager := FoxWorldManager.new()
var status := Label.new()
var stream: ColorRect
var fox: AnimatedSprite2D
var phase := 0.0
var initialized := false

func label(text: String, at: Vector2, font_size := 20) -> Label:
	var node := Label.new()
	node.text = text
	node.position = at
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", Color("314c4a"))
	add_child(node)
	return node

func _ready() -> void:
	var paper := ColorRect.new()
	paper.color = Color("f1e6ce")
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	add_child(manager)
	label("洄 HUI · M5-A 狐狸世界开发基线", Vector2(30, 20), 28)
	label("独立资源与存档验证屏 · 非可玩森林 · AI关闭 · 正式入口保持原样", Vector2(30, 65), 18)
	if not manager.boot():
		label("配置拒绝：" + "; ".join(manager.diagnostics), Vector2(30, 120))
		return
	initialized = true
	label("三棵古树独立保留 / 主体160px", Vector2(30, 124), 18)
	for i in range(3):
		var key: String = ["a", "b", "c"][i]
		add_texture("creek.tree_" + key, Vector2(140 + i * 230, 350))
		label("Tree " + key.to_upper(), Vector2(115 + i * 230, 370), 18)
	var result := manager.resources.resolve_entity("creek.fox_probe", "walk")
	fox = AnimatedSprite2D.new()
	fox.sprite_frames = result.resource
	fox.centered = false
	var texture := fox.sprite_frames.get_frame_texture("walk", 0)
	fox.offset = -texture.get_size() * Vector2(result.pivot[0], result.pivot[1])
	fox.scale = Vector2.ONE * 90.0 / maxf(texture.get_height() - 32.0, 1.0)
	fox.position = Vector2(150, 520)
	add_child(fox)
	fox.play("walk")
	label("源帧预览，非完整动作验收", Vector2(35, 545), 17)
	add_texture("creek.white_flower", Vector2(385, 520))
	label("白花55px · 环境点缀", Vector2(300, 545), 17)
	add_texture("creek.rock", Vector2(615, 520))
	label("岩石65px · 独立碰撞用途", Vector2(515, 545), 17)
	stream = manager.resources.instantiate_entity("creek.stream")
	stream.position = Vector2(800, 135)
	stream.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stream)
	label("R3原尺寸430×300 · 原Shader未修改", Vector2(800, 440), 17)
	button("保存隔离测试会话", Vector2(800, 490), save_fixture)
	button("恢复隔离测试会话", Vector2(1020, 490), load_fixture)
	label("七区：仅配置 / 13用途绑定 / 无新增Autoload", Vector2(800, 560), 17)
	status.position = Vector2(30, 615)
	status.add_theme_font_size_override("font_size", 18)
	status.add_theme_color_override("font_color", Color("314c4a"))
	add_child(status)
	refresh_status("就绪")

func add_texture(entity_id: String, at: Vector2) -> void:
	var result := manager.resources.resolve_entity(entity_id)
	if not result.ok:
		return
	var texture: Texture2D = result.resource
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = -texture.get_size() * Vector2(result.pivot[0], result.pivot[1])
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var visible_height := float(texture.get_image().get_used_rect().size.y)
	sprite.scale = Vector2.ONE * float(result.display_height) / maxf(visible_height, 1.0)
	sprite.position = at
	add_child(sprite)

func button(text: String, at: Vector2, callback: Callable) -> void:
	var node := Button.new()
	node.text = text
	node.position = at
	node.size = Vector2(205, 50)
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("f1e6ce")
	paper.border_color = Color("a4ad91")
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(8)
	node.add_theme_stylebox_override("normal", paper)
	node.add_theme_stylebox_override("hover", paper)
	node.add_theme_stylebox_override("pressed", paper)
	node.add_theme_color_override("font_color", Color("314c4a"))
	node.pressed.connect(callback)
	add_child(node)

func refresh_status(message: String) -> void:
	status.text = message + "\nSession " + str(manager.session.snapshot().session_id) + "   user://fox_world_m5/\n本屏不访问旧旅程接口，不登记新知识，不开放正式游戏用途。"

func save_fixture() -> void:
	var ok := manager.save_system.save()
	refresh_status(("保存通过：" if ok else "保存拒绝：") + str(manager.save_system.last_result.status))

func load_fixture() -> void:
	var ok := manager.save_system.load_saved()
	refresh_status(("恢复通过：" if ok else "恢复拒绝：") + str(manager.save_system.last_result.status))

func _process(delta: float) -> void:
	if initialized and stream != null:
		phase += delta * 0.45
		stream.material.set_shader_parameter("phase", phase)
