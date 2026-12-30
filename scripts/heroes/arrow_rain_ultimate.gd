class_name ArrowRainUltimate
extends Ultimate
## 화살비: 3초 동안 전 화면에 화살이 쏟아진다. 셋 중 둘은 적을 겨누고 나머지는 빈 곳에 떨어져 탄을 지운다.

const TEX := preload("res://assets/fx/arrow.png")
const GAP := 0.020
const FLIGHT := 0.42
const DAMAGE := 29.0
const SCATTER := 42.0        # 겨눈 화살도 조금씩 흩어져 떨어진다
const SPLASH := 30.0

class Arrow:
	var foe: Enemy
	var land: Vector2
	var from: Vector2      # 착지점 기준 출발 위치
	var off := Vector2.ZERO
	var age := 0.0
	var size := 1.0

var _live: Array[Arrow] = []
var _cd := 0.0


func begin() -> void:
	_cd = 0.0


func tick(dt: float) -> void:
	if active() and battle.player.breath_left > 0.2:
		_cd -= dt
		while _cd <= 0.0:
			_cd += GAP
			_drop()
	var keep: Array[Arrow] = []
	for a in _live:
		a.age += dt
		if is_instance_valid(a.foe) and not a.foe.dead:
			a.land = a.foe.aim_point() + a.off
		if a.age < FLIGHT:
			keep.append(a)
		else:
			_hit(a)
	_live = keep
	queue_redraw()


func _drop() -> void:
	var a := Arrow.new()
	var rng := battle.rng
	if rng.randf() < 0.67:
		a.foe = pick_foe()
	a.off = Vector2.from_angle(rng.randf() * TAU) * rng.randf() * SCATTER
	a.land = a.foe.aim_point() + a.off if a.foe else Vector2(rng.randf_range(30, 690), rng.randf_range(60, battle.bounds.size.y - 160.0))
	a.from = Vector2(rng.randf_range(-190, 190), -760.0)
	a.size = rng.randf_range(0.8, 1.2)
	_live.append(a)


func _hit(a: Arrow) -> void:
	var hit := strike_area(a.land, SPLASH, DAMAGE)
	clear_bullets(a.land, 80.0)
	var p := battle.fx.puff(Fx.SPARK, a.land, 20.0, 84.0 if hit else 48.0, 0.22)
	p.tint = Color(0.45, 1.0, 0.85)
	p.rot = randf() * TAU


func _draw() -> void:
	for a in _live:
		var k := a.age / FLIGHT
		var at := a.land + a.from * (1.0 - k)
		var dir := -a.from
		var size := TEX.get_size() * Pixel.SIZE * a.size
		var h := size.y
		draw_set_transform(at, dir.angle() + PI / 2.0)
		# 지나온 자리의 바람 꼬리
		draw_primitive(PackedVector2Array([Vector2(-5, h * 0.3), Vector2(5, h * 0.3), Vector2(0, h * 2.3)]),
			PackedColorArray([Color(0.3, 0.95, 0.75, 0.55), Color(0.3, 0.95, 0.75, 0.55), Color(0.3, 0.95, 0.75, 0.0)]), PackedVector2Array())
		draw_texture_rect(TEX, Rect2(-size * 0.5, size), false)
	draw_set_transform(Vector2.ZERO)
