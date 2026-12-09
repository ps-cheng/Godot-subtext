extends Node
## Sound (autoload "Sfx").
##
## Every sound has a NAME. By default it is synthesized in code at startup
## (soft sine/bell tones, low-passed, no harsh waveforms). If a file named
##   assets/sfx/<name>.wav   (or .ogg / .mp3)
## exists, it REPLACES the synthesized sound — drop real recordings in and
## nothing else needs to change. Names + details: docs/UI說明.md「音效」.
##
## Density rule: nothing fires rapidly. Each sound has a minimum gap
## (MIN_GAP), so repeated calls inside that gap are dropped.
##
## Layering (2026-12): UI clicks are barely there; board handling is short and
## dry (card_drop, pin); only a formed inference gets the full, ringing sound
## (success).
##
## Buses (created at runtime): Master -> "SFX", "Ambient".
## M toggles mute (see Prefs.muted). Master volume: MASTER_DB.

const MASTER_DB := -4.0       # master volume
const SFX_DB := -9.0
const AMBIENT_DB := -30.0     # low hum, barely there
const RATE := 44100
const AMBIENT_RATE := 22050
const AMBIENT_SECONDS := 4    # loop length; hum frequencies are multiples of 1/4 Hz so it loops seamlessly
const POOL := 6

## Folder searched for replacement files (a test can point it elsewhere).
var override_dir := "res://assets/sfx/"
const OVERRIDE_EXTS := ["wav", "ogg", "mp3"]

## Per-sound volume offset (dB, on top of the SFX bus).
const VOLUME_DB := {
	"notify": -2.0, "iris_reply": -6.0, "click": -15.0,
	"error": -3.0, "clue": -3.0, "success": -1.0,
	"think": -11.0, "capture": -5.0,
	"card_drop": -7.0, "pin": -9.0,
}
## Minimum seconds between two plays of the same sound.
const MIN_GAP := {
	"notify": 0.45, "iris_reply": 0.5, "click": 0.06,
	"error": 0.4, "clue": 0.4, "success": 0.5,
	"think": 1.5, "capture": 0.25,
	"card_drop": 0.08, "pin": 0.06,
}

var _streams := {}
var _source := {}             # sound name -> "synth" or the replacement file path
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _ambient: AudioStreamPlayer
var _last_play := {}          # sound name -> msec of the last accepted play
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

## A human message arrived: one short, pleasant "SMS received" chime.
func notify() -> void:
	_play("notify")


## IRIS replied: one short burst of soft key taps (played once per reply).
func iris_reply() -> void:
	_play("iris_reply")


## IRIS thinks: a new thought bubble appears (rate limited: one per burst).
func think() -> void:
	_play("think")


## Capture (擷取) succeeded: a soft camera shutter.
func capture() -> void:
	_play("capture")


## Any button: a tiny, very light tick (the quietest layer).
func click() -> void:
	_play("click")


## Inference board: a card set down on the cork — short, dry paper thud.
func card_drop() -> void:
	_play("card_drop")


## Inference board: a thread pinned between two cards — a short dry tick.
func pin() -> void:
	_play("pin")


func error() -> void:
	_play("error")


func clue() -> void:
	_play("clue")


func success() -> void:
	_play("success")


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


## Names of all sounds (each can be replaced by assets/sfx/<name>.wav|ogg).
func sound_names() -> Array:
	return _streams.keys()


func stream(sound_name: String) -> AudioStream:
	return _streams.get(sound_name)


## "synth", or the path of the replacement file in use.
func source_of(sound_name: String) -> String:
	return _source.get(sound_name, "")


## Re-scan override_dir (e.g. after changing it). Returns the replaced names.
func reload_overrides() -> Array:
	var replaced := []
	for n in _streams.keys():
		var res := _find_override(n)
		if res.stream != null:
			_streams[n] = res.stream
			_source[n] = res.path
			replaced.append(n)
	if _ambient != null:
		var was_playing := _ambient.playing
		_ambient.stream = _streams["hum"]
		if was_playing:
			_ambient.play()
	return replaced


