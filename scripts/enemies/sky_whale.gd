class_name SkyWhale
extends Enemy
## 스테이지 보스 고대 하늘고래. 실루엣이 바뀌는 3페이즈.
## 1: 껍질 포탑 3기 파괴 → 2: 드러난 크리스탈 공격 → 3: 파손·과열

const NAME := "고대 하늘고래"
const TEX: Array[Texture2D] = [
	preload("res://assets/sprites/whale1.png"), preload("res://assets/sprites/whale2.png"), preload("res://assets/sprites/whale3.png"),
]
const TURRET := preload("res://assets/sprites/turret.png")
## position 은 화면에서 보스가 버티는 기준점이고, 그림의 중심은 ART 만큼 아래에 있다.
const ART := Vector2(0, 157)
const TURRETS: Array[Vector2] = [Vector2(-84, 66), Vector2(84, 66), Vector2(0, 150)]
const CRYSTAL := Vector2(0, 35)
const TAIL := Vector2(96, 352)
const PHASE_HP := [2100.0, 7600.0, 9000.0]   # 1페이즈 값은 포탑 하나의 체력
const CHANGE_TIME := 1.7

var phase := 1
var turret_hp: Array[float] = [0.0, 0.0, 0.0]
var _turret_max := 1.0
var _phase_max := 1.0
var _changing := 0.0
var _next: Sprite2D
var _marks: Node2D
var _aura: Sprite2D
var _t := 0.0               # 현재 페이즈가 시작된 뒤 흐른 시간
var _cd := [1.0, 1.6, 2.2]
var _spiral := 0.0
var _spiral_cd := 0.0
var _ring_cd := 4.0
var _fan_cd := 2.0
var _dying := 0.0
var _scale_hp := 1.0


func setup(b: Battle, cfg: Dictionary, hp_scale: float, hard_scale: float) -> void:
	_scale_hp = hp_scale
	super.setup(b, cfg, 1.0, hard_scale)
	_turret_max = float(PHASE_HP[0]) * hp_scale
	for i in 3:
		turret_hp[i] = _turret_max
	hp = _turret_max * 3.0
	max_hp = hp


func _spawn(_cfg: Dictionary) -> void:
	is_boss = true
	points = 20000
	boom_size = 520.0
	position = Vector2(360, -480)
	_aura = Pixel.sprite(TEX[2])
	_aura.modulate = Color(1.0, 0.1, 0.75, 0.0)
	_aura.position = ART
	make_body(TEX[0], ART + Vector2(44, 84))
	body.position = ART
	add_child(_aura)
	move_child(_aura, 1)
	_next = Pixel.sprite(TEX[1])
	_next.position = ART
	_next.modulate.a = 0.0
	add_child(_next)
	_marks = Node2D.new()
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


func _behave(dt: float) -> void:
	_t += dt
	if _dying > 0.0:
		_die_slowly(dt)
		return
	var home := Vector2(360 + sin(age * 0.42) * 92.0, 250 + sin(age * 0.7) * 16.0)
	position = position.lerp(home, 1.0 - exp(-(0.9 if age < 4.0 else 1.5) * dt))
	flap(2.2, 5.0)      # 지느러미가 천천히 젓는다
	if phase == 3:
		_aura.modulate.a = 0.30 + 0.16 * sin(age * 6.0)
		_aura.scale = Vector2.ONE * Pixel.SIZE * (1.05 + 0.02 * sin(age * 6.0))
	if _changing > 0.0:
		_changing -= dt
		_next.modulate.a = clampf(1.0 - _changing / (CHANGE_TIME * 0.6), 0.0, 1.0)
		if _changing <= 0.0:
			body.texture = TEX[phase - 1]
			shadow.texture = body.texture
			_next.modulate.a = 0.0
			_t = 0.0
		return
	if age < 3.4:
		return
	match phase:
		1: _phase_shell(dt)
		2: _phase_crystal(dt)
		3: _phase_overheat(dt)
	_marks.queue_redraw()


