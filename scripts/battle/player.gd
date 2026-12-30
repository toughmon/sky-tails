class_name Player
extends Node2D
## 기수 + 탈것 + 동반자 두 마리. position 이 곧 피격 코어의 위치다.
## 캐릭터마다 다른 것(그림·기본 공격·궁극기)은 Hero 에, 모두에게 같은 규칙은 여기에 둔다.

enum Formation { FOCUS, SPREAD, HOMING }

const FORMATION_NAME := ["집중형", "확산형", "유도형"]
const MAX_HP := 3
const MAX_POWER := 4
const CORE_RADIUS := 6.0
const GRAZE_RADIUS := 56.0
const BREATH_TIME := 3.0        # 궁극기 무적 시간(캐릭터 공통)
## 대형 전환 무적 0.5초. 연타로 계속 무적이 되지 않도록 재충전 시간을 둔다.
const SWITCH_GUARD := 0.5
const SWITCH_COOLDOWN := 2.0

var battle: Battle
var hero: Hero
var target := Vector2.ZERO
var hp := MAX_HP
var power := 1
var formation := Formation.FOCUS
var invuln := 0.0
var shielded := false
var alive := true
var breath_left := 0.0
var switch_cooldown := 0.0

var _vel := Vector2.ZERO
var _age := 0.0
var _mate_cd := 0.0
var _lean := 0                  # -1 왼쪽, 1 오른쪽으로 기운 자세
var _body: Sprite2D
var _shadow: Sprite2D
var _mates: Array[Sprite2D] = []
var _shield: Sprite2D
var _core: Node2D


func _ready() -> void:
	hero = Hero.create(GameState.hero)
	_shadow = _sprite(hero.body, true)
	_shadow.modulate = Color(0.02, 0.05, 0.16, 0.20)
	for side: float in [-1.0, 1.0]:
		var b := _sprite(hero.companion, true)
		b.flip_h = side > 0.0
		b.position = hero.formation_pos[0] * Vector2(side, 1.0)
		_mates.append(b)
	_body = _sprite(hero.body, true)
	_shield = _sprite(preload("res://assets/fx/shield.png"))
	_shield.visible = false
	_core = Node2D.new()
	_core.draw.connect(_draw_core)
	add_child(_core)


func _sprite(tex: Texture2D, flapping := false) -> Sprite2D:
	var n := Pixel.sprite(tex, flapping)
	add_child(n)
	return n


func is_breathing() -> bool:
	return breath_left > 0.0


func can_be_hit() -> bool:
	return alive and invuln <= 0.0 and not is_breathing()


func tick(dt: float, area: Rect2) -> void:
	_age += dt
	invuln = maxf(0.0, invuln - dt)
	switch_cooldown = maxf(0.0, switch_cooldown - dt)
	if alive:
		_move(dt, area)
		var casting := is_breathing()
		if casting:
			breath_left -= dt
			if breath_left <= 0.0:
				_end_breath()
		if not casting or hero.fires_in_ult:
			hero.fire(self, dt)
			_fire_mates(dt)
	_animate(dt)


func _move(dt: float, area: Rect2) -> void:
	target = target.clamp(area.position, area.end)
	var step := (target - position) * (1.0 - exp(-20.0 * dt))
	step = step.limit_length(2600.0 * dt)
	position += step
	_vel = _vel.lerp(step / maxf(dt, 0.0001), 1.0 - exp(-14.0 * dt))


func shoot(kind: PlayerShots.Kind, at: Vector2, vel: Vector2, damage: float) -> void:
	battle.shots.fire(kind, at, vel, damage)


func _fire_mates(dt: float) -> void:
	_mate_cd -= dt
	if _mate_cd > 0.0:
		return
	var kind := hero.companion_shots[formation] as PlayerShots.Kind
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var at := position + _mates[i].position + Vector2(0, -26)
		match formation:
			Formation.FOCUS:
				_mate_cd = 0.12
				shoot(kind, at, Vector2(0, -1500), 4.5)
			Formation.SPREAD:
				_mate_cd = 0.19
				for k in 4:
					var a := side * (-0.12 + 0.21 * k)
					shoot(kind, at, Vector2(0, -1100).rotated(a), 6.0)
			Formation.HOMING:
				_mate_cd = 0.55
				shoot(kind, at, Vector2(320 * side, -260), 22.0)


## 더블탭. 무적이 함께 발동했으면 true.
func switch_formation() -> bool:
	if not alive:
		return false
	formation = ((formation + 1) % 3) as Formation
	_mate_cd = 0.1
	if switch_cooldown > 0.0:
		return false
	switch_cooldown = SWITCH_COOLDOWN
	invuln = maxf(invuln, SWITCH_GUARD)
	return true


func start_breath() -> void:
	breath_left = BREATH_TIME


func _end_breath() -> void:
	breath_left = 0.0
	invuln = maxf(invuln, 0.6)


## 실드가 막았으면 false, 실제로 다쳤으면 true.
func take_hit() -> bool:
	if shielded:
		shielded = false
		invuln = 1.0
		return false
	hp -= 1
	power = maxi(1, power - 1)
	invuln = 2.0
	if hp <= 0:
		alive = false
		visible = false
	return true


func revive() -> void:
	hp = MAX_HP
	alive = true
	visible = true
	invuln = 3.0
	breath_left = 0.0


func _animate(dt: float) -> void:
	# 빠르게 옆으로 움직이면 기운 자세로 바꾼다. 켜고 끄는 속도를 달리해 경계에서 떨리지 않게 한다
	if absf(_vel.x) > 330.0:
		_lean = int(signf(_vel.x))
	elif absf(_vel.x) < 170.0:
		_lean = 0
	_body.texture = hero.body_ult if is_breathing() else [hero.body_left, hero.body, hero.body_right][_lean + 1]
	Pixel.flap(_body, sin(_age * 8.5) * (2.0 if _lean != 0 else 5.0))
	_shadow.texture = _body.texture if not is_breathing() else hero.body
	Pixel.flap(_shadow, sin(_age * 8.5) * 5.0)
	_shadow.position = Vector2(30, 64)
	var blink := invuln > 0.0 and alive and not is_breathing() and fmod(_age, 0.14) < 0.06
	_body.modulate = Color(0.75, 1.0, 1.0, 0.55) if blink else Color.WHITE
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var want: Vector2 = hero.formation_pos[formation] * Vector2(side, 1.0) + Vector2(0, 5.0 * sin(_age * 4.0 + i * 1.7))
		want.x = clampf(position.x + want.x, 26.0, 694.0) - position.x
		var b := _mates[i]
		b.position = b.position.lerp(want - _vel * 0.012, 1.0 - exp(-13.0 * dt))
		Pixel.flap(b, sin(_age * 13.0 + i) * 3.0)
	_shield.visible = shielded
	_shield.modulate.a = 0.8 + 0.2 * sin(_age * 5.0)
	_core.queue_redraw()


func _draw_core() -> void:
	var pulse := 0.5 + 0.5 * sin(_age * 7.0)
	_core.draw_circle(Vector2.ZERO, CORE_RADIUS + 4.0, Color(0.05, 0.08, 0.16, 0.85))
	_core.draw_circle(Vector2.ZERO, CORE_RADIUS + 1.5, Color(0.35, 0.95, 1.0))
	_core.draw_circle(Vector2.ZERO, CORE_RADIUS - 2.0, Color(1, 1, 1, 0.8 + 0.2 * pulse))
