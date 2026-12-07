extends Control
## Read-only view of the current journey's actual ordered movement samples.
var world:Node
var points:PackedVector2Array=[]
var visits:Array=[]
var pan:=Vector2.ZERO
var magnification:=1.
var previous_pause:=false
var previous_overlay_visible:=true
var dragging:=false
var fingers:Dictionary={}
var pinch:=0.
var revealed_cells:Dictionary={}
var terrain_view:Texture2D
const CELL:=64.
const WORLD_RECT:=Rect2(-5120,-1440,10240,2880)
const ATLAS=preload("res://data/fox_world_m5/c1/routes.json")
const REGIONS=preload("res://data/fox_world_m5/regions.json")
func open(owner_world:Node)->void:
 world=owner_world
 previous_pause=world.paused_world
 previous_overlay_visible=world.overlay.visible
 world.set_paused(true)
 world.overlay.clear_presses()
 world.overlay.hide()
 var ordered:Array=[]
 for rows:Array in world.samples.values():ordered.append_array(rows)
 ordered.sort_custom(func(a,b):return a[0]<b[0])
 for row:Array in ordered:points.append(Vector2(row[1]))
 visits=world.visits.duplicate()
 build_reveal()
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 clip_contents=true
 var heading:=ChapterStyle.label(30)
 heading.text="探索地图 · 本卷行迹"
 heading.position=Vector2(32,20);heading.size=Vector2(500,50);add_child(heading)
 var close_button:=TouchAction.new()
 close_button.name="close_map"
 close_button.caption="返回森林"
 close_button.size=Vector2(160,52)
 close_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 close_button.size=Vector2(160,52)
 close_button.offset_left=-184
 close_button.offset_right=-24
 close_button.offset_top=20
 close_button.offset_bottom=72
 close_button.activated.connect(close)
 add_child(close_button)
 queue_redraw()
func close()->void:
 # The release belongs to the modal; never let it activate the underlying pause control.
 get_viewport().set_input_as_handled()
 if is_instance_valid(world):
  world.overlay.clear_presses()
  world.set_paused(previous_pause)
  world.overlay.visible=previous_overlay_visible
 queue_free()
func zoom_by(factor:float)->void:
 magnification=clampf(magnification*factor,.4,4.)
 queue_redraw()
func project(point:Vector2)->Vector2:
 var view:=get_viewport_rect().size
 var fit:=minf((view.x-100.)/10240.,(view.y-150.)/2880.)
 return view*.5+Vector2(0,35)+point*fit*magnification+pan
func _draw()->void:
 draw_texture_rect(preload("res://assets/ui/entrance_v2/paper.png"),Rect2(Vector2.ZERO,get_viewport_rect().size),false)
 # UI art comes from the approved paper; only witnessed data is drawn here.
 if points.is_empty():
  draw_string(ThemeDB.fallback_font,Vector2(50,120),"尚未留下行迹",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("#314c4a"))
  return
 if terrain_view:
  var fit:=minf((get_viewport_rect().size.x-100.)/10240.,(get_viewport_rect().size.y-150.)/2880.)
  draw_texture_rect(terrain_view,Rect2(project(WORLD_RECT.position),WORLD_RECT.size*fit*magnification),false)
 for road:Array in ATLAS.data.roads:
  var line:Array=[ATLAS.data.anchors[road[0]]]+road[2]+[ATLAS.data.anchors[road[1]]]
  for i in range(1,line.size()):
   var a:=Vector2(line[i-1][0],line[i-1][1])
   var b:=Vector2(line[i][0],line[i][1])
   var steps:=maxi(1,ceili(a.distance_to(b)/32.))
   for j in steps:
    var start:=a.lerp(b,float(j)/steps)
    var end:=a.lerp(b,float(j+1)/steps)
    if is_revealed(start) and is_revealed(end):draw_line(project(start),project(end),Color("#b29b75"),4,true)
 var route:=PackedVector2Array()
 for point in points:route.append(project(point))
 if route.size()>1:draw_polyline(route,Color("#8a7051"),2,true)
 draw_circle(route[-1],4,Color("#b77d55"))
 for region:Dictionary in REGIONS.data.regions:
  if region.region_id not in visits or not ATLAS.data.anchors.has(region.region_id):continue
  var xy:Array=ATLAS.data.anchors[region.region_id]
  draw_string(ThemeDB.fallback_font,project(Vector2(xy[0],xy[1]))+Vector2(8,-8),region.name_zh,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#314c4a"))
func _input(event:InputEvent)->void:
 if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE,KEY_M]:close();get_viewport().set_input_as_handled();return
 if event is InputEventMouseButton:
  if not fingers.is_empty():return
  if event.position.y<85:return
  if event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom_by(1.15)
  elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom_by(1./1.15)
  elif event.button_index==MOUSE_BUTTON_LEFT:dragging=event.pressed
 elif event is InputEventMouseMotion and dragging and fingers.is_empty():pan+=event.relative;queue_redraw()
 elif event is InputEventScreenTouch:
  if event.position.y<85:return
  if event.pressed and not event.canceled:
   dragging=false
   fingers[event.index]=event.position
  else:fingers.erase(event.index);pinch=0.
 elif event is InputEventScreenDrag and fingers.has(event.index):
  fingers[event.index]=event.position
  if fingers.size()==1:pan+=event.relative;queue_redraw()
  elif fingers.size()==2:
   var positions:Array=fingers.values()
   var distance:float=positions[0].distance_to(positions[1])
   if pinch>1.:zoom_by(distance/pinch)
   pinch=distance
 get_viewport().set_input_as_handled()

func is_revealed(point:Vector2)->bool:
 return revealed_cells.has(Vector2i(((point-WORLD_RECT.position)/CELL).floor()))
func build_reveal()->void:
 # Reveal only local cells around genuinely stored foot samples; never entire visited regions.
 for p in points:
  var cell:=Vector2i(((p-WORLD_RECT.position)/CELL).floor())
  for y in range(-1,2):
   for x in range(-1,2):revealed_cells[cell+Vector2i(x,y)]=true
 var image:=Image.create(160,45,false,Image.FORMAT_RGBA8)
 image.fill(Color.TRANSPARENT)
 var fields:=preload("res://assets/fox_world/seven_art/soil_fields.png").get_image()
 for cell:Vector2i in revealed_cells:
  if cell.x<0 or cell.y<0 or cell.x>=160 or cell.y>=45:continue
  var point:=WORLD_RECT.position+(Vector2(cell)+Vector2.ONE*.5)*CELL
  var uv:Vector2=(point+Vector2(6500,2300))/Vector2(12500,4500)
  var texel:=Vector2i(uv*Vector2(fields.get_size()))
  texel.x=clampi(texel.x,0,fields.get_width()-1);texel.y=clampi(texel.y,0,fields.get_height()-1)
  var field:=fields.get_pixelv(texel)
  var soil:=Color("#dbc9a8").lerp(Color("#a4ad91"),clampf(field.g,0.,1.))
  soil=soil.lerp(Color("#b9b7ad"),clampf(field.b,0.,1.))
  if not world._free_position(point):soil=soil.darkened(.18)
  soil.a=.72
  image.set_pixelv(cell,soil)
 terrain_view=ImageTexture.create_from_image(image)
