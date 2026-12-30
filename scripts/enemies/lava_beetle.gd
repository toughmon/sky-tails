class_name LavaBeetle
extends Boss
## 중간보스 용암 풍뎅이: 시간이 지나면 터지는 용암탄. 등딱지가 달아오르면 불줄기를 좌우로 휘두른다.

const JAW := Vector2(0, 150)

var _lob := 0.8
var _sweep := 0.0
var _sweep_cd := 0.0
var _burst := 2.4


func _spawn(_cfg: Dictionary) -> void:
	title = "용암 풍뎅이"
	hp = 6600.0
	points = 5500
	boom_size = 420.0
	gifts = ["h", "p"]
	home = Vector2(360, 330)
	sway = Vector2(120, 16)
	hull_top = -70.0
	hull_bottom = 70.0
	hull_width = 100.0
	weak = Vector2(0, 100)
	position = Vector2(360, -260)
	make_body(preload("res://assets/sprites/lava_beetle.png"), Vector2(36, 70))


func _attack(dt: float) -> void:
	flap(9.0, 3.0)
	_lob -= dt
	if _lob <= 0.0:
		_lob = (2.5 if enraged() else 1.9) / hard
		var to := (battle.player.position - position - JAW).angle()
		for k: float in [-0.5, 0.0, 0.5]:
			battle.bullets.bomb(position + JAW, Vector2.from_angle(to + k) * 250.0, 1.15 + 0.12 * absf(k), 8)
		battle.fx.spark(position + JAW, 90.0)
		Sfx.play("boom", 0.2, 0.5)
	if enraged():
		_sweep_cd -= dt
		if _sweep_cd <= 0.0:
			_sweep_cd = 0.10 / hard
			_sweep += 0.10
			battle.bullets.fire(position + JAW, Vector2.from_angle(PI / 2.0 + sin(_sweep) * 0.95) * 300.0, 30.0)
	else:
		_burst -= dt
		if _burst <= 0.0:
			_burst = 2.6 / hard
			battle.bullets.aimed(position + JAW, battle.player.position, 340.0, 4, 0.5, 34.0)
