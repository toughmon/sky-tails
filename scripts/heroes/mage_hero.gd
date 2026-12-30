class_name MageHero
extends Hero
## 보라 마법사 + 와이번: 넓은 부채꼴. 가까이 붙을수록 여러 발이 한꺼번에 들어간다.

const GAP := 0.24
const LANCE_GAP := 0.48
const WAYS := [3, 5, 7, 7]
## 가운데 셋은 촘촘해서 멀리 있는 보스의 약점에도 함께 맞고, 바깥쪽일수록 넓게 벌어진다(라디안).
const ANGLES := [0.0, 0.055, 0.19, 0.36]
const DAMAGE := [14.0, 15.5, 18.0, 19.0]

var _cd := 0.0
var _lance_cd := 0.0


func _init() -> void:
	muzzle = Vector2(0, -78)
	companion = preload("res://assets/sprites/imp.png")
	companion_shots = [PlayerShots.Kind.SPLINTER, PlayerShots.Kind.SPLINTER, PlayerShots.Kind.HEX]
	shot_sound = "shot_magic"
	ult_sound = "ready"


func fire(p: Player, dt: float) -> void:
	_cd -= dt
	_lance_cd -= dt
	var at := p.position + muzzle
	if _cd <= 0.0:
		_cd += GAP
		Sfx.play(shot_sound, 0.08, 0.55)
		var n: int = WAYS[p.power - 1]
		for i in n:
			var k := float(i) - (n - 1) * 0.5
			var a: float = ANGLES[int(absf(k))] * signf(k)
			p.shoot(PlayerShots.Kind.SHARD, at + Vector2(k * 9.0, absf(k) * 7.0), Vector2(0, -1200).rotated(a), DAMAGE[p.power - 1])
	if p.power >= Player.MAX_POWER and _lance_cd <= 0.0:
		_lance_cd = LANCE_GAP
		p.shoot(PlayerShots.Kind.LANCE, at, Vector2(0, -1700), 46.0)


func make_ultimate() -> Ultimate:
	return MeteorUltimate.new()
