class_name B2Joystick
extends HuiJoystick
func _layout()->void:
	super._layout()
	var v:=get_viewport_rect().size
	center.y-=v.y*.065
	if OS.has_feature("web"):
		var gaps:Variant=JavaScriptBridge.eval("(function(){let e=document.createElement('i');e.style.cssText='position:fixed;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';document.body.append(e);let s=getComputedStyle(e),r=[Math.max(parseFloat(s.paddingLeft),parseFloat(s.paddingRight))/innerWidth,parseFloat(s.paddingBottom)/innerHeight].join(',');e.remove();return r})()")
		if gaps is String:
			var values:=str(gaps).split(",")
			if values.size()==2:center+=Vector2(values[0].to_float()*v.x,-values[1].to_float()*v.y)
	queue_redraw()

func _input(event:InputEvent)->void:
	if event is InputEventScreenTouch and event.index==finger and event.canceled:_reset();return
	super._input(event)
