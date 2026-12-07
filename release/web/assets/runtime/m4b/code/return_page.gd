extends Control
var exploration_image: Texture2D
var events: Array=[]
var knowledge_ids: Array=[]
var page:=0
var heading: Label
var body: Label
var picture: TextureRect
func _ready() -> void:
 custom_minimum_size=Vector2(1000,600)
 var paper:=ColorRect.new()
 paper.color=Color("f1e6ce")
 paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(paper)
 heading=Label.new()
 heading.position=Vector2(35,25)
 heading.add_theme_font_size_override("font_size",28)
 heading.add_theme_color_override("font_color",Color("314c4a"))
 add_child(heading)
 body=Label.new()
 body.position=Vector2(35,100)
 body.size=Vector2(420,430)
 body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 body.add_theme_color_override("font_color",Color("314c4a"))
 add_child(body)
 picture=TextureRect.new()
 picture.position=Vector2(500,90)
 picture.size=Vector2(455,400)
 picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 add_child(picture)
 var next:=Button.new()
 next.text="翻页 / 所历与所知"
 next.position=Vector2(730,530)
 next.custom_minimum_size=Vector2(225,52)
 next.pressed.connect(func(): page=1-page;refresh())
 add_child(next)
 refresh()
func set_experience(image: Texture2D,actual_events: Array,actual_knowledge: Array) -> void:
 exploration_image=image
 events=actual_events.duplicate(true)
 knowledge_ids=actual_knowledge.duplicate(true)
 if is_node_ready():refresh()
func refresh() -> void:
 heading.text="洄归 · 世界画卷" if page==0 else "万物手记 · 所历 / 所知"
 picture.texture=exploration_image
 body.text="尚无实际探索画卷。\n必须由调用方传入真实着色状态生成的截图。" if exploration_image==null else "本页画卷来自调用方提供的实际探索图。"
 body.text+="\n\n所历：\n"+"\n".join(events.map(func(e):return str(e)))
 body.text+="\n\n所知：\n"+"\n".join(knowledge_ids.map(func(e):return str(e)))
