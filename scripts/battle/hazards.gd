class_name Hazards
extends Node2D
## 예고선을 먼저 보여 준 뒤 내리치는 직선 공격(번개·화염·시곗바늘). 색은 적 마법탄과 같은 마젠타로 통일한다.

enum Look { BOLT, FLAME, HAND }

const DARK := Color(0.42, 0.02, 0.30)
const MAIN := Color(0.95, 0.16, 0.62)
const PALE := Color(1.0, 0.72, 0.92)

class Strike:
	var a: Vector2
	var b: Vector2
	var width := 40.0
	var warn := 0.9          # 예고 시간
	var live := 0.35         # 맞는 시간
	var age := 0.0
	var look := Look.BOLT
	var sound := ""

	func striking() -> bool:
		return age >= warn

	func gap(at: Vector2) -> float:
		return at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)) - width * 0.5

var strikes: Array[Strike] = []


## 예고는 난이도가 올라가도 0.7초 아래로 줄지 않는다.
func strike(a: Vector2, b: Vector2, width: float, warn: float, live: float, look := Look.BOLT, sound := "zap") -> Strike:
	var s := Strike.new()
	s.a = a
	s.b = b
	s.width = width
	s.warn = maxf(warn, 0.7)
	s.live = live
	s.look = look
	s.sound = sound
	strikes.append(s)
	return s


func clear() -> void:
	strikes.clear()
	queue_redraw()


func tick(dt: float) -> void:
	for s in strikes:
		var waiting := not s.striking()
		s.age += dt
		if waiting and s.striking() and s.sound != "":
			Sfx.play(s.sound, 0.08, 0.8)
	strikes = strikes.filter(func(s: Strike) -> bool: return s.age < s.warn + s.live)
	queue_redraw()


func hits(core: Vector2, r: float) -> bool:
	for s in strikes:
		# 그림보다 조금 좁게 맞는다
		if s.striking() and s.gap(core) < r - s.width * 0.12:
			return true
	return false


func _draw() -> void:
	for s in strikes:
		var length := s.a.distance_to(s.b)
		draw_set_transform(s.a, (s.b - s.a).angle())      # 아래에서는 x 축이 공격 방향
		if not s.striking():
			_draw_warning(s, length)
		else:
			var k := (s.age - s.warn) / s.live
			var w := s.width * clampf(minf(k * 6.0 + 0.4, (1.0 - k) * 5.0), 0.0, 1.0)
			match s.look:
				Look.BOLT: _draw_bolt(s, length, w)
				Look.FLAME: _draw_flame(s, length, w)
				Look.HAND: _draw_hand(length, w)
	draw_set_transform(Vector2.ZERO)


## 폭을 옅게 채우고 양 끝선이 안쪽으로 조여들어 언제 떨어질지 알려 준다.
func _draw_warning(s: Strike, length: float) -> void:
	var k := s.age / s.warn
	var on := fmod(s.age, 0.16) < 0.10 or k < 0.6
	draw_rect(Rect2(0, -s.width * 0.5, length, s.width), Color(MAIN, 0.10 + 0.14 * k))
	if on:
		var y := lerpf(s.width * 0.5, 4.0, k)
		for side: float in [-1.0, 1.0]:
			draw_rect(Rect2(0, side * y - 2.0, length, 4), Color(PALE, 0.35 + 0.5 * k))


func _draw_bolt(s: Strike, length: float, w: float) -> void:
	var points := PackedVector2Array()
	var n := maxi(3, int(length / 56.0))
	var frame := int(s.age * 24.0)
	for i in n + 1:
		var wild := sin(i * 12.9898 + frame * 78.233) * 43758.5453
		points.append(Vector2(length * i / n, (wild - floorf(wild) - 0.5) * w * 1.1 if i > 0 else 0.0))
	draw_rect(Rect2(0, -w * 0.5, length, w), Color(MAIN, 0.22))
	draw_polyline(points, DARK, w * 0.44)
	draw_polyline(points, MAIN, w * 0.30)
	draw_polyline(points, Color.WHITE, maxf(w * 0.12, 4.0))


func _draw_flame(s: Strike, length: float, w: float) -> void:
	var step := 14.0
	var layers := [[1.0, DARK], [0.78, MAIN], [0.48, PALE], [0.22, Color.WHITE]]
	for layer: Array in layers:
		var x := 0.0
		while x < length:
			var lick := 0.84 + 0.10 * sin(x * 0.045 - s.age * 34.0) + 0.06 * sin(x * 0.11 - s.age * 51.0)
			var half := snappedf(w * 0.5 * float(layer[0]) * lick * minf(1.0, 0.45 + x / 150.0), 2.0)
			draw_rect(Rect2(x, -half, step + 1.0, half * 2.0), layer[1])
			x += step


func _draw_hand(length: float, w: float) -> void:
	draw_rect(Rect2(0, -w * 0.5, length, w), DARK)
	draw_rect(Rect2(0, -w * 0.34, length, w * 0.68), MAIN)
	draw_rect(Rect2(0, -w * 0.12, length, w * 0.24), Color.WHITE)
