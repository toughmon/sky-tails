class_name DruidHero
extends Hero
## 드루이드 + 거대 부엉이: 잎날 고리가 돌면서 나아가 넓은 길을 쓸어 낸다. 파워 최대면 잎날이 관통한다.

const GAP := 0.40
const LEAVES := [3, 4, 6, 6]
const DAMAGE := [18.0, 23.0, 23.0, 27.0]
const SPIN := 9.0

var _cd := 0.0
var _turn := 1.0
var _phase := 0.0


func _init() -> void:
	muzzle = Vector2(0, -70)
	companion = preload("res://assets/sprites/sprout.png")
	companion_shots = [PlayerShots.Kind.PETAL, PlayerShots.Kind.PETAL, PlayerShots.Kind.WISP]
	shot_sound = "shot_leaf"
	ult_sound = "spirit"
	fires_in_ult = true


func fire(p: Player, dt: float) -> void:
	_cd -= dt
	if _cd > 0.0:
		return
	_cd += GAP
	_turn = -_turn          # 고리마다 도는 방향을 바꿔 좌우가 고르게 맞는다
	_phase += 0.5
	Sfx.play(shot_sound, 0.08, 0.6)
	var n: int = LEAVES[p.power - 1]
	var kind := PlayerShots.Kind.GOLD_LEAF if p.power >= Player.MAX_POWER else PlayerShots.Kind.LEAF
	for i in n:
		p.battle.shots.fire_orbit(kind, p.position + muzzle, Vector2(0, -760), _phase + TAU * i / n, SPIN * _turn, DAMAGE[p.power - 1])


func make_ultimate() -> Ultimate:
	return SpiritUltimate.new()
