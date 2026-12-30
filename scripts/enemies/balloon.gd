class_name Balloon
extends Enemy
## 풍선 몬스터: 공격하지 않지만 터뜨리면 마법탄을 사방으로 뿌린다. 몸 색이 적 탄과 같은 것은 그 신호다.

var _x0 := 360.0
var _phase := 0.0


func _spawn(_cfg: Dictionary) -> void:
	hp = 72.0
	points = 200
	radius = 48.0
	body_radius = 36.0
	boom_size = 150.0
	make_body(preload("res://assets/sprites/balloon.png"))
	_x0 = position.x
	_phase = battle.rng.randf() * TAU


func _behave(dt: float) -> void:
	position.y += (130.0 if position.y < 60.0 else 74.0) * dt
	position.x = _x0 + sin(age * 1.3 + _phase) * 30.0
	body.position.y = 6.0 * sin(age * 2.2 + _phase)


func on_killed() -> void:
	if not battle.player.is_breathing():
		battle.bullets.ring(position, 10, 170.0, battle.rng.randf() * TAU)
