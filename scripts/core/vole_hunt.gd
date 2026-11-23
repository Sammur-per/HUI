class_name VoleHunt
extends RefCounted

enum Phase { IDLE, WAITING, WINDOW, CAUGHT }
var phase := Phase.IDLE
var remaining := 0.0
var wait_seconds := 3.0
var window_seconds := 1.2

func configure(wait_time: float, window_time: float) -> void:
	wait_seconds = wait_time
	window_seconds = window_time
	reset(false)

func reset(caught: bool) -> void:
	phase = Phase.CAUGHT if caught else Phase.IDLE
	remaining = 0

func begin(moving: bool) -> bool:
	if phase != Phase.IDLE or moving:
		return false
	phase = Phase.WAITING
	remaining = wait_seconds
	return true

func tick(delta: float, moving: bool) -> bool:
	# Return true on an unsuccessful attempt, for a quiet, reusable hint.
	if phase not in [Phase.WAITING, Phase.WINDOW]:
		return false
	if moving:
		reset(false)
		return true
	remaining -= maxf(0, delta)
	if remaining <= 0:
		if phase == Phase.WAITING:
			phase = Phase.WINDOW
			remaining += window_seconds
			if remaining > 0:
				return false
		reset(false)
		return true
	return false

func pounce(moving: bool) -> bool:
	if moving or phase != Phase.WINDOW or remaining <= 0:
		return false
	reset(true)
	return true
