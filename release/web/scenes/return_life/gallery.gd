extends Control
const BOOK=preload("res://scripts/core/return_life/volumes.gd")
const SPREAD = preload("res://assets/ui/approved_v11/spread.webp")
const PANORAMA = preload("res://assets/ui/approved_v11/panorama.webp")
var book_page := ScrollContainer.new()
var book_text := Label.new()
var page:=Label.new()
var canvas:=TextureRect.new()
var mat:=Control.new()
const ATLAS=preload("res://data/fox_world_m5/c1/routes.json")
const REGIONS={"den":"林间初醒","trail":"小径","creek":"清溪","flower_glade":"花间空地","bird_wood":"百鸟林","ancient_grove":"古树","rock_slope":"岩坡"}
var row:Dictionary={}
var export_directory:=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
var folder:String
var title:=LineEdit.new()
var bar:=VBoxContainer.new()
var menu_scroll:=ScrollContainer.new()
var view_caption:=Label.new()
var map:=false
var offset:=Vector2.ZERO
var scale_map:=1.
var ids:Array=[]
var index:=0
func _ready()->void:
	mat.position=Vector2(20,30)
	mat.size=Vector2(850,590)
	mat.clip_contents=true
	mat.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(mat)
	mat.add_child(canvas)
	canvas.pivot_offset=Vector2(425,295)
	canvas.size=Vector2(850,590)
	canvas.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	canvas.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mat.add_child(book_page)
	book_page.position=Vector2(110,178)
	book_page.size=Vector2(255,230)
	book_page.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	book_text.custom_minimum_size.x=237
	book_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	book_text.add_theme_font_size_override("font_size",16)
	book_text.add_theme_color_override("font_color",Color("#3d362c"))
	book_page.add_child(book_text)
	book_page.hide()
	view_caption.position=Vector2(20,635)
	view_caption.add_theme_color_override("font_color",Color("#455843"))
	view_caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(view_caption)
	menu_scroll.position=Vector2(885,30)
	menu_scroll.size=Vector2(365,600)
	menu_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	add_child(menu_scroll)
	bar.custom_minimum_size.x=340
	menu_scroll.add_child(bar)
	bar.add_child(title)
	page.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	page.custom_minimum_size=Vector2(320,165)
	page.add_theme_color_override("font_color",Color("#414e40"))
	bar.add_child(page)
	button("生命手记",open_book)
	button("画卷 / 行迹地图",toggle_route)
	button("收藏题名",save_title)
	button("万物手札",show_notes)
	button("展开此程全景",show_panorama)
	button("冻结世界 · 只读回看",open_frozen_world)
	button("导出画卷",export_page)
	button("导出手记",export_note)
	button("导出收藏封面",export_cover)
	button("翻阅其他生命",func():if ids.size()>0:index=(index+1)%ids.size();read_page())
	var home:=TouchAction.new()
	home.caption="回到万物"
	home.position=Vector2(885,642)
	home.size=Vector2(340,48)
	home.activated.connect(return_navigation)
	add_child(home)
	if DirAccess.dir_exists_absolute(BOOK.ROOT):
		for key in DirAccess.get_directories_at(BOOK.ROOT):
			if not BOOK.read_volume(key).is_empty():ids.append(key)
	var last:String=get_tree().get_meta("returned_volume","")
	index=maxi(0,ids.find(last))
	read_page()
func button(s:String,cb:Callable)->void:
	var b:=Button.new()
	b.text=s
	b.custom_minimum_size.y=48
	b.flat=true
	b.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_color",Color("#455843"))
	b.add_theme_color_override("font_hover_color",Color("#885e3c"))
	bar.add_child(b)
	b.pressed.connect(cb)
