class_name IceSpirit
extends Enemy
## 얼음 정령: 제자리에 떠서 얼음탄을 뿌린다. 퍼지던 탄이 얼어붙었다가 하나씩 플레이어를 노린다.

const CHARGE := 0.7
var _next := 1.7
var _hover := 210.0
var _x0 := 360.0


func _spawn(cfg: Dictionary) -> void:
	hp = 170.0
	points = 420
	radius = 44.0
	body_radius = 30.0
	boom_size = 180.0
	make_body(preload("res://assets/sprites/ice_spirit.png"))
	_hover = cfg.get("hover", 210.0)
	_x0 = position.x


func _behave(dt: float) -> void:
	if age > 13.0:
		position.y += 190.0 * dt
	else:
		position.y = lerpf(position.y, _hover, 1.0 - exp(-1.8 * dt))
		position.x = _x0 + sin(age * 0.9) * 34.0
	body.position.y = 4.0 * sin(age * 2.4)
	queue_redraw()
	_next -= dt
	if _next <= 0.0 and on_screen() and age < 13.0:
		_next = 3.0 / hard
		battle.bullets.ice_ring(position, 8, 250.0, 0.55, 0.6, 330.0, battle.rng.randf() * TAU)
		Sfx.play("freeze", 0.1, 0.5)


## 쏘기 직전에 서리 고리가 조여든다.
func _draw() -> void:
	var k := clampf(1.0 - _next / CHARGE, 0.0, 1.0)
	if k > 0.0 and age < 13.0:
		draw_arc(Vector2.ZERO, lerpf(112.0, 66.0, k), 0.0, TAU, 28, Color(0.80, 0.95, 1.0, 0.8 * k), 6.0)
