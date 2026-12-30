class_name Hud
extends CanvasLayer
## 전투 HUD. 상단 점수·콤보·일시정지, 하단 체력과 궁극기 게이지.

const FRAME := preload("res://assets/ui/gauge_frame.png")
const FILL := preload("res://assets/ui/gauge_fill.png")
const FILL_CYAN := preload("res://assets/ui/gauge_fill_cyan.png")
const HEART := preload("res://assets/ui/heart.png")
const HEART_EMPTY := preload("res://assets/ui/heart_empty.png")
const PAUSE := preload("res://assets/ui/pause.png")
const COMBO := preload("res://assets/ui/combo.png")
const STAR := preload("res://assets/fx/star.png")
const FLAME := preload("res://assets/ui/flame.png")
const GAUGE_X := 56.0
const GAUGE_WIDTH := 420.0

var battle: Battle
var _canvas: Control
var _pause: Button
var _flash: ColorRect
var _toast_big: Label
var _toast_small: Label
var _toast_left := 0.0
var _toast_total := 1.0
var _warn_left := 0.0
var _warn_name := ""
var _shown_score := 0.0
var _shown_gauge := 0.0
var _boss_ratio := 1.0
var _t := 0.0
var _bar: StyleBoxTexture      # 게이지·보스 체력의 테두리
var _plate: StyleBoxTexture    # 대형 표시판


func setup(b: Battle) -> void:
	battle = b
	_bar = UiKit.skin(FRAME, 12)
	_plate = UiKit.skin(UiKit.SILVER, 20)
	_flash = ColorRect.new()
	_flash.color = Color(0, 0, 0, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)
	_toast_big = UiKit.label("", 60, UiKit.CREAM, 14)
	_toast_small = UiKit.label("", 28, UiKit.GOLD_BRIGHT, 9)
	for l: Label in [_toast_big, _toast_small]:
		l.set_anchors_preset(Control.PRESET_TOP_WIDE)
		l.modulate.a = 0.0
		add_child(l)
	_pause = Button.new()
	_pause.flat = true
	_pause.focus_mode = Control.FOCUS_NONE
	_pause.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause.offset_left = -84.0
	_pause.offset_right = -8.0
	_pause.offset_top = safe_top() + 6.0
	_pause.offset_bottom = safe_top() + 82.0
	_pause.pressed.connect(battle.pause)
	add_child(_pause)


## 노치·상태바를 피해 내려올 높이(캔버스 좌표).
func safe_top() -> float:
	if not OS.has_feature("mobile"):
		return 8.0
	var win := DisplayServer.window_get_size()
	return maxf(8.0, DisplayServer.get_display_safe_area().position.y * 720.0 / maxf(win.x, 1.0))


func gauge_rect() -> Rect2:
	var h := battle.bounds.size.y
	return Rect2(4, h - 104, GAUGE_X + GAUGE_WIDTH + 14, 100)


func flash(c: Color) -> void:
	_flash.color = c


func toast(big: String, small := "", hot := false) -> void:
	_toast_big.text = big
	_toast_small.text = small
	_toast_big.add_theme_color_override("font_color", Color(1.0, 0.55, 0.9) if hot else UiKit.CREAM)
	_toast_total = 1.9
	_toast_left = _toast_total


func warning(boss_name: String) -> void:
	_warn_name = boss_name
	_warn_left = 2.8
	_boss_ratio = 0.0


