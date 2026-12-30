extends Node
## 메뉴 화면 캡처용 (창 모드).  godot res://tests/menus.tscn -- out=/절대/경로

func _ready() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	GameState.persist = false
	GameState.sfx_volume = 0.0
	GameState.unlocked = 2
	GameState.best = [134070, 0, 0]
	GameState.stars = [2, 0, 0]
	GameState.current_stage = 2
	GameState.hero = "archer"
	var home: Control = (load("res://scenes/home.tscn") as PackedScene).instantiate()
	add_child(home)
	await _snap(out + "/m1_home.png")
	for id: String in ["knight", "mage"]:
		home._show_hero(id)
		await get_tree().create_timer(0.3).timeout
		await _snap(out + "/m1_home_%s.png" % id)
	home._open_settings()
	await _snap(out + "/m2_settings.png")
	home.queue_free()
	var b: Battle = (load("res://scenes/battle.tscn") as PackedScene).instantiate()
	b.auto_run = false
	add_child(b)
	for i in 400:
		b.step(1.0 / 60.0)
	b.pause()
	await _snap(out + "/m3_pause.png")
	b.overlay.show_revive()
	await _snap(out + "/m4_revive.png")
	b.stats.score = 141830
	b.stats.grazes = 142
	b.stats.kills = 144
	b.stats.time = 228
	GameState.stars = [2, 0, 0]
	b.overlay.show_result(true)
	await _snap(out + "/m5_clear.png")
	b.overlay.show_result(false)
	await _snap(out + "/m6_fail.png")
	get_tree().quit()


func _snap(path: String) -> void:
	for i in 4:      # 컨테이너 배치가 끝날 때까지
		await get_tree().process_frame
	RenderingServer.force_draw(false)      # 창이 가려져 있어도 그린다
	get_viewport().get_texture().get_image().save_png(path)
