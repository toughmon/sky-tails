class_name Phoenix
extends Enemy
## 자폭 불새: 경고선을 띄운 뒤 그 자리로 급강하해 폭발한다.

enum Step { ENTER, AIM, DIVE }

const BLAST := 78.0
var _step := Step.ENTER
var _timer := 0.0
var _mark := Vector2.ZERO
var _hover := 150.0
var _warn: Sprite2D
var _aim_time := 0.95


func _spawn(cfg: Dictionary) -> void:
	hp = 46.0
	points = 220
	radius = 36.0
	body_radius = 24.0
	boom_size = 170.0
	make_body(preload("res://assets/sprites/phoenix.png"))
	_hover = cfg.get("hover", 150.0)
	_aim_time = 0.95 / sqrt(hard)


func _behave(dt: float) -> void:
	flap(16.0, 4.0)
	match _step:
		Step.ENTER:
			position.y = move_toward(position.y, _hover, 330.0 * dt)
			if position.y >= _hover:
				_step = Step.AIM
				_timer = _aim_time
				_warn = Sprite2D.new()
				_warn.texture = preload("res://assets/fx/warning.png")
				_warn.top_level = false
				add_child(_warn)
				Sfx.play("warn", 0.0, 0.8)
		Step.AIM:
			_timer -= dt
			# 마지막 0.35초는 목표를 고정해서 피할 틈을 준다
			if _timer > 0.35:
				_mark = battle.player.position
			body.rotation = lerp_angle(body.rotation, (_mark - position).angle() - PI / 2.0, 1.0 - exp(-10.0 * dt))
			_warn.position = _mark - position
			_warn.scale = Vector2.ONE * (2.9 + 0.2 * sin(age * 22.0))
			_warn.rotation = 0.0
			if _timer <= 0.0:
				_step = Step.DIVE
		Step.DIVE:
			_warn.position = _mark - position
			position = position.move_toward(_mark, 1020.0 * dt)
			if position.distance_to(_mark) < 6.0:
				_detonate()
	queue_redraw()


func _detonate() -> void:
	gone = true
	battle.fx.explode(position, 210.0)
	battle.shake(6.0)
	Sfx.play("boom")
	if hard > 1.05:
		battle.bullets.ring(position, 8, 210.0, battle.rng.randf() * TAU)
	if battle.player.position.distance_to(position) < BLAST:
		battle.hit_player()


func _draw() -> void:
	if _step == Step.ENTER:
		return
	var to := _mark - position
	var a := 0.35 + 0.25 * sin(age * 26.0)
	draw_line(Vector2.ZERO, to, Color(1.0, 0.15, 0.55, a * 0.5), 12.0)
	draw_line(Vector2.ZERO, to, Color(1.0, 0.45, 0.75, a + 0.2), 3.0)
