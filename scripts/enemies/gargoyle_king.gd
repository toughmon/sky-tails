class_name GargoyleKing
extends Boss
## 정예 가고일 왕: 부채꼴 포효, 가고일 소환, 몸을 치켜든 뒤 내려찍는 충격파.

const MOUTH := Vector2(0, 10)

var _shot := 1.0
var _slam := 3.4
var _call := 5.0
var _step := 0              # 0 대기, 1 치켜들기, 2 내려찍기
var _step_left := 0.0


func _spawn(_cfg: Dictionary) -> void:
	title = "가고일 왕"
	hp = 3800.0
	points = 3500
	boom_size = 360.0
	gifts = ["p", "s"]
	home = Vector2(360, 280)
	sway = Vector2(170, 12)
	hull_top = -40.0
	hull_bottom = 60.0
	hull_width = 88.0
	weak = Vector2(0, 30)
	position = Vector2(360, -200)
	make_body(preload("res://assets/sprites/gargoyle_king.png"), Vector2(32, 62))


func _attack(dt: float) -> void:
	flap(5.0 if _step == 0 else 14.0, 7.0)
	if _step > 0:
		_pound(dt)
		return
	_shot -= dt
	if _shot <= 0.0:
		_shot = 1.5 / hard
		battle.bullets.aimed(position + MOUTH, battle.player.position, 285.0, 5, 0.85, 34.0)
	_call -= dt
	if _call <= 0.0:
		_call = 6.5 / hard
		for k: float in [-1.0, 1.0]:
			battle.spawn({"kind": "gargoyle", "x": 360.0 + 250.0 * k, "vx": -40.0 * k, "speed": 190.0})
	_slam -= dt
	if _slam <= 0.0:
		_slam = 4.4 / hard
		_step = 1
		_step_left = 0.75
		lift = Vector2(0, -70)
		pace = 5.0
		Sfx.play("warn", 0.0, 0.8)


func _pound(dt: float) -> void:
	_step_left -= dt
	if _step_left > 0.0:
		return
	if _step == 1:
		_step = 2
		_step_left = 0.24
		lift = Vector2(0, 130)
		pace = 13.0
		return
	_step = 0
	lift = Vector2.ZERO
	pace = 1.6
	battle.bullets.ring(position + Vector2(0, 90), 18, 205.0, battle.rng.randf() * TAU, 34.0)
	battle.fx.shock(position + Vector2(0, 90), 260.0, Color(1.0, 0.45, 0.75), 0.5)
	battle.shake(12.0)
	Sfx.play("slam")
