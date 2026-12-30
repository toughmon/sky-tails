class_name Gargoyle
extends Enemy
## 정찰 가고일: 직선 하강, 단발 마법탄.

var _speed := 165.0
var _shoot_at := 1.0
var _vx := 0.0


func _spawn(cfg: Dictionary) -> void:
	hp = 30.0
	points = 100
	radius = 36.0
	make_body(preload("res://assets/sprites/gargoyle.png"))
	_speed = cfg.get("speed", 165.0)
	_vx = cfg.get("vx", 0.0)
	_shoot_at = battle.rng.randf_range(0.7, 1.7) / hard


func _behave(dt: float) -> void:
	position += Vector2(_vx, _speed) * dt
	flap(9.0, 6.0)
	if age >= _shoot_at and on_screen():
		_shoot_at = INF
		battle.bullets.aimed(position + Vector2(0, 26), battle.player.position, 270.0)
