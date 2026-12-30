extends Node
## 효과음 재생. 오토로드 이름: Sfx

const NAMES := ["shot", "hit", "boom", "bigboom", "graze", "switch", "item", "power", "star", "hurt",
	"shield", "ready", "warn", "breath", "clear", "fail", "ui",
	"shot_wind", "shot_magic", "shot_leaf", "rain", "meteor", "spirit",
	"zap", "tick", "freeze", "roar", "slam"]
## 같은 소리가 한꺼번에 겹쳐 시끄러워지지 않도록 하는 최소 간격(초).
const MIN_GAP := {"shot": 0.11, "hit": 0.06, "star": 0.045, "graze": 0.05, "boom": 0.05, "zap": 0.10}
const VOICES := 14

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _last := {}
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n: String in NAMES:
		_streams[n] = load("res://assets/sfx/%s.wav" % n)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)


func play(sound: String, pitch_jitter := 0.05, volume := 1.0) -> void:
	var vol := GameState.sfx_volume * volume
	if vol <= 0.01:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(sound, -10.0)) < float(MIN_GAP.get(sound, 0.02)):
		return
	_last[sound] = now
	var p := _voices[_next]
	for i in VOICES:
		var c := _voices[(_next + i) % VOICES]
		if not c.playing:
			p = c
			break
	_next = (_next + 1) % VOICES
	p.stream = _streams[sound]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = linear_to_db(vol)
	p.play()


func stop(sound: String) -> void:
	for p in _voices:
		if p.playing and p.stream == _streams[sound]:
			p.stop()
