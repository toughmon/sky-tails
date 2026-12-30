class_name SpiritUltimate
extends Ultimate
## 정령 소환: 잎 정령 셋이 8초 동안 적을 찾아 들이받는다. 무적 3초가 끝난 뒤에도 남아서 싸운다.

const TEX := preload("res://assets/fx/spirit.png")
const LIFE := 8.0
const DAMAGE := 78.0
const REACH := 26.0
const SPEED := 980.0
const TRAIL := 16

class Spirit:
	var pos: Vector2
	var vel: Vector2
	var foe: Enemy
	var rest := 0.0        # 들이받고 지나친 뒤 다시 돌아서기까지
	var trail: PackedVector2Array

var left := 0.0
var _live: Array[Spirit] = []


func begin() -> void:
	left = LIFE
	_live.clear()
	for i in 3:
		var s := Spirit.new()
		s.pos = battle.player.position + Vector2(0, -60)
		s.vel = Vector2.from_angle(-PI / 2.0 + (i - 1) * 0.9) * SPEED
		s.rest = 0.12 * i
		_live.append(s)


func tick(dt: float) -> void:
	if left <= 0.0:
		return
	left -= dt
	if left <= 0.0:
		_live.clear()
	for i in _live.size():
		_move(_live[i], i, dt)
	queue_redraw()


func _move(s: Spirit, i: int, dt: float) -> void:
	s.rest = maxf(0.0, s.rest - dt)
	if not is_instance_valid(s.foe) or s.foe.dead or not s.foe.vulnerable:
		s.foe = pick_foe()
	var goal: Vector2
	if s.foe:
		goal = s.foe.aim_point()
	else:      # 적이 없으면 기수 둘레를 돈다
		goal = battle.player.position + Vector2.from_angle(left * 3.2 + TAU * i / 3.0) * 150.0
	if s.rest <= 0.0:
		s.vel = Vector2.from_angle(rotate_toward(s.vel.angle(), (goal - s.pos).angle(), 9.5 * dt)) * SPEED
		if s.foe and s.pos.distance_to(goal) < REACH + SPEED * dt:
			_ram(s)
	s.pos += s.vel * dt
	# 화면 밖으로 너무 나가면 곧장 돌아선다
	if not battle.bounds.grow(90.0).has_point(s.pos):
		s.rest = 0.0
		s.vel = (goal - s.pos).normalized() * SPEED
	s.trail.insert(0, s.pos)
	if s.trail.size() > TRAIL:
		s.trail.resize(TRAIL)


func _ram(s: Spirit) -> void:
	strike_area(s.foe.aim_point(), REACH, DAMAGE)
	battle.fx.spark(s.pos, 96.0, Color(0.8, 1.0, 0.6))
	Sfx.play("hit", 0.15, 0.9)
	s.rest = 0.20
	s.vel = s.vel.rotated(battle.rng.randf_range(-0.5, 0.5))
	s.foe = null


func _draw() -> void:
	if left <= 0.0:
		return
	var a := clampf(left / 0.6, 0.0, 1.0)
	for s in _live:
		_draw_trail(s.trail, a)
		draw_set_transform(s.pos, s.vel.angle() + PI / 2.0)
		Pixel.draw(self, TEX, Vector2.ZERO, 1.0, Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO)


## 이웃한 조각이 모서리를 공유하도록 점마다 옆 방향을 한 번만 구해 매끈한 띠로 그린다.
func _draw_trail(pts: PackedVector2Array, alpha: float) -> void:
	var n := pts.size()
	if n < 3:
		return
	var left_side := PackedVector2Array()
	var right_side := PackedVector2Array()
	var tint := PackedColorArray()
	for k in n:
		var along := pts[maxi(k - 1, 0)] - pts[mini(k + 1, n - 1)]
		var side := along.normalized().orthogonal()
		var fade := 1.0 - float(k) / (n - 1)
		var w := 15.0 * fade * minf(1.0, 0.3 + k * 0.25)
		left_side.append(pts[k] + side * w)
		right_side.append(pts[k] - side * w)
		tint.append(Color(0.62, 1.0, 0.40, 0.80 * alpha * fade))
	for k in n - 1:
		for side: PackedVector2Array in [left_side, right_side]:
			draw_primitive(PackedVector2Array([side[k], pts[k], pts[k + 1]]), PackedColorArray([Color(tint[k], 0.0), tint[k], tint[k + 1]]), PackedVector2Array())
			draw_primitive(PackedVector2Array([side[k], pts[k + 1], side[k + 1]]), PackedColorArray([Color(tint[k], 0.0), tint[k + 1], Color(tint[k + 1], 0.0)]), PackedVector2Array())