func _apply_mute() -> void:
	AudioServer.set_bus_mute(0, Prefs.muted)


func _play(sound_name: String, extra_db := 0.0) -> bool:
	if Prefs.muted or _pool.is_empty() or not _streams.has(sound_name):
		return false
	var now := Time.get_ticks_msec()
	var gap: float = MIN_GAP.get(sound_name, 0.05)
	if now - int(_last_play.get(sound_name, -100000)) < int(gap * 1000.0):
		return false
	_last_play[sound_name] = now
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _streams[sound_name]
	p.volume_db = float(VOLUME_DB.get(sound_name, 0.0)) + extra_db
	p.pitch_scale = 1.0
	p.play()
	return true


# ---------------------------------------------------------------- file overrides

func _find_override(sound_name: String) -> Dictionary:
	for ext in OVERRIDE_EXTS:
		var path: String = override_dir.path_join("%s.%s" % [sound_name, ext])
		var s: AudioStream = null
		if ResourceLoader.exists(path):
			s = load(path) as AudioStream
		if s == null and FileAccess.file_exists(path):
			s = _load_raw(path, ext)   # not imported by the editor yet
		if s != null:
			_loop_if_ambient(sound_name, s)
			return {"stream": s, "path": path}
	return {"stream": null, "path": ""}


func _load_raw(path: String, ext: String) -> AudioStream:
	match ext:
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
	return null


func _loop_if_ambient(sound_name: String, s: AudioStream) -> void:
	if sound_name != "hum":
		return
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = (s.data.size() / 2) if s.format == AudioStreamWAV.FORMAT_16_BITS else s.data.size()
	elif s is AudioStreamOggVorbis or s is AudioStreamMP3:
		s.loop = true


# ---------------------------------------------------------------- synthesis

func _build_streams() -> void:
	# single soft key taps (the building blocks of "iris_reply")
	var taps: Array[PackedFloat32Array] = [
		_key_tap(0.045, 2400.0, 170.0, 11),
		_key_tap(0.045, 2000.0, 150.0, 23),
		_key_tap(0.045, 2800.0, 190.0, 37),
	]
	for i in 3:
		_streams["tick%d" % i] = _make(taps[i], RATE)
	# human message: two soft bell notes, rising (G5 -> D6), like a gentle SMS chime
	_streams["notify"] = _make(_bells([[784.0, 0.0, 0.10], [1174.7, 0.11, 0.17]], 0.42, 0.55, 5200.0), RATE)
	# IRIS reply: ~0.4 s of key taps, irregular rhythm, fading out
	_streams["iris_reply"] = _make(_typing_burst(taps), RATE)
	_streams["click"] = _make(_soft_click(), RATE)
	# board handling: short and dry (no ring)
	_streams["card_drop"] = _make(_card_drop(), RATE)
	_streams["pin"] = _make(_pin_tick(), RATE)
	# error: two low falling notes, rounded (low-passed, no buzz)
	_streams["error"] = _make(_bells([[233.1, 0.0, 0.12], [174.6, 0.12, 0.18]], 0.46, 0.5, 1800.0, 0.0), RATE)
	# clue / success: gentle rising chimes
	_streams["clue"] = _make(_bells([[523.3, 0.0, 0.10], [784.0, 0.09, 0.20]], 0.50, 0.5, 4500.0), RATE)
	# inference formed: the one FULL sound — a rising arpeggio that lands on a
	# sustained chord with a soft tail
	_streams["success"] = _make(_success(), RATE)
	# IRIS thought: one high, glassy note with a slow attack, very quiet (cold, inward)
	_streams["think"] = _make(_glass(1567.98, 0.42), RATE)
	_streams["capture"] = _make(_shutter(), RATE)
	_streams["hum"] = _hum()
	for n in _streams.keys():
		_source[n] = "synth"
	reload_overrides()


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


