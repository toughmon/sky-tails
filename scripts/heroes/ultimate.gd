class_name Ultimate
extends Node2D
## 궁극기 연출과 피해. 3초 무적·탄 소거 같은 공통 규칙은 Battle/Player 가 처리하고,
## 캐릭터마다 다른 공격만 여기서 정의한다. 좌표계는 전투 화면과 같다.

var battle: Battle
## 적보다 뒤에 그릴지. 화면을 넓게 덮는 궁극기가 보스를 가리지 않게 한다.
var behind_foes := false


func begin() -> void:
	pass


## 매 프레임. 발동 중이 아니어도 불리므로 남은 연출을 마저 진행할 수 있다.
func tick(_dt: float) -> void:
	pass


## 이 자리의 적 마법탄이 궁극기에 타서 별이 되는지.
func burns(_at: Vector2) -> bool:
	return false


func active() -> bool:
	return battle.player.is_breathing()


## 공격할 적을 무작위로 고른다. 없으면 null.
func pick_foe() -> Enemy:
	var open: Array[Enemy] = battle.foes.filter(func(e: Enemy) -> bool: return not e.dead and e.vulnerable)
	return null if open.is_empty() else open[battle.rng.randi() % open.size()]


func strike_area(at: Vector2, radius: float, damage: float) -> bool:
	var any := false
	for e: Enemy in battle.foes.duplicate():
		if not e.dead and e.vulnerable and e.receive(at, radius, damage):
			any = true
	return any


func clear_bullets(at: Vector2, radius: float) -> void:
	battle.bullets_to_stars(battle.bullets.take_if(func(p: Vector2) -> bool: return p.distance_to(at) < radius))
