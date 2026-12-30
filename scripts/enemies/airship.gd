class_name Airship
extends Enemy
## 중간보스 전쟁 비행선: 양쪽 발리스타 + 가고일 사출. 체력이 절반 아래면 방사탄을 섞는다.

const NAME := "전쟁 비행선"
const BALLISTA := Vector2(150, 118)
const HATCH := Vector2(0, 150)

var _side := 1.0
var _shot := 1.6
var _bay := 3.5
var _nova := 2.0
var _smoke := 0.0


func _spawn(_cfg: Dictionary) -> void:
	is_boss = true
	hp = 6200.0
	points = 5000
	boom_size = 420.0
	position = Vector2(360, -330)
	make_body(preload("res://assets/sprites/airship.png"), Vector2(36, 70))


func _behave(dt: float) -> void:
	var home := Vector2(360 + sin(age * 0.55) * 150.0, 292 + sin(age * 0.9) * 14.0)
	if age < 2.6:
		position = position.lerp(Vector2(360, 292), 1.0 - exp(-2.2 * dt))
	else:
		position = position.lerp(home, 1.0 - exp(-1.6 * dt))
	if age < 2.4:
		return
	var enraged := hp < max_hp * 0.5
	_shot -= dt
	if _shot <= 0.0:
		_shot = (0.95 if enraged else 1.2) / hard
		_side = -_side
		var at := position + BALLISTA * Vector2(_side, 1.0)
		battle.bullets.aimed(at, battle.player.position, 360.0, 3, 0.36, 34.0)
		battle.fx.spark(at, 60.0)
	_bay -= dt
	if _bay <= 0.0:
		_bay = 6.5 / hard
		for k: float in [-1.0, 1.0]:
			battle.spawn({"kind": "gargoyle", "x": position.x + HATCH.x + 30.0 * k, "y": position.y + HATCH.y, "vx": 75.0 * k, "speed": 150.0})
	if enraged:
		_nova -= dt
		if _nova <= 0.0:
			_nova = 3.0 / hard
			battle.bullets.ring(position + HATCH, 16, 200.0, battle.rng.randf() * TAU)
		_smoke -= dt
		if _smoke <= 0.0:
			_smoke = 0.35
			battle.fx.explode(position + Vector2(battle.rng.randf_range(-70, 70), battle.rng.randf_range(-130, 170)), 70.0)


func receive(at: Vector2, r: float, damage: float) -> bool:
	# 돛과 선체를 세로로 긴 알약 모양으로 본다
	var d := at - position
	d.y -= clampf(d.y, -80.0, 105.0)
	if d.length() > 96.0 + r:
		return false
	hurt(damage)
	return true


func receive_beam(beam: BeamUltimate, damage: float) -> void:
	if beam.in_beam(position + Vector2(0, 120), 78.0):
		hurt(damage)


func touches(core: Vector2, r: float) -> bool:
	var d := core - position
	d.y -= clampf(d.y, -80.0, 105.0)
	return d.length() < 82.0 + r


func aim_point() -> Vector2:
	return position + Vector2(0, 110)


func bar_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)