## One-pole low-pass, in place.
func _lowpass(x: PackedFloat32Array, cutoff: float, rate := RATE) -> void:
	var a := 1.0 - exp(-TAU * cutoff / rate)
	var y := 0.0
	for i in x.size():
		y += a * (x[i] - y)
		x[i] = y


## Fade the tail so nothing ends on a click.
func _fade_tail(x: PackedFloat32Array, seconds := 0.012) -> void:
	var fade := mini(x.size(), int(seconds * RATE))
	for i in fade:
		x[x.size() - 1 - i] *= float(i) / fade


## A soft key tap: low-passed noise burst + a rounded low thump. No hard edges.
func _key_tap(length: float, noise_hz: float, thump_hz: float, seed_value: int) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var noise := PackedFloat32Array()
	noise.resize(n)
	for i in n:
		noise[i] = rng.randf_range(-1.0, 1.0)
	_lowpass(noise, noise_hz)
	_lowpass(noise, noise_hz)
	for i in n:
		var t := float(i) / RATE
		var att := minf(1.0, t / 0.0015)
		var env_n := att * exp(-t / 0.006)
		var env_t := att * exp(-t / 0.012)
		out[i] = noise[i] * env_n * 0.9 + sin(TAU * thump_hz * t) * env_t * 0.45
	_fade_tail(out, 0.008)
	return out