## 전투의 step() 이 부른다. 일시정지하면 HUD 도 함께 멈춘다.
func tick(delta: float) -> void:
	_t += delta
	_flash.color.a = move_toward(_flash.color.a, 0.0, delta * 1.1)
	_shown_score = lerpf(_shown_score, battle.stats.score, 1.0 - exp(-14.0 * delta))
	if absf(_shown_score - battle.stats.score) < 1.0:
		_shown_score = battle.stats.score
	var want := battle.stats.gauge / BattleStats.GAUGE_MAX
	if battle.player.is_breathing():
		want = battle.player.breath_left / Player.BREATH_TIME
	_shown_gauge = lerpf(_shown_gauge, want, 1.0 - exp(-12.0 * delta))
	_warn_left = maxf(0.0, _warn_left - delta)
	if battle.boss and is_instance_valid(battle.boss):
		_boss_ratio = lerpf(_boss_ratio, battle.boss.call("bar_ratio"), 1.0 - exp(-8.0 * delta))
	_toast_left = maxf(0.0, _toast_left - delta)
	var k := _toast_total - _toast_left
	var a := clampf(k / 0.18, 0.0, 1.0) * clampf(_toast_left / 0.4, 0.0, 1.0)
	var y := battle.bounds.size.y * 0.30
	_toast_big.position = Vector2((1.0 - clampf(k / 0.18, 0.0, 1.0)) * 60.0, y)
	_toast_small.position = Vector2(0, y + 86.0)
	_toast_big.modulate.a = a
	_toast_small.modulate.a = a
	_canvas.queue_redraw()


