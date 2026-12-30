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

var live: Array[Bullet] = []
var speed_scale := 1.0


func fire(pos: Vector2, vel: Vector2, size := 32.0, accel := 0.0) -> void:
	if live.size() >= MAX_LIVE:
		return
	var b := Bullet.new()
	b.pos = pos
	b.vel = vel * speed_scale
	b.size = size
	b.accel = accel
	live.append(b)


## target 을 향해 count 발을 spread(라디안) 폭으로 펼쳐 쏜다.
func aimed(pos: Vector2, target: Vector2, speed: float, count := 1, spread := 0.0, size := 32.0) -> void:
	var base := (target - pos).angle()
	for i in count:
		var k := 0.0 if count == 1 else float(i) / (count - 1) - 0.5
		fire(pos, Vector2.from_angle(base + k * spread) * speed, size)


func ring(pos: Vector2, count: int, speed: float, offset := 0.0, size := 32.0) -> void:
	for i in count:
		fire(pos, Vector2.from_angle(offset + TAU * i / count) * speed, size)


func tick(dt: float, bounds: Rect2) -> void:
	var area := bounds.grow(60.0)
	var keep: Array[Bullet] = []
	for b in live:
		b.age += dt
		if b.accel != 0.0:
			b.vel += b.vel.normalized() * b.accel * dt
		b.pos += b.vel * dt
		if area.has_point(b.pos):
			keep.append(b)
	live = keep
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
