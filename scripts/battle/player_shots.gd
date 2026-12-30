class_name PlayerShots
extends Node2D
## 아군 탄 전부. 종류마다 그림·크기·성질은 SPEC 한 줄로 정한다.

enum Kind {
	BOLT, FAN, HOMING, PIERCE,          # 하늘 기사
	ARROW, DART, GALE,                  # 엘프 궁수
	SHARD, SPLINTER, HEX, LANCE,        # 보라 마법사
	LEAF, GOLD_LEAF, PETAL, WISP,       # 드루이드
}

const BOLT_TEX := preload("res://assets/fx/bolt.png")
const ARROW_TEX := preload("res://assets/fx/arrow.png")
const SHARD_TEX := preload("res://assets/fx/shard.png")
const LEAF_TEX := preload("res://assets/fx/leaf.png")
## size 그림 크기, radius 판정 반지름, turn 유도 회전 속도(0 = 직진), speed 유도탄의 최고 속도, pierce 관통, life 수명(초)
const SPEC := {
	Kind.BOLT: {"tex": BOLT_TEX, "size": Vector2(26, 74), "radius": 11.0},
	Kind.FAN: {"tex": BOLT_TEX, "size": Vector2(18, 52), "radius": 11.0, "tint": Color(1.0, 0.95, 0.75)},
	Kind.HOMING: {"tex": BOLT_TEX, "size": Vector2(34, 60), "radius": 11.0, "turn": 7.0, "speed": 860.0, "tint": Color(1.0, 0.78, 0.62)},
	Kind.PIERCE: {"tex": preload("res://assets/fx/bolt_cyan.png"), "size": Vector2(42, 124), "radius": 15.0, "pierce": true},
	Kind.ARROW: {"tex": ARROW_TEX, "size": Vector2(26, 78), "radius": 11.0, "turn": 5.5, "speed": 1150.0, "life": 1.7},
	Kind.DART: {"tex": ARROW_TEX, "size": Vector2(18, 52), "radius": 11.0},
	Kind.GALE: {"tex": preload("res://assets/fx/gale.png"), "size": Vector2(66, 120), "radius": 18.0, "pierce": true},
	Kind.SHARD: {"tex": SHARD_TEX, "size": Vector2(28, 56), "radius": 11.0},
	Kind.SPLINTER: {"tex": SHARD_TEX, "size": Vector2(18, 36), "radius": 11.0},
	Kind.HEX: {"tex": SHARD_TEX, "size": Vector2(28, 56), "radius": 11.0, "turn": 7.0, "speed": 860.0, "tint": Color(0.75, 0.85, 1.0)},
	Kind.LANCE: {"tex": SHARD_TEX, "size": Vector2(48, 120), "radius": 18.0, "pierce": true},
	Kind.LEAF: {"tex": LEAF_TEX, "size": Vector2(22, 74), "radius": 15.0},
	Kind.GOLD_LEAF: {"tex": LEAF_TEX, "size": Vector2(30, 84), "radius": 17.0, "pierce": true, "tint": Color(1.0, 0.95, 0.55)},
	Kind.PETAL: {"tex": LEAF_TEX, "size": Vector2(14, 42), "radius": 11.0},
	Kind.WISP: {"tex": preload("res://assets/fx/spirit.png"), "size": Vector2(36, 54), "radius": 11.0, "turn": 7.0, "speed": 860.0},
}
## 보스 약점(반지름 약 62)보다 넓으면 관통 잎날이 몸통에 먼저 닿아 힘을 잃는다.
const ORBIT_RADIUS := 62.0

class Shot:
	var pos: Vector2
	var vel: Vector2
	var kind := Kind.BOLT
	var spec: Dictionary
	var damage := 10.0
	var life := 3.0
	var struck: Array[int] = []
	# 고리로 도는 탄(잎날): 중심이 vel 로 나아가고 탄은 그 둘레를 돈다
	var spin := 0.0
	var angle := 0.0
	var center: Vector2
	var age := 0.0

	func heading() -> float:
		return vel.angle() if spin == 0.0 else angle + PI / 2.0 * signf(spin)

var live: Array[Shot] = []
var battle: Battle


func fire(kind: Kind, pos: Vector2, vel: Vector2, damage: float) -> Shot:
	var s := Shot.new()
	s.kind = kind
	s.spec = SPEC[kind]
	s.pos = pos
	s.vel = vel
	s.damage = damage
	s.life = s.spec.get("life", 3.0)
	live.append(s)
	return s


func fire_orbit(kind: Kind, center: Vector2, vel: Vector2, angle: float, spin: float, damage: float) -> void:
	var s := fire(kind, center, vel, damage)
	s.center = center
	s.angle = angle
	s.spin = spin


func tick(dt: float, bounds: Rect2) -> void:
	var area := bounds.grow(50.0)
	var keep: Array[Shot] = []
	for s in live:
		s.life -= dt
		if s.spin != 0.0:
			s.age += dt
			s.angle += s.spin * dt
			s.center += s.vel * dt
			s.pos = s.center + Vector2.from_angle(s.angle) * ORBIT_RADIUS * minf(1.0, 0.25 + s.age * 2.6)
		else:
			if s.spec.has("turn"):
				_steer(s, dt)
			s.pos += s.vel * dt
		var inside := area.has_point(s.pos) if s.spin == 0.0 else area.grow(ORBIT_RADIUS).has_point(s.center)
		if s.life > 0.0 and inside and not _strike(s):
			keep.append(s)
	live = keep
	queue_redraw()


func _steer(s: Shot, dt: float) -> void:
	var target := battle.nearest_aim_point(s.pos)
	if target == Vector2.INF:
		return
	var a := rotate_toward(s.vel.angle(), (target - s.pos).angle(), float(s.spec.turn) * dt)
	s.vel = Vector2.from_angle(a) * minf(s.vel.length() + 900.0 * dt, float(s.spec.speed))


## 맞춰서 사라져야 하면 true.
func _strike(s: Shot) -> bool:
	var pierce: bool = s.spec.get("pierce", false)
	for e in battle.foes:
		if e.dead or not e.vulnerable:
			continue
		if pierce and s.struck.has(e.get_instance_id()):
			continue
		if e.receive(s.pos, s.spec.radius, s.damage):
			battle.fx.hit(s.pos, battle.player.hero.info.color)
			if not pierce:
				return true
			s.struck.append(e.get_instance_id())
	return false


func _draw() -> void:
	for s in live:
		var size: Vector2 = s.spec.size
		draw_set_transform(s.pos, s.heading() + PI / 2.0)
		draw_texture_rect(s.spec.tex, Rect2(-size * 0.5, size), false, s.spec.get("tint", Color.WHITE))
	draw_set_transform(Vector2.ZERO)