func _text(at: Vector2, s: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var font := UiKit.font(size)
	size = UiKit.snap(size)
	_canvas.draw_string_outline(font, at, s, align, width, size, 8 if size > 20 else 4, Color(0.04, 0.06, 0.12, color.a))
	_canvas.draw_string(font, at, s, align, width, size, color)


func _draw_hud() -> void:
	var s := battle.stats
	var p := battle.player
	var h := battle.bounds.size.y
	var top := safe_top()
	# 점수
	Pixel.draw(_canvas, STAR, Vector2(34, top + 34))
	_text(Vector2(60, top + 48), UiKit.comma(int(_shown_score)), 36, UiKit.CREAM)
	# 콤보: 배율과 남은 시간
	var m := s.multiplier()
	if s.chain > 0:
		Pixel.draw(_canvas, COMBO, Vector2(332, top + 34))
		_text(Vector2(372, top + 48), "x%d" % m, 36, UiKit.CREAM.lerp(Color(1.0, 0.62, 0.2), (m - 1) / 4.0))
		_canvas.draw_rect(Rect2(302, top + 66, 116, 10), Color(0.04, 0.06, 0.12, 0.8))
		_canvas.draw_rect(Rect2(304, top + 68, snappedf(112 * s.combo_left / BattleStats.COMBO_WINDOW, 2.0), 6), Color(1.0, 0.62, 0.2))
	Pixel.draw(_canvas, PAUSE, _pause.position + _pause.size * 0.5)
	_draw_boss(top)
	# 체력
	for i in Player.MAX_HP:
		Pixel.draw(_canvas, HEART if i < p.hp else HEART_EMPTY, Vector2(36 + i * 50, h - 124))
	_draw_gauge(h)
	_draw_formation(Vector2(650, h - 78))
	if _warn_left > 0.0:
		_draw_warning(h)


func _draw_boss(top: float) -> void:
	var b := battle.boss
	if b == null or not is_instance_valid(b):
		return
	var y := top + 114.0
	_text(Vector2(60, y - 8), b.get("NAME") if b.get("NAME") else "", 23, Color(1.0, 0.82, 0.92), HORIZONTAL_ALIGNMENT_CENTER, 600)
	_canvas.draw_style_box(_bar, Rect2(54, y, 612, 28))
	var w := snappedf(596 * _boss_ratio, 2.0)
	_canvas.draw_rect(Rect2(62, y + 8, w, 12), Color(0.86, 0.10, 0.50))
	_canvas.draw_rect(Rect2(62, y + 8, w, 4), Color(1.0, 0.45, 0.75))
	if b is SkyWhale:
		for i in 3:
			var on := i >= (b as SkyWhale).phase - 1
			_canvas.draw_rect(Rect2(326 + i * 26, y + 34, 16, 16), Color(0.04, 0.05, 0.10))
			_canvas.draw_rect(Rect2(328 + i * 26, y + 36, 12, 12), Color(0.95, 0.25, 0.7) if on else Color(0.22, 0.23, 0.32))


func _draw_gauge(h: float) -> void:
	var y := h - 86.0
	var name_of: String = battle.player.hero.info.ult
	var casting := battle.player.is_breathing()
	var full := _shown_gauge > 0.985 or casting
	Pixel.draw(_canvas, FLAME, Vector2(32, y + 14))
	if full and fmod(_t, 0.3) < 0.15:
		_canvas.draw_rect(Rect2(GAUGE_X - 4, y - 4, GAUGE_WIDTH + 8, 48), Color(1.0, 0.85, 0.35))
	_canvas.draw_style_box(_bar, Rect2(GAUGE_X, y, GAUGE_WIDTH, 40))
	var fill := FILL_CYAN if casting else FILL
	var left := snappedf((GAUGE_WIDTH - 16.0) * clampf(_shown_gauge, 0.0, 1.0), 2.0)
	var x := GAUGE_X + 8.0
	while left > 0.0:
		var w := minf(left, fill.get_width())
		_canvas.draw_texture_rect_region(fill, Rect2(x, y + 8, w, 24), Rect2(0, 0, w, 24))
		x += w
		left -= w
	_text(Vector2(GAUGE_X + 4, h - 20), name_of, 20, Color(1.0, 0.72, 0.30))
	_text(Vector2(GAUGE_X, h - 20), "%d%%" % roundi(_shown_gauge * 100.0), 20, UiKit.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, GAUGE_WIDTH - 4)
	if not GameState.auto_breath and battle.stats.gauge >= BattleStats.GAUGE_MAX:
		_text(Vector2(180, y - 14 + 2.0 * sin(_t * 8.0)), "터치해서 %s!" % name_of, 24, Color(1.0, 0.85, 0.4))


## 우하단 대형 표시: 점 배치가 실제 대형과 같고, 아래 막대는 전환 무적 재충전.
func _draw_formation(c: Vector2) -> void:
	var p := battle.player
	_canvas.draw_style_box(_plate, Rect2(c - Vector2(50, 54), Vector2(100, 88)))
	var off: Vector2 = [Vector2(12, -10), Vector2(26, 0), Vector2(14, 16)][p.formation]
	var o := c + Vector2(0, -14)
	_canvas.draw_rect(Rect2(o - Vector2(8, 8), Vector2(16, 16)), p.hero.info.color)
	for side: float in [-1.0, 1.0]:
		_canvas.draw_rect(Rect2(o + off * Vector2(side, 1) - Vector2(4, 4), Vector2(8, 8)), UiKit.CREAM)
	var ready := 1.0 - p.switch_cooldown / Player.SWITCH_COOLDOWN
	_canvas.draw_rect(Rect2(c + Vector2(-32, 14), Vector2(64, 6)), Color(0.16, 0.20, 0.32))
	_canvas.draw_rect(Rect2(c + Vector2(-32, 14), Vector2(snappedf(64 * ready, 2.0), 6)), Color(0.45, 0.95, 1.0) if ready >= 1.0 else UiKit.GOLD_BRIGHT)
	_text(c + Vector2(-60, 58), Player.FORMATION_NAME[p.formation], 20, UiKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 120)


func _draw_warning(h: float) -> void:
	var a := clampf(_warn_left / 0.4, 0.0, 1.0) * clampf((2.8 - _warn_left) / 0.2, 0.0, 1.0)
	var y := h * 0.36
	_canvas.draw_rect(Rect2(0, y - 70, 720, 150), Color(0.25, 0.0, 0.08, 0.62 * a))
	for yy: float in [y - 70, y + 74]:
		_canvas.draw_rect(Rect2(0, yy, 720, 6), Color(0.95, 0.2, 0.45, a))
	var blink := 0.65 + 0.35 * sin(_t * 14.0)
	_text(Vector2(0, y), "WARNING", 62, Color(1.0, 0.35, 0.5, a * blink), HORIZONTAL_ALIGNMENT_CENTER, 720)
	_text(Vector2(0, y + 50), _warn_name, 34, Color(1.0, 0.93, 0.85, a), HORIZONTAL_ALIGNMENT_CENTER, 720)
