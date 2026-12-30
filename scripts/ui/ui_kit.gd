class_name UiKit
extends RefCounted
## 픽셀 UI 시트(pixel-ui-icons-v10)의 버튼·액자와 픽셀 글꼴(갈무리).

const NAVY := Color(0.055, 0.098, 0.196, 0.94)
const NAVY_DEEP := Color(0.031, 0.059, 0.129, 0.96)
const GOLD := Color(0.72, 0.53, 0.30)
const GOLD_BRIGHT := Color(0.98, 0.80, 0.48)
const CREAM := Color(0.98, 0.93, 0.83)
const MUTED := Color(0.66, 0.70, 0.79)
const INK := Color(0.05, 0.07, 0.14)

const ORANGE_BUTTON := preload("res://assets/ui/btn_orange.png")
const BLUE_BUTTON := preload("res://assets/ui/btn_blue.png")
const GRAY_BUTTON := preload("res://assets/ui/btn_gray.png")
const BRONZE := preload("res://assets/ui/frame_bronze.png")
const SILVER := preload("res://assets/ui/frame_silver.png")
const GOLDEN := preload("res://assets/ui/frame_gold.png")

static var _big: FontFile
static var _small: FontFile


## 픽셀 글꼴은 제 크기의 정수 배에서만 또렷하다: 작은 글씨 10의 배수, 나머지 12의 배수.
static func snap(size: int) -> int:
	return 20 if size <= 21 else maxi(24, roundi(size / 12.0) * 12)


static func font(size := 24) -> Font:
	if _big == null:
		_big = load("res://assets/fonts/Galmuri11-Bold.ttf")
		_small = load("res://assets/fonts/Galmuri9.ttf")
		for f: FontFile in [_big, _small]:
			f.hinting = TextServer.HINTING_NONE
			f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return _small if snap(size) == 20 else _big


## 모서리는 그대로 두고 가운데만 늘리는 판(버튼·액자).
static func skin(tex: Texture2D, margin := 20, pad := 18, tint := Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.set_texture_margin_all(margin)
	s.set_content_margin_all(pad)
	s.modulate_color = tint
	return s


## 색 테두리 액자. 은색 액자를 물들여 쓴다.
static func frame(tint: Color, pad := 18) -> StyleBoxTexture:
	return skin(SILVER, 20, pad, tint)


static func panel(pad := 28) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", skin(BRONZE, 20, pad))
	return p


static func label(text: String, size := 26, color := CREAM, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(size))
	l.add_theme_font_size_override("font_size", snap(size))
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline if snap(size) > 20 else 4)
		l.add_theme_color_override("font_outline_color", INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, primary := true, size := 32) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font(size))
	b.add_theme_font_size_override("font_size", snap(size))
	_dress(b, primary)
	b.add_theme_stylebox_override("disabled", skin(GRAY_BUTTON, 20, 16))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, CREAM)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.54, 0.62))
	b.add_theme_constant_override("outline_size", 8)
	b.add_theme_color_override("font_outline_color", Color(0.35, 0.12, 0.02, 0.8) if primary else INK)
	b.custom_minimum_size = Vector2(0, size * 2.3)
	b.pressed.connect(func() -> void: Sfx.play("ui"))
	return b


static func _dress(b: Button, primary: bool) -> void:
	var tex := ORANGE_BUTTON if primary else BLUE_BUTTON
	b.add_theme_stylebox_override("normal", skin(tex, 20, 16))
	b.add_theme_stylebox_override("hover", skin(tex, 20, 16, Color(1.12, 1.12, 1.12)))
	b.add_theme_stylebox_override("pressed", skin(tex, 20, 16, Color(0.78, 0.78, 0.78)))


static func icon(tex: Texture2D, height: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(height * tex.get_width() / tex.get_height(), height)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func vbox(gap := 14) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func hbox(gap := 14) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	return h


## 받침이 있으면 "을", 없으면 "를".
static func object_particle(word: String) -> String:
	var c := word.unicode_at(word.length() - 1) - 0xAC00
	return "을" if c >= 0 and c < 11172 and c % 28 > 0 else "를"


static func comma(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## 켜고 끄는 설정 한 줄. on_change 는 새 값을 받는다.
static func toggle_row(title: String, value: bool, on_text: String, off_text: String, on_change: Callable) -> HBoxContainer:
	var row := hbox(16)
	var l := label(title, 25)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := button(on_text if value else off_text, value, 23)
	b.custom_minimum_size.x = 130
	b.toggle_mode = false
	var state := [value]
	b.pressed.connect(func() -> void:
		state[0] = not state[0]
		b.text = on_text if state[0] else off_text
		_dress(b, state[0])
		on_change.call(state[0]))
	row.add_child(b)
	return row


## 설정 항목 묶음(홈과 일시정지에서 함께 쓴다).
static func settings_rows() -> VBoxContainer:
	var v := vbox(14)
	v.add_child(toggle_row("궁극기 발동", GameState.auto_breath, "자동", "수동", func(on: bool) -> void:
		GameState.auto_breath = on
		GameState.save()))
	v.add_child(toggle_row("효과음", GameState.sfx_volume > 0.0, "켬", "끔", func(on: bool) -> void:
		GameState.sfx_volume = 0.8 if on else 0.0
		GameState.save()))
	v.add_child(toggle_row("화면 흔들림", GameState.shake, "켬", "끔", func(on: bool) -> void:
		GameState.shake = on
		GameState.save()))
	return v
