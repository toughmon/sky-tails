class_name KnightHero
extends Hero
## 하늘 기사 + 어린 백룡: 정면에 화력을 모은다. 파워 1줄 → 3줄 → 5줄 → 관통.

const GAP := 0.12
const PIERCE_GAP := 0.36

var _cd := 0.0
var _pierce_cd := 0.0


func _init() -> void:
	companion = preload("res://assets/sprites/baby.png")
	formation_pos = [Vector2(56, -98), Vector2(146, 6), Vector2(66, 112)]
	companion_shots = [PlayerShots.Kind.BOLT, PlayerShots.Kind.FAN, PlayerShots.Kind.HOMING]


func fire(p: Player, dt: float) -> void:
	_cd -= dt
	_pierce_cd -= dt
	var at := p.position + muzzle
	if _cd <= 0.0:
		_cd += GAP
		Sfx.play(shot_sound, 0.08, 0.5)
		var up := Vector2(0, -1500)
		p.shoot(PlayerShots.Kind.BOLT, at, up, 14.0 if p.power == 1 else 11.0)
		if p.power >= 2:
			for side: float in [-1.0, 1.0]:
				p.shoot(PlayerShots.Kind.BOLT, at + Vector2(20 * side, 14), up, 7.0)
		if p.power >= 3:
			for side: float in [-1.0, 1.0]:
				p.shoot(PlayerShots.Kind.BOLT, at + Vector2(40 * side, 32), up.rotated(0.035 * side), 6.0)
	if p.power >= Player.MAX_POWER and _pierce_cd <= 0.0:
		_pierce_cd = PIERCE_GAP
		p.shoot(PlayerShots.Kind.PIERCE, at, Vector2(0, -1900), 28.0)


func make_ultimate() -> Ultimate:
	return BeamUltimate.new()
