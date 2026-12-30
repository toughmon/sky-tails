extends Node
## 실제 입력 경로 테스트: 마우스 이벤트 → 터치 변환 → UI/전투.  godot --headless res://tests/e2e.tscn

var _fail := 0


func _ready() -> void:
	GameState.persist = false
	GameState.sfx_volume = 0.0
	GameState.unlocked = 1
	GameState.stars = [1, 0, 0]
	GameState.hero = "knight"
	GameState.current_stage = 1
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print("%s %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		_fail += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## 캔버스 좌표(720 기준)를 창 좌표로 바꿔 실제 마우스 이벤트를 넣는다.
func _mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = get_viewport().get_screen_transform() * at
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = get_viewport().get_screen_transform() * at
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _click(at: Vector2, hold := 0.05) -> void:
	_move(at)
	_mouse(at, true)
	await _wait(hold)
	_mouse(at, false)
	await _frames(2)


func _button(root: Node, text: String) -> Button:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			return b
	return null


func _press(root: Node, text: String) -> void:
	var b := _button(root, text)
	check(b != null, "버튼 있음: " + text)
	if b:
		await _click(b.get_global_rect().get_center())


func _run() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.change_scene_to_file("res://scenes/home.tscn")
	await _wait(0.5)      # 창 크기 조정(Pixel.fit_window)이 끝날 때까지
	print("창 %s, 캔버스 %s" % [DisplayServer.window_get_size(), get_viewport().get_visible_rect().size])
	var medals: Array[HeroMedal] = tree.current_scene._medals
	await _click(medals[2].get_global_rect().get_center())
	check(GameState.hero == "knight" and _button(tree.current_scene, "출격") == null, "잠긴 캐릭터는 미리 보기만 되고 출격할 수 없음")
	await _click(medals[1].get_global_rect().get_center())
	check(GameState.hero == "archer", "초상화 터치 → 엘프 궁수 선택")
	await _press(tree.current_scene, "출격")
	await _frames(6)
	var b := tree.current_scene as Battle
	check(b != null, "출격 → 전투 화면")
	if b == null:
		tree.quit(1)
		return
	check(b.player.hero is ArcherHero, "고른 캐릭터로 전투 시작")
	b.player.invuln = 999.0
	_mouse(Vector2(360, 1000), true)
	_move(Vector2(520, 960))
	await _wait(0.5)
	check(b.player.position.distance_to(Vector2(520, 960 - Battle.FINGER_LIFT)) < 6.0, "마우스 드래그 → 용이 손가락 위로 따라옴 %s" % b.player.position)
	_mouse(Vector2(520, 960), false)
	await _wait(0.5)
	var from := b.player.position
	await _click(Vector2(200, 700))
	await _wait(0.06)
	await _click(Vector2(200, 700))
	check(b.player.formation == Player.Formation.SPREAD, "더블탭 → 확산형")
	await _wait(0.2)
	check(b.player.position.distance_to(from) < 2.0, "더블탭이 용을 옮기지 않음")
	from = b.player.position
	await _click(b.hud._pause.get_global_rect().get_center())
	check(b.paused and b.overlay.visible, "일시정지 버튼")
	var t := b.stats.time
	await _wait(0.3)
	check(is_equal_approx(b.stats.time, t), "정지 중 시간이 멈춤")
	check(b.player.position.distance_to(from) < 2.0, "버튼 터치가 용을 끌지 않음")
	await _press(b, "계속하기")
	await _wait(0.2)
	check(not b.paused and b.stats.time > t, "계속하기")
	b.pause()
	await _frames(3)
	await _press(b, "홈으로")
	await _frames(6)
	check(tree.current_scene.scene_file_path == "res://scenes/home.tscn", "홈으로 복귀")
	print("%d failed" % _fail)
	tree.quit(1 if _fail else 0)
