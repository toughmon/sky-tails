class_name StormHarpy
extends Boss
## 정예 번개 하피: 넓게 날아다니며 세로 번개를 내리친다. 지치면 번개가 화면 전체에 줄지어 떨어진다.

var _bolt := 1.2
var _fan := 0.8
var _side := 1.0


func _spawn(_cfg: Dictionary) -> void:
	title = "번개 하피"
	hp = 3300.0
	points = 4000
	boom_size = 360.0
	gifts = ["p", "s"]
	home = Vector2(360, 270)
	sway = Vector2(215, 26)
	sway_rate = Vector2(1.05, 1.9)
	pace = 2.6
	hull_top = -10.0
	hull_bottom = 70.0
	hull_width = 78.0
	weak = Vector2(0, 40)
	position = Vector2(360, -200)
	make_body(preload("res://assets/sprites/storm_harpy.png"), Vector2(30, 60))


func _attack(dt: float) -> void:
	flap(9.0, 8.0)
	_fan -= dt
	if _fan <= 0.0:
		_fan = 1.15 / hard
		_side = -_side
		battle.bullets.aimed(position + Vector2(120.0 * _side, -10), battle.player.position, 330.0, 3, 0.42)
	_bolt -= dt
	if _bolt > 0.0:
		return
	var x := battle.player.position.x
	if enraged():
		# 화면을 빗살처럼 나눠 치되 칸 사이는 비워 둔다
		_bolt = 2.7 / hard
		var from := fposmod(x, 152.0)
		for i in 6:
			_drop_bolt(from + 152.0 * (i - 1), 0.95 + 0.05 * i)
	else:
		_bolt = 2.2 / hard
		for k: float in [0.0, -1.0, 1.0]:
			_drop_bolt(x + k * battle.rng.randf_range(130.0, 200.0), 0.95 + 0.12 * absf(k))


func _drop_bolt(x: float, warn: float) -> void:
	if x > 10.0 and x < 710.0:
		battle.hazards.strike(Vector2(x, 0), Vector2(x, battle.bounds.end.y), 52.0, warn, 0.32)
