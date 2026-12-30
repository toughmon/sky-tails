class_name Goblin
extends Enemy
## 고블린 기수: 옆에서 나타나 화면을 가로지르며 돌을 줄줄이 떨어뜨린다.
## 나오는 쪽은 배치표의 x 로 정한다(360 미만이면 왼쪽).

var _dir := 1.0
var _y0 := 200.0
var _next := 0.0


func _spawn(cfg: Dictionary) -> void:
	hp = 64.0
	points = 240
	radius = 44.0
	body_radius = 28.0
	boom_size = 160.0
	make_body(preload("res://assets/sprites/goblin.png"))
	_dir = 1.0 if position.x < 360.0 else -1.0
	_y0 = cfg.get("hover", 210.0)
	position = Vector2(-110.0 if _dir > 0.0 else 830.0, _y0)
	_next = battle.rng.randf_range(0.6, 0.9)


func _behave(dt: float) -> void:
	position = Vector2(position.x + 200.0 * _dir * dt, _y0 + sin(age * 2.6) * 26.0)
	flap(12.0, 6.0)
	_next -= dt
	if _next <= 0.0 and position.x > 30.0 and position.x < 690.0:
		_next = 0.62 / hard
		battle.bullets.fire(position + Vector2(0, 50), Vector2(34.0 * _dir, 130.0), 36.0, 120.0)
