extends Control
## 홈: 타이틀, 캐릭터 선택, 스테이지 선택, 설정.

const HERO_X := 432.0          # 왼쪽 초상화 줄을 뺀 나머지의 가운데
const TOP := 214.0             # 타이틀 아래
const CARDS: Array[Texture2D] = [preload("res://assets/ui/card1.png"), preload("res://assets/ui/card2.png"), preload("res://assets/ui/card3.png")]

@onready var background: Background = $Background
@onready var dragon: Sprite2D = $Dragon
@onready var ui: Control = $Ui

var _t := 0.0
var _cards: Array[Button] = []
var _medals: Array[HeroMedal] = []
var _mates: Array[Sprite2D] = []
var _settings: Control
var _foot: VBoxContainer
var _rail: ColorRect
var _name: Label
var _about: Label
var _panel: PanelContainer
var _go: Button
var _shown := "knight"         # 화면에 보여 주는 캐릭터. 잠긴 캐릭터도 미리 볼 수 있다
var _hero_scale := 4.0
var _hero_y := 460.0
var _pop := 0.0


func _ready() -> void:
	GameState.current_stage = mini(GameState.current_stage, GameState.unlocked)
	for i in 2:
		var b := Pixel.sprite(null, true)
		b.flip_h = i == 1
		b.scale = Vector2(4, 4)
		add_child(b)
		move_child(b, dragon.get_index())
		_mates.append(b)
	dragon.material = Pixel.flapper()
	_build()
	_select(GameState.current_stage)
	_show_hero(GameState.hero)
	get_viewport().size_changed.connect(func() -> void: _select(GameState.current_stage))
	_foot.resized.connect(_layout)
	resized.connect(_layout)
	_layout.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:      # 안드로이드 뒤로 가기
		if _settings:
			_close_settings()
		else:
			get_tree().quit()


func _build() -> void:
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.24, 0.50, 0.72, 1.0])
	g.colors = PackedColorArray([Color(0.03, 0.06, 0.16, 0.55), Color(0.03, 0.06, 0.16, 0.0), Color(0.03, 0.06, 0.16, 0.0),
		Color(0.03, 0.06, 0.16, 0.62), Color(0.03, 0.06, 0.16, 0.85)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	gt.width = 1
	gt.height = 40      # 띠 모양으로 끊어 픽셀 배경과 맞춘다
	shade.texture = gt
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(shade)

	var head := UiKit.vbox(0)
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_top = 48
	head.add_child(UiKit.label("드래곤 브레스", 84, UiKit.CREAM, 20))
	head.add_child(UiKit.label("하늘 기사", 36, UiKit.GOLD_BRIGHT, 12))
	ui.add_child(head)

	_rail = ColorRect.new()
	_rail.color = UiKit.GOLD
	_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_rail)
	for id in Hero.IDS:
		var m := HeroMedal.new()
		m.setup(id)
		m.pressed.connect(func() -> void:
			Sfx.play("ui")
			_show_hero(id))
		_medals.append(m)
		ui.add_child(m)

	_foot = UiKit.vbox(16)
	_foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_foot.offset_left = 26
	_foot.offset_right = -26
	_foot.offset_bottom = -36
	ui.add_child(_foot)
	_panel = PanelContainer.new()
	_foot.add_child(_panel)
	var words := UiKit.vbox(2)
	_panel.add_child(words)
	_name = UiKit.label("", 32)
	_about = UiKit.label("", 21, UiKit.CREAM)
	words.add_child(_name)
	words.add_child(_about)
	var row := UiKit.hbox(14)
	_foot.add_child(row)
	for i in GameState.STAGE_COUNT:
		var c := _card(i + 1)
		_cards.append(c)
		row.add_child(c)
	var actions := UiKit.hbox(14)
	_foot.add_child(actions)
	_go = UiKit.button("출격", true, 42)
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_go.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/battle.tscn"))
	actions.add_child(_go)
	var opt := UiKit.button("설정", false, 28)
	opt.custom_minimum_size = Vector2(150, 0)
	opt.pressed.connect(_open_settings)
	actions.add_child(opt)
	_foot.add_child(UiKit.label("끌어서 이동 · 두 번 톡톡 대형 전환 · 마법탄을 스쳐 궁극기 충전", 20, UiKit.MUTED, 6))


func _card(stage: int) -> Button:
	var open := stage <= GameState.unlocked
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 236)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not open
	b.pressed.connect(func() -> void:
		Sfx.play("ui")
		_select(stage))
	var pic := TextureRect.new()
	pic.texture = CARDS[stage - 1]
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(Control.PRESET_TOP_WIDE)
	pic.offset_left = 12
	pic.offset_right = -12
	pic.offset_top = 12
	pic.offset_bottom = 120
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate = Color.WHITE if open else Color(0.22, 0.24, 0.32)
	b.add_child(pic)
	var v := UiKit.vbox(2)
	v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	v.offset_top = -114
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(UiKit.label(StageData.TITLE[stage - 1], 23, UiKit.CREAM if open else UiKit.MUTED))
	var stars := UiKit.hbox(4)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var s := UiKit.icon(preload("res://assets/fx/star.png"), 38)
		s.modulate = Color.WHITE if i < GameState.stars[stage - 1] else Color(0.18, 0.21, 0.32)
		stars.add_child(s)
	v.add_child(stars)
	var best := GameState.best[stage - 1]
	v.add_child(UiKit.label((UiKit.comma(best) if best > 0 else "기록 없음") if open else "이전 스테이지 클리어", 18, UiKit.MUTED))
	return b


