class_name BattleOverlay
extends CanvasLayer
## 전투 위에 뜨는 창: 일시정지 / 부활 / 결과.

var battle: Battle
var _root: Control


func setup(b: Battle) -> void:
	battle = b
	visible = false


func _open() -> VBoxContainer:
	_clear()
	visible = true
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.09, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := UiKit.panel(34)
	panel.custom_minimum_size.x = 560
	center.add_child(panel)
	var v := UiKit.vbox(18)
	panel.add_child(v)
	return v


func _clear() -> void:
	if _root:
		_root.queue_free()
		_root = null


func close() -> void:
	_clear()
	visible = false


func _go(path: String) -> void:
	get_tree().change_scene_to_file(path)


func show_pause() -> void:
	var v := _open()
	v.add_child(UiKit.label("일시정지", 46))
	v.add_child(UiKit.settings_rows())
	v.add_child(HSeparator.new())
	var go := UiKit.button("계속하기")
	go.pressed.connect(func() -> void:
		close()
		battle.resume())
	v.add_child(go)
	var row := UiKit.hbox(14)
	v.add_child(row)
	var again := UiKit.button("다시 시작", false, 26)
	again.pressed.connect(_go.bind("res://scenes/battle.tscn"))
	var home := UiKit.button("홈으로", false, 26)
	home.pressed.connect(_go.bind("res://scenes/home.tscn"))
	for b: Button in [again, home]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)


func show_revive() -> void:
	var v := _open()
	v.add_child(UiKit.label(battle.player.hero.info.fell, 42))
	v.add_child(UiKit.label("그 자리에서 한 번 부활할 수 있습니다", 24, UiKit.MUTED))
	var yes := UiKit.button("부활하기")
	yes.pressed.connect(func() -> void:
		close()
		battle.revive())
	v.add_child(yes)
	var no := UiKit.button("포기", false, 26)
	no.pressed.connect(battle.give_up)
	v.add_child(no)


func show_result(cleared: bool) -> void:
	var s := battle.stats
	var flags := s.star_flags() if cleared else ([false, false, false] as Array[bool])
	var stars := flags.count(true)
	var had := GameState.open_heroes()
	var is_best := GameState.record(battle.stage, s.score, stars, cleared)
	var v := _open()
	v.add_child(UiKit.label("스테이지 클리어" if cleared else "도전 실패", 46, UiKit.GOLD_BRIGHT if cleared else UiKit.CREAM))
	v.add_child(UiKit.label("%d. %s" % [battle.stage, StageData.TITLE[battle.stage - 1]], 24, UiKit.MUTED))
	if cleared:
		var row := UiKit.hbox(20)
		var why := ["클리어", "피격 2회 이하", "그레이즈 100"]
		for i in 3:
			var col := UiKit.vbox(4)
			var ic := UiKit.icon(preload("res://assets/fx/star.png"), 76)
			ic.custom_minimum_size.x = 140
			ic.modulate = Color.WHITE if flags[i] else Color(0.15, 0.18, 0.28)
			col.add_child(ic)
			col.add_child(UiKit.label(why[i], 19, UiKit.CREAM if flags[i] else UiKit.MUTED))
			row.add_child(col)
		v.add_child(row)
	v.add_child(UiKit.label(UiKit.comma(s.score), 60))
	v.add_child(UiKit.label("최고 기록!" if is_best else "최고 %s" % UiKit.comma(GameState.best[battle.stage - 1]), 24, UiKit.GOLD_BRIGHT if is_best else UiKit.MUTED))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for pair: Array in [["처치", str(s.kills)], ["최대 배율", "x%d" % s.max_multiplier], ["그레이즈", str(s.grazes)], ["궁극기", "%d회" % s.breaths],
			["피격", "%d회" % s.hits_taken], ["시간", "%d:%02d" % [int(s.time) / 60, int(s.time) % 60]]]:
		var a := UiKit.label(pair[0], 22, UiKit.MUTED)
		var b := UiKit.label(pair[1], 24)
		b.custom_minimum_size.x = 90
		grid.add_child(a)
		grid.add_child(b)
	v.add_child(grid)
	for id in GameState.open_heroes():
		if not had.has(id):
			v.add_child(_new_hero(id))
	if cleared and battle.stage < GameState.STAGE_COUNT:
		var next := UiKit.button("다음 스테이지")
		next.pressed.connect(func() -> void:
			GameState.current_stage = battle.stage + 1
			_go("res://scenes/battle.tscn"))
		v.add_child(next)
	var row2 := UiKit.hbox(14)
	var again := UiKit.button("다시 도전", not cleared, 26)
	again.pressed.connect(_go.bind("res://scenes/battle.tscn"))
	var home := UiKit.button("홈으로", false, 26)
	home.pressed.connect(_go.bind("res://scenes/home.tscn"))
	for b: Button in [again, home]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(b)
	v.add_child(row2)


func _new_hero(id: String) -> Control:
	var info: Dictionary = Hero.INFO[id]
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.frame((info.color as Color).lightened(0.35), 18))
	var row := UiKit.hbox(16)
	box.add_child(row)
	row.add_child(UiKit.icon(Hero.face(id), 96))
	var words := UiKit.vbox(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	words.add_child(UiKit.label("새 동료: %s" % info.name, 28, UiKit.GOLD_BRIGHT))
	words.add_child(UiKit.label("홈 화면에서 바꿔 탈 수 있습니다", 19, UiKit.MUTED))
	return box
