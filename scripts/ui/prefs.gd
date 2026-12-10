class_name Prefs
extends RefCounted
## Player preferences that outlive a run: palette, mute and reduce-motion.
## Stored in user://settings.cfg. Defaults / master volume live in the consts
## below (and in Sfx for the audio buses). See docs/UI說明.md.

const PATH := "user://settings.cfg"
## Reduce motion: no slide / fade / typewriter / title card; state changes are instant.
const REDUCE_MOTION_DEFAULT := false
const MUTED_DEFAULT := false

static var reduce_motion := REDUCE_MOTION_DEFAULT
static var muted := MUTED_DEFAULT
static var palette := UITheme.DEFAULT_PALETTE
static var _loaded := false


static func load_prefs() -> void:
	if _loaded:
		return
	_loaded = true
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	reduce_motion = bool(cf.get_value("ui", "reduce_motion", REDUCE_MOTION_DEFAULT))
	muted = bool(cf.get_value("audio", "muted", MUTED_DEFAULT))
	var saved := String(cf.get_value("ui", "palette", UITheme.DEFAULT_PALETTE))
	palette = saved if UITheme.PALETTE_IDS.has(saved) else UITheme.DEFAULT_PALETTE


static func save_prefs() -> void:
	var cf := ConfigFile.new()
	# Merge: do not erase unrelated/future preferences.
	cf.load(PATH)
	cf.set_value("ui", "palette", palette)
	cf.set_value("ui", "reduce_motion", reduce_motion)
	cf.set_value("audio", "muted", muted)
	cf.save(PATH)
