class_name Pixel
extends RefCounted
## 픽셀 그림 공통 규칙. 그림의 점 하나는 기준 화면(720 폭)의 2px 이고, 그림은 늘 정수 배로만 키운다.

const SIZE := 2.0


## 그림 한 장짜리 스프라이트. flapping 이면 날갯짓과 피격 번쩍임을 셰이더로 그린다.
static func sprite(tex: Texture2D, flapping := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2(SIZE, SIZE)
	if flapping:
		s.material = flapper()
	return s


static func flapper() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flap.gdshader")
	return m


## 날개 끝을 위아래로 옮길 거리(그림의 점 단위).
static func flap(s: Sprite2D, points: float) -> void:
	(s.material as ShaderMaterial).set_shader_parameter("wave", points)


static func flash(s: Sprite2D, amount: float) -> void:
	(s.material as ShaderMaterial).set_shader_parameter("flash", amount)


## 중심이 at 인 그림을 정수 배로 그린다.
static func draw(on: CanvasItem, tex: Texture2D, at: Vector2, times := 1.0, tint := Color.WHITE) -> void:
	var size := tex.get_size() * SIZE * times
	on.draw_texture_rect(tex, Rect2(at - size * 0.5, size), false, tint)


## 데스크톱 창을 화면에 들어가는 가장 큰 정수 배로 맞춘다. 폭 360 의 배수라야 점 크기가 고르다.
static func fit_window() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile") or OS.has_feature("web"):
		return
	var asked := Vector2i(ProjectSettings.get_setting("display/window/size/window_width_override"), ProjectSettings.get_setting("display/window/size/window_height_override"))
	if DisplayServer.window_get_size() != asked:      # 실행할 때 크기를 직접 지정했다
		return
	var room := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var times := maxi(1, int(room.size.y * 0.92 / 640.0))
	var size := Vector2i(360, 640) * times
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(room.position + (room.size - size) / 2)
