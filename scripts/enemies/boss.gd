class_name Boss
extends Enemy
## 보스급 적의 공통부: 이름, 페이즈, 세로로 긴 판정, 등장과 최후.
## 하위 클래스는 _spawn() 에서 값을 정하고 _attack() 에 공격만 적는다.

const FALL_TIME := 2.4

var title := ""
var grand := false                    # 스테이지 보스. 쓰러질 때 천천히 무너진다
var phase := 1
var phase_hp: Array[float] = []       # 페이즈마다 새로 차는 체력. 비어 있으면 hp 하나로 끝난다
var notes: Array[PackedStringArray] = []   # 2페이즈부터의 안내 문구 [큰 글씨, 작은 글씨]
var gifts: Array[String] = []         # 쓰러뜨리면 떨어뜨리는 아이템

## 화면에서 버티는 자리와 흔들리는 폭·빠르기.
var home := Vector2(360, 292)
var sway := Vector2(150, 14)
var sway_rate := Vector2(0.55, 0.9)
var lift := Vector2.ZERO              # 공격 동작 때문에 자리에서 벗어난 거리
var pace := 1.6
var entry := 2.4                      # 이 시간이 지나야 공격을 시작한다

## 몸통 판정: 세로 선분(hull_top~hull_bottom)에서 hull_width 안쪽.
var hull_top := -80.0
var hull_bottom := 105.0
var hull_width := 96.0
var weak := Vector2(0, 110)           # 유도탄과 봇이 노리는 곳
var change_time := 1.5

var _scale_hp := 1.0
var _changing := 0.0
var _dying := 0.0
var _aura: Sprite2D


func setup(b: Battle, cfg: Dictionary, hp_scale: float, hard_scale: float) -> void:
	is_boss = true
	_scale_hp = hp_scale
	super.setup(b, cfg, hp_scale, hard_scale)


## 마지막 페이즈에만 켜지는 마젠타 기운.
func make_aura(tex: Texture2D, at := Vector2.ZERO) -> void:
	_aura = Pixel.sprite(tex)
	_aura.modulate = Color(1.0, 0.1, 0.75, 0.0)
	_aura.position = at
	add_child(_aura)
	move_child(_aura, 1)


func phases() -> int:
	return maxi(1, phase_hp.size())


func enraged() -> bool:
	return hp < max_hp * 0.5


func bar_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)


func is_invincible() -> bool:
	return _changing > 0.0 or _dying > 0.0


func aim_point() -> Vector2:
	return position + weak


func _behave(dt: float) -> void:
	if _dying > 0.0:
		_fall(dt)
		return
	_drift(dt)
	if _aura and phase >= phases():
		_aura.modulate.a = 0.30 + 0.16 * sin(age * 6.0)
		_aura.scale = Vector2.ONE * Pixel.SIZE * (1.05 + 0.02 * sin(age * 6.0))
	if _changing > 0.0:
		_changing -= dt
		_morph(1.0 - _changing / change_time)
		return
	if age >= entry:
		_attack(dt)


func _drift(dt: float) -> void:
	if age < entry + 0.2:
		position = position.lerp(home, 1.0 - exp(-2.2 * dt))
	else:
		position = position.lerp(home + Vector2(sin(age * sway_rate.x), sin(age * sway_rate.y)) * sway + lift, 1.0 - exp(-pace * dt))


func _attack(_dt: float) -> void:
	pass


## 페이즈가 바뀌는 동안의 연출. k 는 0→1, 1 이상이면 끝난 순간이다.
func _morph(_k: float) -> void:
	pass


func _advance() -> void:
	phase += 1
	_changing = change_time
	hp = phase_hp[phase - 1] * _scale_hp
	max_hp = hp
	lift = Vector2.ZERO
	pace = 1.6
	battle.on_boss_phase(self)
	for i in 6:
		battle.fx.explode(position + _wreck_point(), 170.0, i * 0.16)


func hurt(damage: float) -> void:
	if dead or is_invincible():
		return
	hp -= damage
	_flash = 1.0
	if hp > 0.0:
		return
	if phase < phases():
		_advance()
	elif grand:
		_dying = FALL_TIME
		battle.on_boss_dying(self)
	else:
		dead = true
		battle.on_enemy_killed(self)


func _hull_distance(at: Vector2) -> float:
	var d := at - position
	d.y -= clampf(d.y, hull_top, hull_bottom)
	return d.length()


func receive(at: Vector2, r: float, damage: float) -> bool:
	if _dying > 0.0 or _hull_distance(at) > hull_width + r:
		return false
	hurt(damage)
	return true


func receive_beam(beam: BeamUltimate, damage: float) -> void:
	if beam.in_beam(position + weak, hull_width * 0.8):
		hurt(damage)


func touches(core: Vector2, r: float) -> bool:
	return _dying <= 0.0 and _hull_distance(core) < hull_width * 0.86 + r


func _wreck_point() -> Vector2:
	return Vector2(battle.rng.randf_range(-1.1, 1.1) * hull_width, battle.rng.randf_range(hull_top - 60.0, hull_bottom + 60.0))


func _fall(dt: float) -> void:
	var before := _dying
	_dying -= dt
	position += Vector2(sin(age * 40.0) * 2.0, 26.0 * dt)
	body.modulate = Color.WHITE.lerp(Color(0.25, 0.2, 0.25, 0.0), clampf(1.0 - _dying / 1.2, 0.0, 1.0))
	shadow.modulate.a = body.modulate.a * 0.26
	if _aura:
		_aura.modulate.a = body.modulate.a * 0.3
	if int(before * 9.0) != int(_dying * 9.0):
		battle.fx.explode(position + _wreck_point(), battle.rng.randf_range(130, 260))
		Sfx.play("boom", 0.2)
		battle.shake(7.0)
	if _dying <= 0.0:
		dead = true
		battle.on_enemy_killed(self)
