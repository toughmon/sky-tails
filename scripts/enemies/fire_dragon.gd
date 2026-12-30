class_name FireDragon
extends Boss
## 스테이지 보스 붉은 화룡. 1: 날개 부채탄 → 2: 화염 브레스와 불새 → 3: 세 갈래 브레스와 나선

const MOUTH := Vector2(0, 96)
const WING := Vector2(205, 10)

var _side := 1.0
var _fan := 0.6
var _ring := 2.4
var _breath := 1.2
var _hold := 0.0            # 브레스를 뿜는 동안 자리에 멈춘다
var _birds := 4.0
var _spin := 0.0
var _spin_cd := 0.0


func _spawn(_cfg: Dictionary) -> void:
	title = "붉은 화룡"
	grand = true
	phase_hp = [7600.0, 8600.0, 9000.0]
	hp = phase_hp[0]
	notes = [["화염 브레스!", "예고선에서 벗어나라"], ["화룡의 분노!", "마지막 발악이다"]]
	points = 24000
	boom_size = 520.0
	home = Vector2(360, 330)
	sway = Vector2(125, 18)
	sway_rate = Vector2(0.62, 1.1)
	entry = 3.2
	hull_top = -10.0
	hull_bottom = 110.0
	hull_width = 92.0
	weak = Vector2(0, 60)
	position = Vector2(360, -300)
	var tex := preload("res://assets/sprites/fire_dragon.png")
	make_body(tex, Vector2(42, 82))
	make_aura(tex)


func _drift(dt: float) -> void:
	flap(4.6, 10.0)
	_hold = maxf(0.0, _hold - dt)
	if _hold <= 0.0:
		super._drift(dt)


func _morph(k: float) -> void:
	_hold = 0.0
	if k >= 1.0:
		Sfx.play("roar", 0.0)
		battle.shake(12.0)


func _attack(dt: float) -> void:
	match phase:
		1: _phase_wings(dt)
		2: _phase_breath(dt)
		3: _phase_fury(dt)


func _wing_fan(count: int, spread: float, speed: float) -> void:
	_side = -_side
	battle.bullets.aimed(position + WING * Vector2(_side, 1.0), battle.player.position, speed, count, spread, 34.0)


func _phase_wings(dt: float) -> void:
	_fan -= dt
	if _fan <= 0.0:
		_fan = 0.95 / hard
		_wing_fan(6, 1.0, 275.0)
	_ring -= dt
	if _ring <= 0.0:
		_ring = 3.4 / hard
		battle.bullets.ring(position + MOUTH, 18, 180.0, battle.rng.randf() * TAU)


func _phase_breath(dt: float) -> void:
	_breath -= dt
	if _breath <= 0.0:
		_breath = 4.4 / hard
		_breathe([0.0], 128.0, 1.05, 1.1)
	_fan -= dt
	if _fan <= 0.0:
		_fan = 1.25 / hard
		_wing_fan(3, 0.5, 300.0)
	_birds -= dt
	if _birds <= 0.0:
		_birds = 8.0 / hard
		for x: float in [110.0, 610.0]:
			battle.spawn({"kind": "phoenix", "x": x, "hover": 210.0})


func _phase_fury(dt: float) -> void:
	_breath -= dt
	if _breath <= 0.0:
		_breath = 5.0 / hard
		_breathe([-0.52, 0.0, 0.52], 84.0, 1.1, 0.9)
	_spin_cd -= dt
	if _spin_cd <= 0.0 and _hold <= 0.0:
		_spin_cd = 0.15 / hard
		_spin += 0.25
		for k in 2:
			battle.bullets.fire(position + MOUTH, Vector2.from_angle(_spin + PI * k) * 215.0)
	_fan -= dt
	if _fan <= 0.0:
		_fan = 2.1 / hard
		_wing_fan(3, 0.3, 370.0)


## 플레이어 쪽을 겨눈 각도에서 offsets 만큼 벌려 뿜는다.
func _breathe(offsets: Array, width: float, warn: float, live: float) -> void:
	var from := position + MOUTH
	var to := from.direction_to(battle.player.position).angle()
	for i in offsets.size():
		battle.hazards.strike(from, from + Vector2.from_angle(to + float(offsets[i])) * 1500.0, width, warn, live, Hazards.Look.FLAME, "breath" if i == 0 else "")
	_hold = warn + live
	Sfx.play("roar", 0.05, 0.7)
