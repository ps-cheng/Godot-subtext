class_name Motion
extends RefCounted
## One place that decides how long UI animations last.
##   reduced (Prefs.reduce_motion, key R)  -> everything instant
##   fast (F fast-mode)                    -> durations x FAST_SCALE
## Always pass animation durations through Motion.t().

const FAST_SCALE := 0.15

static var fast := false


static func reduced() -> bool:
	return Prefs.reduce_motion


## Scaled duration in seconds; 0.0 means "skip the animation".
static func t(seconds: float) -> float:
	if Prefs.reduce_motion:
		return 0.0
	return seconds * (FAST_SCALE if fast else 1.0)


## True when animations should be skipped entirely.
static func instant() -> bool:
	return Prefs.reduce_motion or fast