func read_page()->void:
	if ids.is_empty():page.text="尚未收藏生命旅程。";return
	folder=BOOK.ROOT+"/"+ids[index]
	row=BOOK.read_volume(ids[index])
	if row.is_empty():page.text="此卷暂时无法读取。";canvas.texture=null;return
	title.text=FileAccess.get_file_as_string(folder+"/title.txt") if FileAccess.file_exists(folder+"/title.txt") else str(row.world)+" · "+str(row.life)
	show_panorama()
	page.text="生命手记 · 离线整理\n\n我以%s的身体，经过 %d 处地方。\n\n洄客翻开这一卷，留下了 %d 条经历。"%[row.life,row.visits.size(),row.events.size()]
	enrich()
	offset=Vector2.ZERO
	scale_map=1.
	canvas.scale=Vector2.ONE
	canvas.position=Vector2.ZERO
	queue_redraw()
func toggle_route()->void:
	if map or book_page.visible:
		show_panorama()
	else:
		map=true
		canvas.hide()
		queue_redraw()

func open_book()->void:
	if row.is_empty():return
	map=false
	canvas.texture=SPREAD
	canvas.position=Vector2.ZERO
	canvas.scale=Vector2.ONE
	canvas.show()
	book_text.text=memoir_text
	book_page.scroll_vertical=0
	book_page.show()
	queue_redraw()

func save_title()->void:
	if row.is_empty():return
	var f:=FileAccess.open(folder+"/title.txt",FileAccess.WRITE)
	if f:f.store_string(title.text.strip_edges().left(80))
func export_page()->void:
	if row.is_empty():return
	await RenderingServer.frame_post_draw
	var path:=export_directory+"/HUI-"+str(ids[index]).left(12)+"-"+str(Time.get_ticks_usec())+".png"
	var err:=get_viewport().get_texture().get_image().get_region(Rect2i(20,30,850,590)).save_png(path)
	page.text+="\n"+("已存入图片目录" if err==OK else "图片写入失败")
func _gui_input(e:InputEvent)->void:
	if row.is_empty():return
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:offset+=e.relative
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:scale_map=minf(4.,scale_map*1.15)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:scale_map=maxf(.4,scale_map/1.15)
	if not map and not book_page.visible:
		canvas.scale=Vector2.ONE*scale_map
		canvas.position=offset
	queue_redraw()
