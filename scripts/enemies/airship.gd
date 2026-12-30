class_name Airship
extends Boss
## 중간보스 전쟁 비행선: 양쪽 발리스타 + 가고일 사출. 체력이 절반 아래면 방사탄을 섞는다.

const BALLISTA := Vector2(150, 118)
const HATCH := Vector2(0, 150)

var _side := 1.0
var _shot := 1.6
var _bay := 3.5
var _nova := 2.0
var _smoke := 0.0


func _spawn(_cfg: Dictionary) -> void:
	title = "전쟁 비행선"
	hp = 6200.0
	points = 5000
	boom_size = 420.0
	gifts = ["h", "p"]
	position = Vector2(360, -330)
	make_body(preload("res://assets/sprites/airship.png"), Vector2(36, 70))


func _attack(dt: float) -> void:
	_shot -= dt
	if _shot <= 0.0:
		_shot = (0.95 if enraged() else 1.2) / hard
		_side = -_side
		var at := position + BALLISTA * Vector2(_side, 1.0)
		battle.bullets.aimed(at, battle.player.position, 360.0, 3, 0.36, 34.0)
		battle.fx.spark(at, 60.0)
	_bay -= dt
	if _bay <= 0.0:
		_bay = 6.5 / hard
		for k: float in [-1.0, 1.0]:
			battle.spawn({"kind": "gargoyle", "x": position.x + HATCH.x + 30.0 * k, "y": position.y + HATCH.y, "vx": 75.0 * k, "speed": 150.0})
	if enraged():
		_nova -= dt
		if _nova <= 0.0:
			_nova = 3.0 / hard
			battle.bullets.ring(position + HATCH, 16, 200.0, battle.rng.randf() * TAU)
		_smoke -= dt
		if _smoke <= 0.0:
			_smoke = 0.35
			battle.fx.explode(position + Vector2(battle.rng.randf_range(-70, 70), battle.rng.randf_range(-130, 170)), 70.0)
