class_name Harpy
extends Enemy
## 위버 하피: 사인파로 흔들며 3연발.

var _x0 := 360.0
var _amp := 130.0
var _phase := 0.0
var _burst := 0
var _next := 1.2


func _spawn(cfg: Dictionary) -> void:
	hp = 58.0
	points = 180
	radius = 42.0
	body_radius = 28.0
	boom_size = 145.0
	make_body(preload("res://assets/sprites/harpy.png"))
	_x0 = position.x
	_amp = cfg.get("amp", 130.0)
	_phase = cfg.get("phase", 0.0)
	_next = battle.rng.randf_range(1.0, 1.7) / hard


func _behave(dt: float) -> void:
	position.y += 118.0 * dt
	position.x = clampf(_x0 + sin(age * 2.1 + _phase) * _amp, 50.0, 670.0)
	flap(8.0, 5.0)
	body.flip_h = cos(age * 2.1 + _phase) > 0.0      # 그림은 왼쪽을 보고 있다
	_next -= dt
	if _next <= 0.0 and on_screen():
		battle.bullets.aimed(position + Vector2(0, 40), battle.player.position, 300.0)
		_burst += 1
		_next = 0.15
		if _burst >= 3:
			_burst = 0
			_next = 2.3 / hard
