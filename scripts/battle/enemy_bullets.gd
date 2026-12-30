class_name EnemyBullets
extends Node2D
## 적 마법탄 전부를 한 노드에서 움직이고 그린다. 물리 엔진 없이 원 거리로만 판정한다.

const TEX := preload("res://assets/fx/enemy_orb.png")
const HIT_RATIO := 0.30      # 그림 지름 대비 실제 피격 반지름
const MAX_LIVE := 600

class Bullet:
	var pos: Vector2
	var vel: Vector2
	var accel := 0.0
	var size := 30.0
	var age := 0.0
	var grazed := false
	# 얼음탄: stop_in 초 뒤 멈췄다가 hold 초 후 플레이어를 향해 dart 속도로 날아간다
	var stop_in := 0.0
	var hold := 0.0
	var dart := 0.0
	# 폭발탄: fuse 초 뒤 shards 갈래로 터진다
	var fuse := 0.0
	var shards := 0

var live: Array[Bullet] = []
var speed_scale := 1.0
var aim := Vector2.ZERO          # 멈췄던 탄이 다시 겨눌 곳(플레이어)
var time_stop := 0.0             # 남은 시간 정지. 멈춘 탄도 닿으면 다친다


func fire(pos: Vector2, vel: Vector2, size := 32.0, accel := 0.0) -> Bullet:
	if live.size() >= MAX_LIVE:
		return null
	var b := Bullet.new()
	b.pos = pos
	b.vel = vel * speed_scale
	b.size = size
	b.accel = accel
	live.append(b)
	return b


## target 을 향해 count 발을 spread(라디안) 폭으로 펼쳐 쏜다.
func aimed(pos: Vector2, target: Vector2, speed: float, count := 1, spread := 0.0, size := 32.0) -> void:
	var base := (target - pos).angle()
	for i in count:
		var k := 0.0 if count == 1 else float(i) / (count - 1) - 0.5
		fire(pos, Vector2.from_angle(base + k * spread) * speed, size)


func ring(pos: Vector2, count: int, speed: float, offset := 0.0, size := 32.0) -> void:
	for i in count:
		fire(pos, Vector2.from_angle(offset + TAU * i / count) * speed, size)


## 퍼져 나가다 얼어붙은 뒤 차례로 플레이어를 노리는 고리.
func ice_ring(pos: Vector2, count: int, speed: float, stop_in: float, hold: float, dart: float, offset := 0.0) -> void:
	for i in count:
		var b := fire(pos, Vector2.from_angle(offset + TAU * i / count) * speed, 30.0)
		if b:
			b.stop_in = stop_in
			b.hold = hold + i * 0.07
			b.dart = dart * speed_scale


func bomb(pos: Vector2, vel: Vector2, fuse: float, shards: int) -> void:
	var b := fire(pos, vel, 60.0)
	if b:
		b.fuse = fuse
		b.shards = shards


func tick(dt: float, bounds: Rect2) -> void:
	if time_stop > 0.0:
		time_stop -= dt
		for b in live:
			b.age += dt
		queue_redraw()
		return
	var area := bounds.grow(60.0)
	var keep: Array[Bullet] = []
	var burst: Array[Bullet] = []
	for b in live:
		b.age += dt
		if b.fuse > 0.0:
			b.fuse -= dt
			if b.fuse <= 0.0:
				burst.append(b)
				continue
		if b.stop_in > 0.0:
			b.stop_in -= dt
			if b.stop_in <= 0.0:
				b.vel = Vector2.ZERO
		elif b.hold > 0.0:
			b.hold -= dt
			if b.hold <= 0.0:
				b.vel = b.pos.direction_to(aim) * b.dart
		if b.accel != 0.0:
			b.vel += b.vel.normalized() * b.accel * dt
		b.pos += b.vel * dt
		if area.has_point(b.pos):
			keep.append(b)
	live = keep
	for b in burst:
		ring(b.pos, b.shards, 185.0, b.age * 7.0)
	queue_redraw()


## core 와 부딪힌 탄이 있으면 지우고 true. graze_radius 안을 처음 스친 탄은 grazed_out 에 담는다.
func test_player(core: Vector2, core_radius: float, graze_radius: float, can_hit: bool, grazed_out: Array[Vector2]) -> bool:
	for i in live.size():
		var b := live[i]
		var d := b.pos.distance_to(core)
		var r := b.size * HIT_RATIO
		if can_hit and d < r + core_radius:
			live.remove_at(i)
			return true
		if not b.grazed and d < r + graze_radius:
			b.grazed = true
			grazed_out.append(b.pos)
	return false


func take_all() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for b in live:
		out.append(b.pos)
	live.clear()
	time_stop = 0.0
	queue_redraw()
	return out


## 조건에 맞는 탄만 없애고 위치를 돌려준다.
func take_if(test: Callable) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var keep: Array[Bullet] = []
	for b in live:
		if test.call(b.pos):
			out.append(b.pos)
		else:
			keep.append(b)
	live = keep
	return out


func _draw() -> void:
	for b in live:
		var grow := minf(1.0, 0.35 + b.age * 6.0)
		var s := snappedf(b.size * 1.2 * grow, Pixel.SIZE)
		draw_texture_rect(TEX, Rect2(b.pos - Vector2(s, s) * 0.5, Vector2(s, s)), false)
		if time_stop > 0.0 or (b.hold > 0.0 and b.stop_in <= 0.0):      # 멈춘 탄은 얼음 테를 두른다
			draw_arc(b.pos, s * 0.5, 0.0, TAU, 12, Color(0.80, 0.94, 1.0), 4.0)
