class_name ArcherHero
extends Hero
## 엘프 궁수 + 그리핀: 화살이 적을 쫓아가므로 조준 없이 피하기에 집중할 수 있다. 대신 한 줄당 화력은 낮다.

const GAP := 0.17
const GALE_GAP := 0.55
const ARROWS := [2, 3, 5, 5]
const DAMAGE := [8.5, 10.0, 8.6, 9.0]

var _cd := 0.0
var _gale_cd := 0.0


func _init() -> void:
	muzzle = Vector2(0, -72)
	companion = preload("res://assets/sprites/bird.png")
	companion_shots = [PlayerShots.Kind.DART, PlayerShots.Kind.DART, PlayerShots.Kind.ARROW]
	shot_sound = "shot_wind"
	ult_sound = "rain"


func fire(p: Player, dt: float) -> void:
	_cd -= dt
	_gale_cd -= dt
	var at := p.position + muzzle
	if _cd <= 0.0:
		_cd += GAP
		Sfx.play(shot_sound, 0.10, 0.6)
		var n: int = ARROWS[p.power - 1]
		for i in n:
			var k := float(i) - (n - 1) * 0.5
			p.shoot(PlayerShots.Kind.ARROW, at + Vector2(k * 15.0, absf(k) * 9.0), Vector2(0, -1050).rotated(k * 0.20), DAMAGE[p.power - 1])
	if p.power >= Player.MAX_POWER and _gale_cd <= 0.0:
		_gale_cd = GALE_GAP
		p.shoot(PlayerShots.Kind.GALE, at, Vector2(0, -1700), 30.0)


func make_ultimate() -> Ultimate:
	return ArrowRainUltimate.new()