func _at(local: Vector2) -> Vector2:
	return position + local


# --- 1페이즈: 살아 있는 포탑이 번갈아 부채꼴 조준탄
func _phase_shell(dt: float) -> void:
	for i in 3:
		if turret_hp[i] <= 0.0:
			continue
		_cd[i] -= dt
		if _cd[i] <= 0.0:
			_cd[i] = 2.1 / hard
			battle.bullets.aimed(_at(TURRETS[i]), battle.player.position, 290.0, 3 + i % 2, 0.55, 34.0)
	_ring_cd -= dt
	if _ring_cd <= 0.0:
		_ring_cd = 4.6 / hard
		battle.bullets.ring(_at(TAIL), 14, 175.0, battle.rng.randf())


# --- 2페이즈: 두 갈래 나선 3.2초 → 5갈래 조준탄
func _phase_crystal(dt: float) -> void:
	var c := _at(CRYSTAL)
	var cycle := fmod(_t, 6.4)
	if cycle < 3.4:
		_spiral_cd -= dt
		if _spiral_cd <= 0.0:
			_spiral_cd = 0.12 / hard
			_spiral += 0.29
			for k in 2:
				battle.bullets.fire(c, Vector2.from_angle(_spiral + PI * k) * 215.0)
	else:
		_fan_cd -= dt
		if _fan_cd <= 0.0:
			_fan_cd = 0.85 / hard
			battle.bullets.aimed(c, battle.player.position, 320.0, 5, 0.85, 34.0)


# --- 3페이즈: 마주 도는 나선 + 가속하는 링
func _phase_overheat(dt: float) -> void:
	var c := _at(CRYSTAL)
	_spiral_cd -= dt
	if _spiral_cd <= 0.0 and fmod(_t, 5.6) < 4.2:
		_spiral_cd = 0.17 / hard
		_spiral += 0.23
		for k in 2:
			battle.bullets.fire(c, Vector2.from_angle(_spiral + PI * k) * 205.0)
			battle.bullets.fire(c, Vector2.from_angle(-_spiral * 0.8 + PI * k + 0.6) * 250.0)
	_ring_cd -= dt
	if _ring_cd <= 0.0:
		_ring_cd = 3.4 / hard
		battle.bullets.ring(c, 18, 120.0, battle.rng.randf(), 36.0)
		battle.shake(5.0)
	_fan_cd -= dt
	if _fan_cd <= 0.0:
		_fan_cd = 2.3 / hard
		battle.bullets.aimed(_at(TAIL), battle.player.position, 380.0, 3, 0.30, 34.0)


func _advance() -> void:
	phase += 1
	_changing = CHANGE_TIME
	_next.texture = TEX[phase - 1]
	hp = float(PHASE_HP[phase - 1]) * _scale_hp
	max_hp = hp
	battle.on_boss_phase(self)
	for i in 6:
		battle.fx.explode(_at(Vector2(battle.rng.randf_range(-90, 90), battle.rng.randf_range(-60, 300))), 170.0, i * 0.16)
	_marks.queue_redraw()


func _damage_crystal(damage: float) -> void:
	hp -= damage
	_flash = 0.7
	if hp <= 0.0:
		if phase == 2:
			_advance()
		else:
			_dying = 2.4
			battle.on_boss_dying(self)


func _damage_turret(i: int, damage: float) -> void:
	turret_hp[i] -= damage
	_flash = 0.4
	hp = maxf(turret_hp[0], 0.0) + maxf(turret_hp[1], 0.0) + maxf(turret_hp[2], 0.0)
	if turret_hp[i] <= 0.0:
		battle.on_part_destroyed(_at(TURRETS[i]), 1500)
		if hp <= 0.0:
			_advance()


func is_invincible() -> bool:
	return _changing > 0.0 or _dying > 0.0 or age < 2.6