func _select(stage: int) -> void:
	GameState.current_stage = stage
	background.setup(stage, get_viewport_rect().size)
	for i in _cards.size():
		var on := i + 1 == stage
		var box := UiKit.skin(UiKit.GOLDEN if on else UiKit.BRONZE if i < GameState.unlocked else UiKit.SILVER, 20, 6)
		if on:
			box.set_expand_margin_all(4)
		for s in ["normal", "hover", "pressed", "disabled"]:
			_cards[i].add_theme_stylebox_override(s, box)


## 캐릭터를 보여 준다. 합류한 캐릭터면 그대로 선택되고, 잠긴 캐릭터면 합류 조건만 알려 준다.
func _show_hero(id: String) -> void:
	_shown = id
	_pop = 1.0
	var open := GameState.hero_open(id)
	if open and GameState.hero != id:
		GameState.hero = id
		GameState.save()
	for m in _medals:
		m.chosen = m.hero_id == id
	var info: Dictionary = Hero.INFO[id]
	var h := Hero.create(id)
	dragon.texture = h.portrait
	for m in _mates:
		m.texture = h.companion
	for s: Sprite2D in [dragon, _mates[0], _mates[1]]:
		s.modulate = Color.WHITE if open else Color(0.10, 0.12, 0.20, 0.92)
	_name.text = "%s · %s" % [info.name, info.mount]
	_name.add_theme_color_override("font_color", (info.color as Color).lightened(0.25) if open else UiKit.MUTED)
	_about.text = "%s   |   궁극기 %s: %s" % [info.attack, info.ult, info.ult_desc] if open else \
		"스테이지 %d ‘%s’%s 클리어하면 합류합니다" % [info.stage, StageData.TITLE[info.stage - 1], UiKit.object_particle(StageData.TITLE[info.stage - 1])]
	_panel.add_theme_stylebox_override("panel", UiKit.frame((info.color as Color).lightened(0.35) if open else Color(0.7, 0.72, 0.8), 18))
	_go.disabled = not open
	_go.text = "출격" if open else "아직 합류 전"
	_layout()


## 초상화 줄과 캐릭터 그림을 타이틀과 하단 묶음 사이 빈 공간에 맞춘다.
func _layout() -> void:
	var bottom := _foot.position.y - 14.0
	var room := bottom - TOP
	if room < 100.0:
		return
	var step := minf(room / _medals.size(), 156.0)
	var d := minf(snappedf(step - 14.0, 2.0), 112.0)
	var y0 := TOP + (room - step * _medals.size()) * 0.5
	for i in _medals.size():
		_medals[i].position = Vector2(22, y0 + step * i + (step - d) * 0.5)
		_medals[i].size = Vector2(d, d)
	_rail.position = Vector2(22 + d * 0.5 - 4, y0 + step * 0.5)
	_rail.size = Vector2(8, step * (_medals.size() - 1))
	_hero_scale = 4.0 if room > 400.0 else 3.0      # 점 크기가 고르도록 정수 배만 쓴다
	_hero_y = TOP + room * 0.5 - 4.0


func _open_settings() -> void:
	if _settings:
		return
	_settings = Control.new()
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(_settings)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.09, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.add_child(center)
	var p := UiKit.panel(34)
	p.custom_minimum_size.x = 540
	center.add_child(p)
	var v := UiKit.vbox(22)
	p.add_child(v)
	v.add_child(UiKit.label("설정", 42))
	v.add_child(UiKit.settings_rows())
	var ok := UiKit.button("닫기")
	ok.pressed.connect(_close_settings)
	v.add_child(ok)


func _close_settings() -> void:
	_settings.queue_free()
	_settings = null


func _process(delta: float) -> void:
	_t += delta
	background.tick(delta)
	_pop = move_toward(_pop, 0.0, delta * 4.0)
	dragon.position = Vector2(HERO_X + sin(_t * 0.7) * 8.0, _hero_y + sin(_t * 1.3) * 10.0 + 24.0 * _pop * _pop).snapped(Vector2(2, 2))
	dragon.scale = Vector2(_hero_scale, _hero_scale)
	Pixel.flap(dragon, sin(_t * 4.0) * 5.0)
	Pixel.flash(dragon, _pop * 0.6 if GameState.hero_open(_shown) else 0.0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_mates[i].position = Vector2(HERO_X + side * 196.0 + sin(_t * 1.1 + i) * 8.0, _hero_y + 176.0 + sin(_t * 1.9 + i * 2.0) * 12.0).snapped(Vector2(2, 2))
		Pixel.flap(_mates[i], sin(_t * 9.0 + i) * 3.0)
