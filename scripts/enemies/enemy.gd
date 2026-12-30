class_name Enemy
extends Node2D
## 모든 적의 공통부. 하위 클래스는 _behave() 에서 움직임과 공격만 정의한다.

var battle: Battle
var hp := 30.0
var max_hp := 30.0
var radius := 34.0          # 아군 탄에 맞는 반지름
var body_radius := 24.0     # 플레이어와 부딪히는 반지름
var points := 100
var boom_size := 120.0
var drop := ""
var hard := 1.0             # 스테이지 난이도 배수(발사 간격 등)
var dead := false           # 처치됨
var gone := false           # 화면 밖으로 나감
var vulnerable := false
var is_boss := false
var age := 0.0
var body: Sprite2D
var shadow: Sprite2D
var _flash := 0.0


func setup(b: Battle, cfg: Dictionary, hp_scale: float, hard_scale: float) -> void:
	battle = b
	hard = hard_scale
	drop = cfg.get("drop", "")
	position = Vector2(float(cfg.get("x", 360.0)), float(cfg.get("y", -90.0)))
	_spawn(cfg)
	hp *= hp_scale
	max_hp = hp


func _spawn(_cfg: Dictionary) -> void:
	pass


func _behave(_dt: float) -> void:
	pass


## 플레이어가 처치한 순간. 화면 밖으로 나간 경우에는 불리지 않는다.
func on_killed() -> void:
	pass


func make_body(tex: Texture2D, shadow_offset := Vector2(20, 42)) -> void:
	shadow = Pixel.sprite(tex, true)
	shadow.position = shadow_offset
	shadow.modulate = Color(0.02, 0.04, 0.14, 0.18)
	add_child(shadow)
	body = Pixel.sprite(tex, true)
	add_child(body)


## 날갯짓. points: 날개 끝이 오르내리는 폭(그림의 점 단위).
func flap(rate: float, points: float) -> void:
	Pixel.flap(body, sin(age * rate) * points)
	Pixel.flap(shadow, sin(age * rate) * points)


func tick(dt: float) -> void:
	age += dt
	_flash = maxf(0.0, _flash - dt * 9.0)
	_behave(dt)
	vulnerable = position.y > -10.0
	if body:
		Pixel.flash(body, _flash * (0.16 if is_boss else 0.30 if max_hp > 150.0 else 0.7))   # 오래 맞는 적일수록 약하게
		shadow.rotation = body.rotation
	if position.y > battle.bounds.end.y + 120.0 or position.x < -160.0 or position.x > 880.0:
		gone = true


func on_screen() -> bool:
	return position.y > 10.0 and position.y < battle.bounds.end.y - 260.0


## 아군 탄 판정. 맞았으면 피해를 입고 true.
func receive(at: Vector2, r: float, damage: float) -> bool:
	if at.distance_squared_to(position) > (radius + r) * (radius + r):
		return false
	hurt(damage)
	return true


func receive_beam(beam: BeamUltimate, damage: float) -> void:
	if beam.in_beam(position, radius):
		hurt(damage)


func touches(core: Vector2, r: float) -> bool:
	return core.distance_squared_to(position) < (body_radius + r) * (body_radius + r)


func aim_point() -> Vector2:
	return position


func hurt(damage: float) -> void:
	if dead:
		return
	hp -= damage
	_flash = 1.0
	if hp <= 0.0:
		dead = true
		battle.on_enemy_killed(self)
