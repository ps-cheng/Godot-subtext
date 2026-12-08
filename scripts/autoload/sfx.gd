extends Node
## Procedural sound (autoload "Sfx"). Nothing is downloaded or recorded: every
## sound is synthesized into an AudioStreamWAV in code at startup.
## Cold and subtle by design — keep gains low. Tune everything with the consts.
##
## Buses (created at runtime): Master -> "SFX", "Ambient".
## M toggles mute (see Prefs.muted). Master volume: MASTER_DB.

const MASTER_DB := -4.0       # master volume
const SFX_DB := -8.0
const AMBIENT_DB := -30.0     # low hum, barely there
const RATE := 44100
const AMBIENT_RATE := 22050
const AMBIENT_SECONDS := 4    # loop length; hum frequencies are multiples of 1/4 Hz so it loops seamlessly
const POOL := 6

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _ambient: AudioStreamPlayer
var _last_tick := 0
var _bus_sfx := -1
var _bus_amb := -1


func _ready() -> void:
	Prefs.load_prefs()
	_setup_buses()
	_build_streams()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_ambient = AudioStreamPlayer.new()
	_ambient.bus = "Ambient"
	_ambient.stream = _streams["hum"]
	add_child(_ambient)
	_apply_mute()


func _setup_buses() -> void:
	AudioServer.set_bus_volume_db(0, MASTER_DB)
	_bus_sfx = _ensure_bus("SFX", SFX_DB)
	_bus_amb = _ensure_bus("Ambient", AMBIENT_DB)


func _ensure_bus(bus_name: String, db: float) -> int:
	var i := AudioServer.get_bus_index(bus_name)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_volume_db(i, db)
	return i


# ---------------------------------------------------------------- public API

func tick() -> void:
	## One typewriter key. Rotates through 3 variants, pitch-jittered.
	_last_tick = (_last_tick + 1 + randi() % 2) % 3
	_play("tick%d" % _last_tick, randf_range(-3.0, 0.0), randf_range(0.9, 1.12))


func notify() -> void:
	_play("notify", 0.0)


func click() -> void:
	_play("click", -2.0)


func error() -> void:
	_play("error", 0.0)


func clue() -> void:
	_play("clue", -1.0)


func success() -> void:
	_play("success", 0.0)


func start_ambient() -> void:
	if _ambient != null and not _ambient.playing:
		_ambient.play()


func stop_ambient() -> void:
	if _ambient != null:
		_ambient.stop()


func is_muted() -> bool:
	return Prefs.muted


func set_muted(m: bool) -> void:
	Prefs.muted = m
	_apply_mute()


func toggle_mute() -> bool:
	set_muted(not Prefs.muted)
	return Prefs.muted


## Names of the synthesized sounds (for tests).
func sound_names() -> Array:
	return _streams.keys()


func stream(sound_name: String) -> AudioStreamWAV:
	return _streams.get(sound_name)


func _apply_mute() -> void:
	AudioServer.set_bus_mute(0, Prefs.muted)


func _play(sound_name: String, db := 0.0, pitch := 1.0) -> void:
	if Prefs.muted or _pool.is_empty() or not _streams.has(sound_name):
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _streams[sound_name]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


# ---------------------------------------------------------------- synthesis

func _build_streams() -> void:
	# keyboard ticks: a click of high-passed noise + a small low thump
	_streams["tick0"] = _make(_tick(0.020, 2600.0, 150.0, 11), RATE)
	_streams["tick1"] = _make(_tick(0.022, 2100.0, 130.0, 23), RATE)
	_streams["tick2"] = _make(_tick(0.018, 3200.0, 170.0, 37), RATE)
	# new message: two soft sine notes, a fifth apart (hollow, cold)
	_streams["notify"] = _make(_notes([[660.0, 0.0, 0.16], [990.0, 0.09, 0.20]], 0.30, 0.28), RATE)
	_streams["click"] = _make(_tick(0.012, 1500.0, 900.0, 5, 0.55), RATE)
	# error: two falling low notes, slightly detuned for an uneasy beat
	_streams["error"] = _make(_notes([[233.0, 0.0, 0.14], [174.6, 0.11, 0.20]], 0.34, 0.40, 1.012), RATE)
	# clue found / hypothesis formed: rising fifth / short arpeggio
	_streams["clue"] = _make(_notes([[440.0, 0.0, 0.14], [660.0, 0.07, 0.22]], 0.32, 0.26), RATE)
	_streams["success"] = _make(_notes([[440.0, 0.0, 0.16], [660.0, 0.08, 0.18], [880.0, 0.16, 0.30]], 0.50, 0.26), RATE)
	_streams["hum"] = _hum()


func _make(samples: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	w.data = data
	return w


func _tick(length: float, hp_hz: float, thump_hz: float, seed_value: int, gain := 0.5) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		var hp := noise - prev  # crude high-pass: differentiate
		prev = noise
		var env := exp(-t / (length * 0.22))
		var thump := sin(TAU * thump_hz * t) * exp(-t / (length * 0.4)) * 0.6
		var ring := sin(TAU * hp_hz * t) * exp(-t / (length * 0.3)) * 0.35
		out[i] = (hp * 0.5 * env + thump + ring) * gain
	return out


## notes: [[freq, start_s, decay_s]] summed; soft 4 ms attack, exponential decay.
func _notes(notes: Array, length: float, gain: float, detune := 1.0) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for note in notes:
		var f: float = note[0]
		var start: float = note[1]
		var decay: float = note[2]
		var i0 := int(start * RATE)
		for i in range(i0, n):
			var t := float(i - i0) / RATE
			var att := minf(1.0, t / 0.004)
			var env := att * exp(-t / decay)
			if env < 0.001:
				break
			var s := sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.0 * t) * exp(-t / (decay * 0.5))
			if detune != 1.0:
				s += 0.6 * sin(TAU * f * detune * t)
			out[i] += s * env * gain * 0.5
	# fade the last 8 ms so nothing ends on a click
	var fade := mini(n, int(0.008 * RATE))
	for i in fade:
		out[n - 1 - i] *= float(i) / fade
	return out


## Low drone: 55 Hz + a 0.5 Hz-detuned twin (slow beating), octave + faint
## upper partial, slow tremolo. All frequencies are multiples of 0.25 Hz so the
## 4-second buffer loops with no seam.
func _hum() -> AudioStreamWAV:
	var n := AMBIENT_RATE * AMBIENT_SECONDS
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / AMBIENT_RATE
		var trem := 0.8 + 0.2 * sin(TAU * 0.25 * t)
		var s := 0.50 * sin(TAU * 55.0 * t) + 0.40 * sin(TAU * 55.5 * t) \
			+ 0.22 * sin(TAU * 110.0 * t) + 0.06 * sin(TAU * 220.25 * t)
		out[i] = s * trem * 0.7
	var w := _make(out, AMBIENT_RATE)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w
