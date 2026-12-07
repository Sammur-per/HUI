extends Sprite2D
## A localized field encounter. Poses are illustrations, not locomotion cycles.
var home:Vector2
var kind:String
var phase:float
var height_px:float
var images:Array[Texture2D]=[]
var scale_for_pose:Array[Vector2]=[]
var chosen:=-1

func setup(id:String,spec:Dictionary,pack)->bool:
	kind=spec.behavior
	home=Vector2(spec.at[0],spec.at[1])
	height_px=spec.height
	phase=absf(float(id.hash()%101))*.13
	for pose:String in spec.poses:
		var entry:Dictionary=pack.metadata("hui.m4b.x03."+pose+".v1")
		if entry.get("quality_status")!="runtime_ready" or entry.get("permission")!="user_confirmed_project_use" or spec.region not in entry.get("regions",[]):return false
		var image:Texture2D=pack._cached_load(entry.runtime_path)
		if not image:return false
		images.append(image)
		scale_for_pose.append(Vector2.ONE*height_px/maxi(1,image.get_image().get_used_rect().size.y))
	position=home
	show_pose(0)
	return true

func show_pose(i:int)->void:
	if chosen==i:return
	chosen=i
	texture=images[i]
	scale=scale_for_pose[i]

func experience(fox:Vector2,clock:float,dt:float)->void:
	var dist:=fox.distance_to(home)
	visible=dist<1100
	if not visible:return
	var t:=clock+phase
	var raised:=dist<110
	var target:=home
	match kind:
		"turn","pause":
			show_pose(1 if raised or fmod(t,9.7)>7.6 else 0)
			flip_h=fox.x<home.x if raised else sin(t*.24)<0
		"flutter","hover","skim":
			var airborne:=raised or fmod(t,8.1)>5.2
			show_pose(1 if airborne else 0)
			if airborne:
				var radius:=13. if kind=="hover" else 28.
				target+=Vector2(sin(t*1.9)*radius,-8.-absf(sin(t*2.2))*9.)
				if raised:target.x+=signf(home.x-fox.x)*15.
	position=position.lerp(target,1.-exp(-dt*4.))
