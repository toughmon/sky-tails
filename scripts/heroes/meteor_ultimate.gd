class_name MeteorUltimate
extends Ultimate
## 메테오 스톰: 운석 12발이 적을 겨눠 떨어지며 넓게 폭발한다.

const TEX := preload("res://assets/fx/meteor.png")
const COUNT := 12
const FLIGHT := 0.50
const DAMAGE := 265.0
const RADIUS := 105.0

class Meteor:
	var foe: Enemy
	var land: Vector2
	var from: Vector2
	var age := 0.0

var _live: Array[Meteor] = []
var _left := 0
var _cd := 0.0
var _slant := 1.0


func begin() -> void:
	_left = COUNT
	_cd = 0.05


func tick(dt: float) -> void:
	if _left > 0 and active():
		_cd -= dt
		if _cd <= 0.0:
			_cd += (Player.BREATH_TIME - FLIGHT - 0.1) / COUNT
			_left -= 1
			_drop()
	var keep: Array[Meteor] = []
	for m in _live:
		m.age += dt
		if is_instance_valid(m.foe) and not m.foe.dead:
			m.land = m.foe.aim_point()
		if m.age < FLIGHT:
			keep.append(m)
		else:
			_hit(m)
	_live = keep
	queue_redraw()


func _drop() -> void:
	var m := Meteor.new()
	var rng := battle.rng
	# 셋 중 하나는 빈 곳에 떨어져 화면을 넓게 쓴다
	if _left % 3 != 0:
		m.foe = pick_foe()
	m.land = m.foe.aim_point() if m.foe else Vector2(rng.randf_range(90, 630), rng.randf_range(140, battle.bounds.size.y * 0.62))
	_slant = -_slant
	m.from = Vector2(rng.randf_range(180, 330) * _slant, -900.0)
	_live.append(m)


func _hit(m: Meteor) -> void:
	strike_area(m.land, RADIUS, DAMAGE)
	clear_bullets(m.land, RADIUS + 50.0)
	battle.fx.explode(m.land, 230.0, 0.0, true)
	battle.fx.shock(m.land, RADIUS + 50.0, Color(0.62, 0.50, 1.0), 0.4)
	battle.shake(8.0)
	Sfx.play("meteor", 0.12, 0.8)


func _draw() -> void:
	for m in _live:
		var k := m.age / FLIGHT
		var at := m.land + m.from * (1.0 - k)
		var size := TEX.get_size() * Pixel.SIZE
		# 떨어질 자리: 청보라 고리가 조여든다
		draw_arc(m.land, lerpf(RADIUS, 34.0, k), 0.0, TAU, 32, Color(0.60, 0.50, 1.0, 0.65 * k), 6.0)
		draw_set_transform(at, (-m.from).angle() + PI / 2.0)
		draw_texture_rect(TEX, Rect2(Vector2(-size.x * 0.5, -size.y * 0.16), size), false, Color(0.80, 0.88, 1.0))
		draw_set_transform(Vector2.ZERO)
