class_name Background
extends Node2D
## 세로로 끝없이 이어지는 스테이지 배경 + 더 빠르게 지나가는 구름.

const TEXTURES := [
	preload("res://assets/bg/stage1.png"), preload("res://assets/bg/stage2.png"), preload("res://assets/bg/stage3.png"),
]
const CLOUDS: Array[Texture2D] = [
	preload("res://assets/bg/cloud_a.png"), preload("res://assets/bg/cloud_b.png"), preload("res://assets/bg/cloud_c.png"), preload("res://assets/bg/cloud_d.png"),
]
## 탄과 캐릭터가 묻히지 않도록 배경만 살짝 눌러 준다.
const DIM := [Color(0.92, 0.94, 1.0), Color(0.82, 0.76, 0.80), Color(0.84, 0.84, 0.92)]
const CLOUD_TINT := [Color(0.92, 0.96, 1.0, 0.92), Color(0.92, 0.52, 0.36, 0.50), Color(0.42, 0.44, 0.92, 0.48)]
const CLOUD_SPEED := 2.1       # 배경 대비 구름의 빠르기
const CLOUD_COUNT := 5

class Cloud:
	var tex: Texture2D
	var pos: Vector2
	var flip := false

var speed := 62.0
var scroll := 900.0
var _tex: Texture2D
var _dim := Color.WHITE
var _tint := Color.WHITE
var _clouds: Array[Cloud] = []
var _size := Vector2(720, 1280)


func setup(stage: int, size: Vector2) -> void:
	_size = size
	_tex = TEXTURES[stage - 1]
	_dim = DIM[stage - 1]
	_tint = CLOUD_TINT[stage - 1]
	if _clouds.is_empty():
		for i in CLOUD_COUNT:
			var c := Cloud.new()
			_place(c, i)
			c.pos.y = _size.y * (i + 0.3) / CLOUD_COUNT
			_clouds.append(c)
	queue_redraw()


## 가운데 플레이 영역은 비우고 좌우 가장자리에 걸치게 놓는다.
func _place(c: Cloud, i: int) -> void:
	c.tex = CLOUDS[randi() % CLOUDS.size()]
	c.flip = randf() < 0.5
	var w := c.tex.get_width() * Pixel.SIZE
	var inside := randf_range(0.35, 0.95) * minf(w, 200.0)
	c.pos.x = inside - w if i % 2 == 0 else _size.x - inside


func tick(dt: float) -> void:
	scroll += speed * dt
	for i in _clouds.size():
		var c := _clouds[i]
		c.pos.y += speed * CLOUD_SPEED * dt
		if c.pos.y > _size.y + 20.0:
			_place(c, i)
			c.pos.y = -c.tex.get_height() * Pixel.SIZE - randf_range(20.0, 160.0)
	queue_redraw()


func _draw() -> void:
	if _tex == null:
		return
	var tile := _tex.get_size() * Pixel.SIZE
	var y := snappedf(fposmod(scroll, tile.y), Pixel.SIZE) - tile.y
	while y < _size.y + 20.0:
		# 화면이 흔들릴 때 가장자리가 비지 않도록 좌우에도 한 장씩 잇는다
		for x: float in [-tile.x, 0.0, tile.x]:
			draw_texture_rect(_tex, Rect2(Vector2(x, y), tile), false, _dim)
		y += tile.y
	for c in _clouds:
		var size := c.tex.get_size() * Pixel.SIZE
		var at := Rect2(c.pos.snapped(Vector2(Pixel.SIZE, Pixel.SIZE)), size)
		if c.flip:
			at = Rect2(at.position, Vector2(-size.x, size.y))
		draw_texture_rect(c.tex, at, false, _tint)
