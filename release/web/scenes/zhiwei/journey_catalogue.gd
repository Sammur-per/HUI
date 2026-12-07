extends VBoxContainer
## Read-only projection of the selected journey and collected volumes.
const NOTES=preload("res://data/zhiwei/regional_notes.json")
const TREE=preload("res://data/zhiwei/tree_water.json")
const BOOK=preload("res://scripts/core/return_life/volumes.gd")
var reading:CanvasLayer

func populate(volumes:Array)->void:
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var journeys:=volumes.duplicate()
	var store:=preload("res://scripts/core/fox_world/seven/world_store.gd").new()
	store.directory=BOOK.current_slot()
	if not store.directory.is_empty() and not store.generations().is_empty():
		var contracts:=preload("res://scripts/ui/fox_world/r2b/contracts.gd").new()
		contracts.documents=CreekRegionReview.project_contracts(preload("res://data/fox_world_m5/b1r/layout.json").data).documents
		var state:=store.load_world(contracts)
		if not state.is_empty():
			var events:Array=state.world.region_events.duplicate()
			events.append_array(state.creek_v3.experience_records)
			journeys.append({"journey":store.directory,"events":events,"life":"当前狐狸旅程"})
	var units:Dictionary=NOTES.data.duplicate()
	units[TREE.data.knowledge_id]=TREE.data
	for key:String in units:
		var unit:Dictionary=units[key]
		if unit.get("archived",false) or unit.review_status!="human_verified":continue
		var found:=false
		for journey:Dictionary in journeys:
			var rows:Array=[]
			for event:Dictionary in journey.events:
				if event.get("id",event.get("entity_instance_id",""))!=unit.entity_id:continue
				var detail:String=event.get("detail",event.get("description",""))
				if not detail.begins_with(key+".v1/"):continue
				rows.append({"detail":detail,"seconds":event.get("seconds",event.get("world_seconds",0.))})
			if rows.is_empty():continue
			found=true
			var link:=Button.new()
			link.text=unit.title+" · "+str(journey.life)+" · "+str(journey.journey).get_file()
			link.pressed.connect(revisit.bind(key,unit,rows,link.text))
			add_child(link)
		if not found:
			var unknown:=Label.new()
			unknown.text="未发现"
			add_child(unknown)

func revisit(key:String,unit:Dictionary,rows:Array,journey_label:String)->void:
	if is_instance_valid(reading):return
	reading=CanvasLayer.new()
	reading.layer=90
	add_child(reading)
	var page:=PanelContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper:=StyleBoxFlat.new()
	paper.bg_color=Color("#f4eedc")
	for edge in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:paper.set_content_margin(edge,24)
	page.add_theme_stylebox_override("panel",paper)
	reading.add_child(page)
	if key==TREE.data.knowledge_id:
		var tree:=preload("res://scenes/zhiwei/tree_plate.gd").new()
		page.add_child(tree)
		tree.leave.connect(close)
		tree.journal_requested.connect(tree.show_journal.bind(rows))
		return
	var split:=HBoxContainer.new()
	page.add_child(split)
	var view:=preload("res://scenes/zhiwei/specimen_view.gd").new()
	var texture_path:String=unit.get("study",{}).get("texture","")
	if texture_path.is_empty() and key.contains("fern"):texture_path="res://assets/fox_world/seven_art/fern.png"
	if not texture_path.is_empty():view.texture=load(texture_path)
	view.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	split.add_child(view)
	var side:=VBoxContainer.new()
	side.custom_minimum_size.x=360
	split.add_child(side)
	var text:=RichTextLabel.new()
	text.add_theme_color_override("default_color",Color("#36473b"))
	text.add_theme_font_size_override("normal_font_size",19)
	text.size_flags_vertical=Control.SIZE_EXPAND_FILL
	side.add_child(text)
	var lines:=PackedStringArray([journey_label,unit.basic,unit.scope,unit.institution,unit.url])
	var labels:Dictionary={"structure":"核心结构已观察","detail":"知识已完成"}
	for point:Dictionary in unit.get("study",{}).get("points",[]):labels[point.id]=point.name
	for row:Dictionary in rows:lines.append("%.2f 秒 · %s"%[row.seconds,labels.get(row.detail.get_file(),row.detail.get_file())])
	text.text="\n\n".join(lines)
	var points:Array=unit.get("study",{}).get("points",[])
	if not points.is_empty():
		var cursor:Dictionary={"index":0}
		var first:Dictionary=points[0]
		view.annotate(first.name,Vector2(first.uv[0],first.uv[1]))
		view.detail_requested.connect(func():
			cursor.index=(int(cursor.index)+1)%points.size()
			var next:Dictionary=points[cursor.index]
			view.detail_uv=Vector2(next.uv[0],next.uv[1])
			view.detail_label.text=next.name
			view.queue_redraw()
		)
	var back:=Button.new()
	back.text="返回图鉴";back.pressed.connect(close);side.add_child(back)

func close()->void:
	reading.queue_free()
	reading=null
