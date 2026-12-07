class_name B2PerceptionGesture
extends RefCounted
var threshold:=.35
var realtime_mode:=false
var _pressed_at_usec:=0
var toggled:=false
var active:=false
var enabled:=true
var owner:=-999
var held:=0.0
var last_release:Dictionary={}
var _before:=false
func press(pointer:int,inside:bool=true)->bool:
	if not enabled or not inside or owner!=-999:return false
	owner=pointer;held=0;_before=toggled;_pressed_at_usec=Time.get_ticks_usec();return true
func advance(seconds:float)->void:
	if owner!=-999:
		held=(Time.get_ticks_usec()-_pressed_at_usec)/1000000.0 if realtime_mode else held+maxf(0,seconds)
		if held>=threshold:active=enabled
func release(pointer:int,inside:bool=true,canceled:bool=false)->bool:
	if pointer!=owner:return false
	if realtime_mode:held=(Time.get_ticks_usec()-_pressed_at_usec)/1000000.0
	last_release={"pointer":pointer,"held_seconds":held,"prior_toggle":_before,"inside":inside,"canceled":canceled}
	if canceled or not inside:toggled=_before
	elif held<threshold:toggled=not _before
	else:toggled=_before
	owner=-999;held=0;active=enabled and toggled;return true
func cancel()->void:
	if owner!=-999:toggled=_before
	owner=-999;held=0;active=enabled and toggled
func suspend()->void:
	cancel();enabled=false;active=false
func resume()->void:enabled=true;active=toggled
