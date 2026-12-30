class_name Beetle
extends Enemy
## 갑옷 풍뎅이: 느린 탱커. 조준 5연발, 잡으면 파워 아이템.

var _next := 1.5
var _left := 0
var _lock := Vector2.ZERO


func _spawn(_cfg: Dictionary) -> void:
	hp = 330.0
	points = 600
	radius = 56.0
	body_radius = 40.0
	boom_size = 210.0
	if drop == "":
		drop = "p"
	make_body(preload("res://assets/sprites/beetle.png"))


func _behave(dt: float) -> void:
	position.y += (120.0 if position.y < 90.0 else 46.0 if age < 16.0 else 200.0) * dt
	flap(11.0, 1.5)      # 다리만 꿈지럭거린다
	_next -= dt
	if _next <= 0.0 and on_screen():
		if _left == 0:
			_left = 5
			_lock = battle.player.position
		battle.bullets.aimed(position + Vector2(0, 74), _lock, 330.0, 1, 0.0, 36.0)
		_left -= 1
		_next = 0.13 if _left > 0 else 2.2 / hard