## Taps scheduled with a fixed irregular rhythm (deterministic), growing then fading.
func _typing_burst(taps: Array[PackedFloat32Array]) -> PackedFloat32Array:
	var times := [0.0, 0.055, 0.10, 0.165, 0.21, 0.275, 0.32, 0.395]
	var amps := [0.7, 0.85, 0.75, 1.0, 0.8, 0.9, 0.6, 0.45]
	var order := [0, 1, 2, 1, 0, 2, 1, 0]
	var n := int(0.5 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in times.size():
		var tap := taps[order[k]]
		var i0 := int(float(times[k]) * RATE)
		for i in tap.size():
			if i0 + i < n:
				out[i0 + i] += tap[i] * float(amps[k]) * 0.8
	_lowpass(out, 4200.0)
	_fade_tail(out, 0.02)
	return out


## Short, round UI tap: a quick falling sine "blip", barely audible (very
## light: the quietest, shortest layer).
func _soft_click() -> PackedFloat32Array:
	var n := int(0.022 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := 640.0 + 300.0 * exp(-t / 0.004)
		ph += TAU * f / RATE
		out[i] = sin(ph) * minf(1.0, t / 0.002) * exp(-t / 0.005) * 0.4
	_lowpass(out, 3000.0)
	_fade_tail(out, 0.005)
	return out


## A paper card set down on cork: a dull low thump + a short brush of
## low-passed noise. Dry (no ring), ~0.08 s.
func _card_drop() -> PackedFloat32Array:
	var n := int(0.08 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var noise := PackedFloat32Array()
	noise.resize(n)
	for i in n:
		noise[i] = rng.randf_range(-1.0, 1.0)
	_lowpass(noise, 1600.0)
	_lowpass(noise, 1600.0)
	for i in n:
		var t := float(i) / RATE
		var att := minf(1.0, t / 0.002)
		out[i] = noise[i] * att * exp(-t / 0.012) * 1.1 + sin(TAU * 95.0 * t) * att * exp(-t / 0.018) * 0.7
	_lowpass(out, 2200.0)
	_fade_tail(out, 0.015)
	return out


## A push-pin pressed in: a tiny bright tick, then a softer second one. ~0.05 s.
func _pin_tick() -> PackedFloat32Array:
	var n := int(0.05 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var parts := [[0.0, 1.0, 3800.0, 420.0, 13], [0.018, 0.45, 3000.0, 300.0, 29]]
	for p in parts:
		var tap := _key_tap(0.03, p[2], p[3], p[4])
		var i0 := int(float(p[0]) * RATE)
		for i in tap.size():
			if i0 + i < n:
				out[i0 + i] += tap[i] * float(p[1])
	_fade_tail(out, 0.01)
	return out


## Inference formed (the full layer): C5-E5-G5-C6 arpeggio landing on a held
## chord (sine + octave + fifth partials, slow decay) and a soft echo tail. ~1.3 s.
func _success() -> PackedFloat32Array:
	var length := 1.3
	var out := _bells([[523.3, 0.0, 0.16], [659.3, 0.08, 0.18], [784.0, 0.16, 0.22], [1046.5, 0.24, 0.5]], length, 0.42, 5200.0, 0.08)
	var n := out.size()
	# the held chord under the last note
	var i0 := int(0.24 * RATE)
	for i in range(i0, n):
		var t := float(i - i0) / RATE
		var att := minf(1.0, t / 0.06)
		var env := att * exp(-t / 0.42)
		var s := sin(TAU * 261.6 * t) * 0.5 + sin(TAU * 392.0 * t) * 0.35 + sin(TAU * 523.3 * t) * 0.3 + sin(TAU * 659.3 * t) * 0.18
		out[i] += s * env * 0.16
	# a soft echo (two taps) for the tail
	var echo := out.duplicate()
	for d in [[0.11, 0.28], [0.23, 0.14]]:
		var k := int(float(d[0]) * RATE)
		for i in range(k, n):
			out[i] += echo[i - k] * float(d[1])
	_lowpass(out, 5000.0)
	var peak := 0.0
	for v in out:
		peak = maxf(peak, absf(v))
	if peak > 0.85:
		for i in n:
			out[i] *= 0.85 / peak
	_fade_tail(out, 0.08)
	return out


## Soft bell/marimba-like notes summed: notes = [[freq, start_s, decay_s]].
## sine + quiet octave (fast decay) + quiet inharmonic partial (bell colour);
## 8 ms attack, exponential decay, then low-passed at `cutoff`.
func _bells(notes: Array, length: float, gain: float, cutoff: float, bell := 0.06) -> PackedFloat32Array:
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
			var att := minf(1.0, t / 0.008)
			att = att * att * (3.0 - 2.0 * att)   # smoothstep
			var env := att * exp(-t / decay)
			if env < 0.0008:
				break
			var s := sin(TAU * f * t) \
				+ 0.20 * sin(TAU * f * 2.0 * t) * exp(-t / (decay * 0.5)) \
				+ bell * sin(TAU * f * 2.76 * t) * exp(-t / (decay * 0.25))
			out[i] += s * env * gain * 0.5
	_lowpass(out, cutoff)
	_fade_tail(out)
	return out


## A soft camera shutter: two low-passed noise clicks (open / close) with a
## round low thump, the second one quieter. ~0.16 s.
func _shutter() -> PackedFloat32Array:
	var n := int(0.16 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var parts := [[0.0, 1.0, 2600.0, 130.0, 41], [0.075, 0.6, 3200.0, 170.0, 59]]
	for p in parts:
		var tap := _key_tap(0.05, p[2], p[3], p[4])
		var i0 := int(float(p[0]) * RATE)
		for i in tap.size():
			if i0 + i < n:
				out[i0 + i] += tap[i] * float(p[1])
	_lowpass(out, 5000.0)
	_fade_tail(out, 0.02)
	return out


## A cold, glassy tone: slow (25 ms) attack, a faint fifth above, a slight
## downward drift; low-passed. Used for IRIS thoughts.
func _glass(f: float, length: float) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph1 := 0.0
	var ph2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var att := minf(1.0, t / 0.025)
		att = att * att * (3.0 - 2.0 * att)
		var env := att * exp(-t / 0.13)
		var ff := f * (1.0 - 0.012 * t / length)
		ph1 += TAU * ff / RATE
		ph2 += TAU * ff * 1.5 / RATE
		out[i] = (sin(ph1) + 0.18 * sin(ph2) * exp(-t / 0.06)) * env * 0.42
	_lowpass(out, 3800.0)
	_fade_tail(out, 0.03)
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
