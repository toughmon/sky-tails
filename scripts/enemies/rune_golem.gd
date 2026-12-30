class_name RuneGolem
extends Boss
## 중간보스 룬 골렘: 두 주먹이 번갈아 탄 묶음을 던지고, 가슴의 룬이 얼음탄을 두른다. 분노하면 주먹 아래를 내리친다.

const FIST := Vector2(132, 118)

var _side := 1.0
var _punch := 0.8
var _rune := 2.6
var _slam := 1.6


func _spawn(_cfg: Dictionary) -> void:
	title = "룬 골렘"
	hp = 6600.0
	points = 6000
	boom_size = 440.0
	gifts = ["h", "p"]
	home = Vector2(360, 334)
	sway = Vector2(105, 12)
	hull_top = -80.0
	hull_bottom = 70.0
	hull_width = 104.0
	weak = Vector2(0, 10)
	position = Vector2(360, -260)
	make_body(preload("res://assets/sprites/rune_golem.png"), Vector2(38, 74))


func _attack(dt: float) -> void:
	flap(2.4, 3.0)
	_punch -= dt
	if _punch <= 0.0:
		_punch = 1.35 / hard
		_side = -_side
		var at := position + FIST * Vector2(_side, 1.0)
		for i in 4:      # 같은 방향에 빠르기만 다른 탄 = 길게 늘어지는 줄
			battle.bullets.aimed(at, battle.player.position, 220.0 + 46.0 * i, 3, 0.62, 32.0)
		battle.fx.spark(at, 80.0)
	_rune -= dt
	if _rune <= 0.0:
		_rune = 4.8 / hard
		battle.bullets.ice_ring(position, 14, 330.0, 0.6, 0.7, 320.0, battle.rng.randf() * TAU)
		Sfx.play("freeze", 0.05, 0.6)
	if enraged():
		_slam -= dt
		if _slam <= 0.0:
			_slam = 3.4 / hard
			for k: float in [-1.0, 1.0]:
				var x := position.x + FIST.x * k
				battle.hazards.strike(Vector2(x, position.y + FIST.y), Vector2(x, battle.bounds.end.y), 92.0, 1.0, 0.4, Hazards.Look.HAND, "slam")
