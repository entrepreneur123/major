extends Node
## Autoload "Sfx": plays the pre-rendered WAVs in res://assets/sfx through a small voice pool.
## play(&"hit_light") picks a random variant when hit_light_1.wav, hit_light_2.wav ... exist.
## Unknown ids are ignored (so gameplay code never has to care whether a sound shipped).

const DIR := "res://assets/sfx"
const VOICES := 14
const MIN_GAP := 0.045            # seconds between two plays of the same id

var _streams: Dictionary = {}     # id -> Array[AudioStream] (variants)
var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _last: Dictionary = {}        # id -> real time
var _rng := RandomNumberGenerator.new()      # its own: whether a sound is played goes by the real clock, and no other die may hang on that
var _bgm: AudioStreamPlayer
var _missing: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	_bgm = AudioStreamPlayer.new()
	_bgm.volume_db = -16.0
	add_child(_bgm)
	# Thirty hits at once add up to more than full scale: held under it here, or the biggest moments crackle.
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)
	_scan()


## Stop every voice and drop the streams when the game closes: a sound still playing at exit keeps
## its stream alive and the engine reports it as leaked.
func _exit_tree() -> void:
	Brush.let_go()
	for v in _voices:
		v.stop()
		v.stream = null
	if _bgm != null:
		_bgm.stop()
		_bgm.stream = null
	_streams.clear()


func _scan() -> void:
	var da := DirAccess.open(DIR)
	if da == null:
		return
	var names: Dictionary = {}
	for f in da.get_files():
		# exported builds list "<name>.wav.import" instead of the source file
		var n := f.trim_suffix(".import")
		if n.ends_with(".wav") or n.ends_with(".ogg"):
			names[n] = true
	for n: String in names:
		var res := load(DIR + "/" + n) as AudioStream
		if res == null:
			continue
		var id := n.get_basename()
		var base := id
		var us := id.rfind("_")
		if us > 0 and id.substr(us + 1).is_valid_int():
			base = id.substr(0, us)
		if not _streams.has(base):
			_streams[base] = []
		_streams[base].append(res)
		if base != id:
			_streams[id] = [res]


func has(id: StringName) -> bool:
	return _streams.has(String(id))


func play(id: StringName, volume: float = 1.0, pitch: float = 1.0) -> void:
	if not Save.sound or id == &"":
		return
	var key := String(id)
	if not _streams.has(key):
		if OS.is_debug_build() and not _missing.has(key):
			_missing[key] = true
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(key, -1.0)) < MIN_GAP:
		return
	_last[key] = now
	var list: Array = _streams[key]
	for i in VOICES:                      # one that is silent; the oldest is cut short only when all of them are busy
		if not _voices[_next].playing:
			break
		_next = (_next + 1) % VOICES
	var v := _voices[_next]
	_next = (_next + 1) % VOICES
	v.stream = list[_rng.randi() % list.size()]
	v.pitch_scale = clampf(pitch * _rng.randf_range(0.97, 1.03), 0.3, 3.0)
	v.volume_db = linear_to_db(clampf(volume, 0.0, 1.5))
	v.play()


func bgm(on: bool) -> void:
	if not _streams.has("bgm_loop"):
		return
	if on and Save.sound:
		if not _bgm.playing:
			_bgm.stream = _streams["bgm_loop"][0]
			_bgm.play()
	else:
		_bgm.stop()


func missing_ids() -> Array:
	return _missing.keys()