func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#eee7cf"))
	if not map or row.is_empty() or row.points.is_empty():return
	var bounds:=Rect2(Vector2(row.points[0]),Vector2.ONE)
	for p in row.points:bounds=bounds.expand(p)
	var k:=minf(780./maxf(bounds.size.x,1),530./maxf(bounds.size.y,1))*scale_map
	var prev:Vector2=Vector2(445,325)+(Vector2(row.points[0])-bounds.get_center())*k+offset
	for p in row.points:
		var at:Vector2=Vector2(445,325)+(Vector2(p)-bounds.get_center())*k+offset
		if Rect2(20,30,850,590).has_point(prev) and Rect2(20,30,850,590).has_point(at):draw_line(prev,at,Color("#796145"),2,true)
		prev=at
	draw_circle(prev,4,Color("#935434"))
	for region in row.visits:
		if not ATLAS.data.anchors.has(region):continue
		var xy:Array=ATLAS.data.anchors[region]
		var xy_view:=Vector2(445,325)+(Vector2(xy[0],xy[1])-bounds.get_center())*k+offset
		if Rect2(25,40,780,550).has_point(xy_view):draw_string(ThemeDB.fallback_font,xy_view,REGIONS[region],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#535f44"))
func event_words()->Array[String]:
	var words:Array[String]=[]
	var actions:={"observe":"观察","sniff":"嗅闻","hearing":"听辨","scent":"循息","drink":"饮水","touch_water":"触水","roots":"根系","wood":"边材","leaves":"枝叶","bark":"外树皮","transpiration":"循水过程"}
	for entry in row.events:
		if not entry is Dictionary:continue
		var raw:String=str(entry.get("detail",entry.get("description","")))
		for token:String in actions:
			if token in raw and actions[token] not in words:words.append(actions[token])
		if raw.begins_with("目击：") and raw not in words:words.append(raw)
		if entry.has("detail") and not entry.has("channel") and not raw.is_empty() and raw not in words:words.append(raw.left(80))
	return words
func enrich()->void:
	var words:=event_words()
	var locations:=PackedStringArray()
	for visit in row.visits:locations.append(str(REGIONS.get(visit,visit)))
	var route:="，再到".join(locations)
	page.text="生命手记 · 离线整理\n\n所历\n以%s的身体，我在%s停留。"%[row.life,route if not route.is_empty() else row.world]
	if not words.is_empty():page.text+="\n沿途留下"+"、".join(words)+"的片段。"
	page.text+="\n\n洄归后\n沿着纸上留下的行迹，可以再看这一程。没有走到的地方，仍然留白。"
	memoir_text=page.text
	book_text.text=memoir_text
	var cache:=folder+"/memoir.json"
	if FileAccess.file_exists(cache):
		var data=JSON.parse_string(FileAccess.get_file_as_string(cache))
		if data is Dictionary:show_memoir(data)
		return
	if not get_tree().get_meta("online_memoir_enabled",false):return
	var request:=HTTPRequest.new()
	request.timeout=8
	add_child(request)
	var original:=folder
	request.request_completed.connect(func(result:int,status:int,_headers:PackedStringArray,body:PackedByteArray):
		request.queue_free()
		if result!=HTTPRequest.RESULT_SUCCESS or status!=200:return
		var data=JSON.parse_string(body.get_string_from_utf8())
		if not data is Dictionary or not data.get("ok") or not data.get("life_text") is String or not data.get("visitor_text") is String:return
		var f:=FileAccess.open(cache,FileAccess.WRITE)
		if f:f.store_string(JSON.stringify(data))
		if original==folder:show_memoir(data)
	)
	request.request("http://127.0.0.1:8788/v1/memoir",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify({"life":row.life,"world":row.world,"events":words,"visits":row.visits}))
func show_memoir(data:Dictionary)->void:
	page.text="AI 生命手记\n\n"+str(data.life_text)+"\n\n"+str(data.visitor_text)
	memoir_text=page.text
	book_text.text=memoir_text
	if not FileAccess.file_exists(folder+"/title.txt"):title.text=str(data.get("title",title.text))

func show_notes()->void:
	var volumes:Array=[]
	for id:String in ids:
		var volume:=BOOK.read_volume(id)
		if not volume.is_empty():volumes.append(volume)
	page.text=preload("res://scenes/zhiwei/collection_notes.gd").describe(volumes)

func show_panorama()->void:
	if row.is_empty():return
	var geometry:=BOOK.read_view_geometry(str(ids[index]))
	if not geometry.is_empty():
		show_spatial_panorama(geometry)
		return
	view_caption.text="真实视图回放 · 此历史卷未保存空间坐标，按访问顺序排列"
	var sheet:=Image.create(1280,720,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("#f1e9d3"))
	book_page.hide()
	var illustration:Image=PANORAMA.get_image()
	illustration.convert(Image.FORMAT_RGBA8)
	illustration.resize(1280,720,Image.INTERPOLATE_LANCZOS)
	# The approved illustration is ornament only, never unexplored journey content.
	for edge in [Rect2i(0,0,1280,28),Rect2i(0,692,1280,28),Rect2i(0,28,20,664),Rect2i(1260,28,20,664)]:
		sheet.blit_rect(illustration,edge,edge.position)
	var frames:Array[Image]=[]
	for region in row.visits:
		if not REGIONS.has(region):continue
		var path:=folder+"/"+str(region)+".jpg"
		if FileAccess.file_exists(path):
			var picture:=Image.load_from_file(path)
			if picture!=null and not picture.is_empty():frames.append(picture)
	var last:=Image.load_from_file(folder+"/view.png")
	if last!=null and not last.is_empty():frames.append(last)
	if frames.is_empty():
		canvas.texture=ImageTexture.create_from_image(sheet)
		canvas.show()
		map=false
		return
	# Keep the captured views in visit order, with the final view closing the scroll.
	# The illustrated paper is visible only along the margins.
	var count := frames.size()
	var columns := mini(4, count)
	var rows := ceili(float(count) / columns)
	var cell_size := Vector2i(1232 / columns, 652 / rows)
	for i in count:
		var image := frames[i]
		if image == null or image.is_empty():continue
		var cell := Rect2i(Vector2i(24,34) + Vector2i(i % columns, i / columns) * cell_size, cell_size - Vector2i(6,6))
		var fit := minf(float(cell.size.x) / image.get_width(), float(cell.size.y) / image.get_height())
		image.resize(maxi(1, roundi(image.get_width()*fit)), maxi(1, roundi(image.get_height()*fit)), Image.INTERPOLATE_LANCZOS)
		image.convert(Image.FORMAT_RGBA8)
		sheet.fill_rect(cell,Color("#ede3c9"))
		sheet.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),cell.position+(cell.size-image.get_size())/2)
	canvas.texture=ImageTexture.create_from_image(sheet)
	canvas.visible=true
	map=false
	queue_redraw()

