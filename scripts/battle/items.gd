class_name Items
extends Node2D
## 떨어지는 아이템. P 파워 / S 방벽 / B 폭탄 / H 회복 / 별(점수).

const TEX := {
	"p": preload("res://assets/fx/item_p.png"), "s": preload("res://assets/fx/item_s.png"),
	"b": preload("res://assets/fx/item_b.png"), "h": preload("res://assets/fx/item_h.png"),
	"star": preload("res://assets/fx/star.png"),
}
## 별과 구분되도록 아이템 뒤에 까는 빛
const GLOW := {"p": Color(1.0, 0.5, 0.1, 0.35), "s": Color(0.4, 0.8, 1.0, 0.35), "b": Color(1.0, 0.85, 0.3, 0.35), "h": Color(1.0, 0.4, 0.5, 0.35)}
const MAGNET := 130.0
const PICK := 46.0

class Item:
	var kind := "star"
	var pos: Vector2
	var vel: Vector2
	var age := 0.0
	var homing := false

signal picked(kind: String, at: Vector2)

var live: Array[Item] = []


func drop(kind: String, pos: Vector2, homing := false) -> void:
	var it := Item.new()
	it.kind = kind
	it.pos = pos.clamp(Vector2(50, -40), Vector2(670, 4000))
	it.homing = homing
	it.vel = Vector2(randf_range(-150, 150), randf_range(-260, -120)) if homing else Vector2(0, -90)
	live.append(it)


func tick(dt: float, bounds: Rect2, player_pos: Vector2, player_alive: bool) -> void:
	var keep: Array[Item] = []
	var got: Array[Item] = []
	for it in live:
		it.age += dt
		var to := player_pos - it.pos
		if player_alive and ((it.homing and it.age > 0.35) or to.length() < MAGNET):
			it.vel = it.vel.lerp(to.normalized() * 1150.0, 1.0 - exp(-7.0 * dt))
		else:
			var fall := 175.0 if it.kind == "star" else 125.0
			it.vel = it.vel.lerp(Vector2(sin(it.age * 2.2) * 40.0, fall), 1.0 - exp(-2.5 * dt))
		it.pos += it.vel * dt
		if player_alive and to.length() < PICK:
			got.append(it)
		elif it.pos.y < bounds.end.y + 60.0 and it.age < 14.0:
			keep.append(it)
	live = keep
	for it in got:
		picked.emit(it.kind, it.pos)
	queue_redraw()


func _draw() -> void:
	for it in live:
		var tex: Texture2D = TEX[it.kind]
		var size := tex.get_size() * Pixel.SIZE
		var at := it.pos
		if it.kind == "star":
			size.x *= absf(cos(it.age * 5.0)) * 0.7 + 0.3
		else:
			at.y += 5.0 * sin(it.age * 5.0)
			draw_circle(at, 42.0 + 3.0 * sin(it.age * 6.0), GLOW[it.kind])
		draw_texture_rect(tex, Rect2(at - size * 0.5, size), false)
