class_name Fx
extends Node2D
## 짧게 살다 사라지는 연출(폭발, 그레이즈 소용돌이, 숫자 팝업)을 모아서 그린다.

const BOOM: Array[Texture2D] = [
	preload("res://assets/fx/boom0.png"), preload("res://assets/fx/boom1.png"),
	preload("res://assets/fx/boom2.png"), preload("res://assets/fx/boom3.png"),
]
## 보라 마법사의 폭발. 적 마법탄(마젠타)과 헷갈리지 않는 청보라.
const BOOM_VIOLET: Array[Texture2D] = [
	preload("res://assets/fx/boom0_violet.png"), preload("res://assets/fx/boom1_violet.png"),
	preload("res://assets/fx/boom2_violet.png"), preload("res://assets/fx/boom3_violet.png"),
]
const SWIRL := preload("res://assets/fx/swirl.png")
const SPARK := preload("res://assets/fx/spark.png")
const HEAL := preload("res://assets/fx/heal.png")
const CRYSTAL := preload("res://assets/fx/crystal.png")

class Puff:
	var tex: Texture2D
	var pos: Vector2
	var vel := Vector2.ZERO
	var from := 40.0         # 그림 높이(px)
	var to := 40.0
	var rot := 0.0
	var spin := 0.0
	var age := 0.0
	var life := 0.3
	var alpha := 1.0
	var fade_in := 0.0
	var tint := Color.WHITE
	var follow: Node2D

class Pop:
	var text: String
	var pos: Vector2
	var age := 0.0
	var life := 0.7
	var size := 24
	var color := Color.WHITE

class Shock:
	var pos: Vector2
	var age := 0.0
	var life := 0.45
	var radius := 200.0
	var color := Color.WHITE

var puffs: Array[Puff] = []
var pops: Array[Pop] = []
var shocks: Array[Shock] = []


func puff(tex: Texture2D, pos: Vector2, from: float, to: float, life: float, delay := 0.0) -> Puff:
	var p := Puff.new()
	p.tex = tex
	p.pos = pos
	p.from = from
	p.to = to
	p.life = life
	p.age = -delay
	puffs.append(p)
	return p


func explode(pos: Vector2, size: float, delay := 0.0, violet := false) -> void:
	var r := randi() % 4 * PI / 2.0      # 직각으로만 돌려 점이 뭉개지지 않게 한다
	var tex := BOOM_VIOLET if violet else BOOM
	puff(tex[0], pos, size * 0.5, size * 0.95, 0.12, delay).rot = r
	var a := puff(tex[1], pos, size * 0.65, size * 1.15, 0.30, delay + 0.05)
	a.rot = r
	var b := puff(tex[2], pos, size * 0.95, size * 1.35, 0.42, delay + 0.20)
	b.rot = r
	b.fade_in = 0.25
	var c := puff(tex[3], pos, size * 1.2, size * 1.5, 0.50, delay + 0.40)
	c.rot = r
	c.fade_in = 0.25
	c.alpha = 0.8


func hit(pos: Vector2, color: Color) -> void:
	var p := puff(BOOM[0], pos + Vector2(randf_range(-6, 6), randf_range(-14, 0)), 16.0, 36.0, 0.10)
	p.rot = randi() % 4 * PI / 2.0
	p.tint = color.lightened(0.45)


func graze(pos: Vector2) -> void:
	var p := puff(SWIRL, pos, 34.0, 92.0, 0.32)
	p.rot = randf() * TAU
	p.spin = 7.0


func spark(pos: Vector2, size := 70.0, tint := Color.WHITE) -> void:
	var p := puff(SPARK, pos, size * 0.4, size, 0.32)
	p.tint = tint
	p.rot = randf() * TAU


func shock(pos: Vector2, radius: float, color: Color, life := 0.45) -> void:
	var s := Shock.new()
	s.pos = pos
	s.radius = radius
	s.color = color
	s.life = life
	shocks.append(s)


func text(msg: String, pos: Vector2, color := Color.WHITE, size := 24) -> void:
	var p := Pop.new()
	p.text = msg
	p.pos = pos
	p.color = color
	p.size = UiKit.snap(size)
	pops.append(p)


func tick(dt: float) -> void:
	for p in puffs:
		p.age += dt
		p.pos += p.vel * dt
		p.rot += p.spin * dt
	for p in pops:
		p.age += dt
		p.pos.y -= 46.0 * dt
	for s in shocks:
		s.age += dt
	puffs = puffs.filter(func(p: Puff) -> bool: return p.age < p.life)
	pops = pops.filter(func(p: Pop) -> bool: return p.age < p.life)
	shocks = shocks.filter(func(s: Shock) -> bool: return s.age < s.life)
	queue_redraw()


func _draw() -> void:
	for s in shocks:
		var k := s.age / s.life
		var c := s.color
		c.a *= (1.0 - k) * 0.8
		draw_arc(s.pos, s.radius * (1.0 - pow(1.0 - k, 3.0)), 0.0, TAU, 40, c, 14.0 * (1.0 - k) + 2.0)
	for p in puffs:
		if p.age < 0.0:
			continue
		var k := p.age / p.life
		var h := lerpf(p.from, p.to, 1.0 - (1.0 - k) * (1.0 - k))
		var size := Vector2(h * p.tex.get_width() / p.tex.get_height(), h)
		var c := p.tint
		c.a *= p.alpha * (1.0 - k * k * k)
		if p.fade_in > 0.0:
			c.a *= clampf(k / p.fade_in, 0.0, 1.0)
		var at := p.pos + (p.follow.position if is_instance_valid(p.follow) else Vector2.ZERO)
		draw_set_transform(at, p.rot)
		draw_texture_rect(p.tex, Rect2(-size * 0.5, size), false, c)
	draw_set_transform(Vector2.ZERO)
	for p in pops:
		var font := UiKit.font(p.size)
		var c := p.color
		c.a = clampf((p.life - p.age) / 0.25, 0.0, 1.0)
		var w := font.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, p.size).x
		var at := Vector2(clampf(p.pos.x - w * 0.5, 8.0, 712.0 - w), p.pos.y)
		draw_string_outline(font, at, p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, p.size, 8, Color(0.05, 0.07, 0.14, c.a * 0.85))
		draw_string(font, at, p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, p.size, c)
