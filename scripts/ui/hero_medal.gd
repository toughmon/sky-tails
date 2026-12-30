class_name HeroMedal
extends Button
## 홈 화면의 액자 초상화. 잠긴 캐릭터는 어둡게 두고 자물쇠를 얹는다.

const LOCK := preload("res://assets/ui/lock.png")

var hero_id := "knight"
var open := true
var chosen := false:
	set(v):
		chosen = v
		queue_redraw()

var _face: Texture2D


func setup(id: String) -> void:
	hero_id = id
	open = GameState.hero_open(id)
	_face = Hero.face(id)
	focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	tooltip_text = Hero.INFO[id].name


func _draw() -> void:
	var tint: Color = Hero.INFO[hero_id].color
	var area := Rect2(Vector2.ZERO, size)
	if chosen:
		draw_rect(area.grow(6.0), tint)
	draw_rect(area.grow(-4.0), Color(tint.darkened(0.72), 1.0))
	Pixel.draw(self, _face, size * 0.5, 1.0, Color.WHITE if open else Color(0.10, 0.12, 0.20))
	var frame := UiKit.skin(UiKit.GOLDEN if chosen else UiKit.BRONZE if open else UiKit.SILVER, 20)
	frame.draw_center = false
	draw_style_box(frame, area)
	if not open:
		Pixel.draw(self, LOCK, size * 0.5)