func receive(at: Vector2, r: float, damage: float) -> bool:
	if _dying > 0.0:
		return false
	if phase == 1:
		for i in 3:
			if turret_hp[i] > 0.0 and at.distance_to(_at(TURRETS[i])) < 50.0 + r:
				if not is_invincible():
					_damage_turret(i, damage)
				return true
	elif at.distance_to(_at(CRYSTAL)) < 62.0 + r:
		if not is_invincible():
			_damage_crystal(damage)
		return true
	# 약점과 같은 줄로 올라가는 탄은 약점까지 통과시키고, 비껴간 탄만 몸통에서 막는다.
	# 껍질이 열린 뒤에는 몸통에도 약하게나마 피해가 들어간다.
	if _lined_up(at.x, r) or not _on_body(at, r):
		return false
	if phase > 1 and not is_invincible():
		_damage_crystal(damage * 0.3)
	return true


func _lined_up(x: float, r: float) -> bool:
	if phase > 1:
		return absf(x - _at(CRYSTAL).x) < 62.0 + r
	for i in 3:
		if turret_hp[i] > 0.0 and absf(x - _at(TURRETS[i]).x) < 50.0 + r:
			return true
	return false


func _on_body(at: Vector2, r: float) -> bool:
	var d := at - _at(Vector2.ZERO)
	d.y -= clampf(d.y, 15.0, 90.0)
	return d.length() < 112.0 + r


func receive_beam(beam: BeamUltimate, damage: float) -> void:
	if is_invincible():
		return
	if phase == 1:
		for i in 3:
			if phase == 1 and turret_hp[i] > 0.0 and beam.in_beam(_at(TURRETS[i]), 40.0):
				_damage_turret(i, damage * 0.6)
	elif beam.in_beam(_at(CRYSTAL), 60.0):
		_damage_crystal(damage)


func touches(core: Vector2, r: float) -> bool:
	return _dying <= 0.0 and (core.distance_to(_at(Vector2(0, 80))) < 104.0 + r or core.distance_to(_at(Vector2(20, 226))) < 72.0 + r or core.distance_to(_at(TAIL)) < 56.0 + r)


func aim_point() -> Vector2:
	if phase == 1:
		for i in [2, 1, 0]:
			if turret_hp[i] > 0.0:
				return _at(TURRETS[i])
	return _at(CRYSTAL)


func bar_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)


func _die_slowly(dt: float) -> void:
	var before := _dying
	_dying -= dt
	position += Vector2(sin(age * 40.0) * 2.0, 26.0 * dt)
	body.modulate = Color.WHITE.lerp(Color(0.25, 0.2, 0.25, 0.0), clampf(1.0 - _dying / 1.2, 0.0, 1.0))
	_aura.modulate.a = body.modulate.a * 0.3
	shadow.modulate.a = body.modulate.a * 0.26
	if int(before * 9.0) != int(_dying * 9.0):
		battle.fx.explode(_at(Vector2(battle.rng.randf_range(-120, 110), battle.rng.randf_range(-90, 390))), battle.rng.randf_range(130, 260))
		Sfx.play("boom", 0.2)
		battle.shake(7.0)
	if _dying <= 0.0:
		dead = true
		battle.on_enemy_killed(self)


func _draw_marks() -> void:
	if phase != 1 or _changing > 0.0 or age < 2.6:
		return
	# 부서진 포탑 자리는 그을음으로, 남은 포탑은 체력 막대와 함께 그린다
	for i in 3:
		var p := TURRETS[i]
		if turret_hp[i] > 0.0:
			Pixel.draw(_marks, TURRET, p)
			_marks.draw_rect(Rect2(p + Vector2(-28, 36), Vector2(56, 10)), Color(0.02, 0.05, 0.10, 0.9))
			_marks.draw_rect(Rect2(p + Vector2(-26, 38), Vector2(52.0 * turret_hp[i] / _turret_max, 6)), Color(0.4, 1.0, 0.95))
		else:
			for k in 4:
				_marks.draw_circle(p, 38.0 - k * 8.0, Color(0.04, 0.03, 0.05, 0.30))