func export_note()->void:
	if row.is_empty():return
	var path:=export_directory+"/HUI-note-"+str(Time.get_ticks_usec())+".txt"
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file:file.store_string(title.text+"\n\n"+memoir_text);page.text+="\n手记已保存"
func export_cover()->void:
	if row.is_empty():return
	var image:=Image.load_from_file(folder+"/view.png")
	if image==null or image.is_empty():
		page.text+="\n收藏封面无法读取，未导出"
		return
	var dim:=mini(image.get_width(),image.get_height())
	var cover:=image.get_region(Rect2i((image.get_width()-dim)/2,(image.get_height()-dim)/2,dim,dim))
	var path:=export_directory+"/HUI-cover-"+str(Time.get_ticks_usec())+".png"
	if cover.save_png(path)==OK:page.text+="\n收藏封面已保存"
var memoir_text:=""

func return_navigation()->void:
	# App shell consumes this intent; collections never restart the entrance sequence.
	get_tree().set_meta("return_to_navigation",true)
	get_tree().change_scene_to_file("res://scenes/app.tscn")

func open_frozen_world()->void:
	if row.is_empty():return
	if BOOK.read_frozen_world(str(ids[index])).is_empty():
		page.text+="\n此卷未保存可用的冻结世界，画卷与手记仍可回看。"
		return
	get_tree().set_meta("frozen_volume_id",str(ids[index]))
	get_tree().change_scene_to_file("res://scenes/return_life/frozen_viewer.tscn")

func show_spatial_panorama(geometry:Dictionary)->void:
	var bounds:Rect2=geometry.frames[0].world_rect
	for frame:Dictionary in geometry.frames:bounds=bounds.merge(frame.world_rect)
	var k:=minf(1232./bounds.size.x,652./bounds.size.y)
	var sheet:=Image.create(1280,720,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("#f1e9d3"))
	var origin:=Vector2(640,360)-bounds.size*k*.5
	for frame:Dictionary in geometry.frames:
		var picture:=Image.load_from_file(folder+"/"+str(frame.file))
		if picture==null or picture.is_empty():continue
		var rect:Rect2=frame.world_rect
		picture.convert(Image.FORMAT_RGBA8)
		picture.resize(maxi(1,roundi(rect.size.x*k)),maxi(1,roundi(rect.size.y*k)),Image.INTERPOLATE_LANCZOS)
		var at:=Vector2i(origin+(rect.position-bounds.position)*k)
		sheet.blit_rect(picture,Rect2i(Vector2i.ZERO,picture.get_size()),at)
	book_page.hide()
	canvas.texture=ImageTexture.create_from_image(sheet)
	canvas.show();map=false
	view_caption.text="真实空间画卷 · 依据录制时镜头坐标拼合 · 未拍到的地方留白"
	queue_redraw()
