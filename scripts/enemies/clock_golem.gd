class_name ClockGolem
extends Boss
## 스테이지 보스 시계탑 골렘. 1: 초침 탄막 → 2: 시간 정지 → 3: 자정, 내리치는 시곗바늘

const FACE := Vector2(0, -118)
const STOP_TIME := 1.3

var _t := 0.0
var _tick := 0.5
var _ticks := 0
var _angle := PI / 2.0
var _ring := 0.4
var _stopped := false
var _sweep := 1.4
var _turn := 1.0
var _spin := 0.0
var _spin_cd := 0.0


func _spawn(_cfg: Dictionary) -> void:
	title = "시계탑 골렘"
	grand = true
	phase_hp = [7600.0, 8600.0, 9200.0]
	hp = phase_hp[0]
	notes = [["시간 정지!", "멈춘 탄은 곧 다시 움직인다"], ["자정!", "내리치는 시곗바늘을 피해라"]]
	points = 28000
	boom_size = 520.0
	home = Vector2(360, 392)
	sway = Vector2(80, 12)
	sway_rate = Vector2(0.45, 0.8)
	entry = 3.4
	hull_top = -110.0
	hull_bottom = 100.0
	hull_width = 104.0
	weak = Vector2(0, 0)
	position = Vector2(360, -340)
	var tex := preload("res://assets/sprites/clock_golem.png")
	make_body(tex, Vector2(44, 86))
	make_aura(tex)


func _drift(dt: float) -> void:
	flap(1.8, 3.0)
	super._drift(dt)


func _morph(k: float) -> void:
	if k >= 1.0:
		_t = 0.0
		if phase == 3:
			sway = Vector2(14, 6)      # 바늘이 시계판에서 어긋나지 않게 거의 멈춰 선다


func _attack(dt: float) -> void:
	_t += dt
	match phase:
		1: _phase_tick(dt)
		2: _phase_stop(dt)
		3: _phase_midnight(dt)


# --- 1페이즈: 똑딱거릴 때마다 두 바늘 방향으로 긴 줄을 쏘고, 네 번째마다 열두 시 고리
func _phase_tick(dt: float) -> void:
	_tick -= dt
	if _tick > 0.0:
		return
	_tick = 0.5 / hard
	_ticks += 1
	_angle += TAU / 12.0
	Sfx.play("tick", 0.0, 0.7)
	var c := position + FACE
	for i in 4:
		battle.bullets.fire(c, Vector2.from_angle(_angle) * (190.0 + 42.0 * i))
		battle.bullets.fire(c, Vector2.from_angle(PI - _angle) * (190.0 + 42.0 * i))
	if _ticks % 4 == 0:
		battle.bullets.ring(c, 12, 180.0, _angle * 0.5, 36.0)
	if _ticks % 3 == 0:
		battle.bullets.aimed(c, battle.player.position, 330.0, 3, 0.34, 34.0)


# --- 2페이즈: 고리를 겹쳐 깔다가 시간을 멈추고 플레이어 둘레에 탄을 세워 둔다
func _phase_stop(dt: float) -> void:
	var cycle := fmod(_t, 5.2)
	if cycle < 2.8:
		_stopped = false
		_ring -= dt
		if _ring <= 0.0:
			_ring = 0.62 / hard
			battle.bullets.ring(position + FACE, 15, 215.0, battle.rng.randf() * TAU)
	elif not _stopped:
		_stopped = true
		_ring = 0.5
		var p := battle.player.position
		for i in 9:
			var out := Vector2.from_angle(TAU * i / 9.0 + 0.3)
			battle.bullets.fire(p + out * 250.0, -out * 205.0, 34.0)
		battle.bullets.time_stop = STOP_TIME
		battle.hud.flash(Color(0.62, 0.78, 1.0, 0.35))
		battle.fx.shock(position + FACE, 620.0, Color(0.75, 0.9, 1.0), 0.7)
		Sfx.play("freeze", 0.0)


# --- 3페이즈: 바늘이 한쪽 끝에서 다른 쪽 끝까지 차례로 내리친다
func _phase_midnight(dt: float) -> void:
	_sweep -= dt
	if _sweep <= 0.0:
		_sweep = 4.2 / hard
		_turn = -_turn
		var c := position + FACE
		for i in 6:
			var a := PI / 2.0 + _turn * (-0.85 + 0.34 * i)
			battle.hazards.strike(c, c + Vector2.from_angle(a) * 1500.0, 56.0, 0.9 + 0.26 * i, 0.26, Hazards.Look.HAND, "tick" if i % 2 else "slam")
	_spin_cd -= dt
	if _spin_cd <= 0.0:
		_spin_cd = 0.19 / hard
		_spin += 0.27 * _turn
		for k in 2:
			battle.bullets.fire(position + FACE, Vector2.from_angle(_spin + PI * k) * 200.0)
	_ring -= dt
	if _ring <= 0.0:
		_ring = 3.8 / hard
		battle.bullets.ring(position + FACE, 12, 130.0, battle.rng.randf() * TAU, 36.0)
