class_name RuneOrb
extends Enemy
## 룬 오브: 느리게 하강하는 고정 포대. 방사형 탄막.

const PULSE_GAP := 1.75
var _next := 1.6
var _spin := 0.0
var _pulse := 0.0


func _spawn(_cfg: Dictionary) -> void:
	hp = 210.0
	points = 450
	radius = 48.0
	body_radius = 34.0
	boom_size = 190.0
	make_body(preload("res://assets/sprites/rune_orb.png"))


func _behave(dt: float) -> void:
	position.y += (130.0 if position.y < 120.0 else 34.0 if age < 15.0 else 190.0) * dt
	_pulse = maxf(0.0, _pulse - dt * 2.0)
	body.position.y = 4.0 * sin(age * 3.0)
	queue_redraw()
	_next -= dt
	if _next <= 0.0 and on_screen():
		_next = PULSE_GAP / hard
		_pulse = 1.0
		_spin += 0.17
		battle.bullets.ring(position, 12 if hard < 1.15 else 14, 190.0, _spin)


## 쏘기 직전에 고리가 조여들어 박자를 알려 준다.
func _draw() -> void:
	var k := clampf(1.0 - _next / 0.6, 0.0, 1.0)
	if k > 0.0:
		draw_arc(Vector2.ZERO, lerpf(104.0, 62.0, k), 0.0, TAU, 28, Color(0.45, 1.0, 0.92, 0.75 * k), 6.0)
	if _pulse > 0.0:
		draw_circle(Vector2.ZERO, 74.0, Color(0.6, 1.0, 0.95, 0.35 * _pulse))
