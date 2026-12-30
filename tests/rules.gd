extends Node
## 규칙·입력 단위 테스트.  godot --headless res://tests/rules.tscn   (실패가 있으면 종료 코드 1)

const DT := 1.0 / 60.0
var _fail := 0
var _count := 0
var b: Battle


func _ready() -> void:
	GameState.persist = false
	GameState.sfx_volume = 0.0
	GameState.current_stage = 1
	for t in ["combo", "graze_charges_once", "breath_auto", "breath_manual", "hit_lowers_power", "shield", "switch_guard", "double_tap",
			"tap_does_not_move", "drag_floats_above_finger", "revive_once", "items", "bomb", "whale_phases", "phoenix_warns", "resize", "unlock",
			"hero_attacks", "hero_ults", "hero_vs_whale", "archer_homes", "druid_pierces", "spirits_outlast_guard", "hero_unlock", "hero_saved",
			"stage_tables", "small_foes", "balloon_pops", "ice_bullets", "time_stop", "magma_bomb", "hazard_warns", "hazard_gaps", "bosses_fall", "boss_phases",
			"elite_waits", "bomb_vs_boss"]:
		GameState.auto_breath = true
		GameState.hero = "knight"
		b = (load("res://scenes/battle.tscn") as PackedScene).instantiate()
		b.auto_run = false
		add_child(b)
		b.director.finished = true      # 웨이브가 테스트에 끼어들지 않게
		b.rng.seed = 1
		var before := _fail
		call("_t_" + t)
		print("%s %s" % ["ok  " if _fail == before else "FAIL", t])
		b.free()
	print("%d checks, %d failed" % [_count, _fail])
	get_tree().quit(1 if _fail else 0)


func check(cond: bool, what: String) -> void:
	_count += 1
	if not cond:
		_fail += 1
		print("   x ", what)


func run(seconds: float) -> void:
	for i in int(round(seconds / DT)):
		b.step(DT)


func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	b._unhandled_input(e)


func drag(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = at
	b._unhandled_input(e)


func still_bullet(offset: Vector2) -> void:
	b.bullets.fire(b.player.position + offset, Vector2(0, 0.001))


func _t_combo() -> void:
	var s := b.stats
	for i in 4:
		s.add_kill(100)
	check(s.multiplier() == 2, "4연속 처치면 x2")
	check(s.score == 500, "네 번째 처치부터 배율 적용: %d" % s.score)
	s.tick(1.9)
	s.add_graze(true)
	s.tick(1.9)
	check(s.multiplier() == 2, "그레이즈가 콤보 시간을 연장")
	s.tick(0.2)
	check(s.multiplier() == 1, "2초 지나면 콤보 종료")
	for i in 60:
		s.add_kill(1)
	check(s.multiplier() == 5, "최대 x5")


func _t_graze_charges_once() -> void:
	still_bullet(Vector2(45, 0))
	run(0.5)
	check(b.stats.grazes == 1, "탄 하나는 한 번만 그레이즈: %d" % b.stats.grazes)
	check(is_equal_approx(b.stats.gauge, BattleStats.GRAZE_GAIN), "게이지 충전")
	check(b.player.hp == 3, "스친 것은 피격이 아님")
	still_bullet(Vector2(110, 0))
	run(0.2)
	check(b.stats.grazes == 1, "멀리 있는 탄은 그레이즈 아님")


func _t_breath_auto() -> void:
	b.stats.gauge = 99.0
	for i in 20:
		b.bullets.fire(Vector2(100 + i * 20, 300), Vector2(0, 1))
	still_bullet(Vector2(45, 0))
	run(DT)
	check(b.player.is_breathing(), "게이지가 차면 자동 발동")
	check(b.bullets.live.is_empty(), "화면 마법탄이 모두 사라짐")
	check(b.items.live.size() >= 20, "사라진 탄이 별이 됨: %d" % b.items.live.size())
	still_bullet(Vector2.ZERO)
	run(0.3)
	check(b.player.hp == 3, "브레스 중 무적")
	var e := b.spawn({"kind": "beetle", "x": b.player.position.x, "y": 300.0})
	run(1.0)
	check(e == null or not is_instance_valid(e) or e.dead, "빔이 전방 적을 태움")
	run(1.8)
	check(not b.player.is_breathing(), "3초 뒤 종료")
	check(b.stats.breaths == 1 and b.stats.gauge < 100.0, "게이지 소모")


func _t_breath_manual() -> void:
	GameState.auto_breath = false
	b.stats.gauge = 99.0
	still_bullet(Vector2(45, 0))
	run(0.1)
	check(not b.player.is_breathing(), "수동이면 자동 발동 안 함")
	touch(b.hud.gauge_rect().get_center(), true)
	check(b.player.is_breathing(), "게이지를 터치하면 발동")


func _t_hit_lowers_power() -> void:
	b.player.power = 3
	still_bullet(Vector2.ZERO)
	run(DT)
	check(b.player.hp == 2 and b.player.power == 2, "피격: 체력 -1, 파워 -1")
	still_bullet(Vector2.ZERO)
	run(0.5)
	check(b.player.hp == 2, "피격 직후 짧은 무적")


func _t_shield() -> void:
	b._on_item("s", Vector2.ZERO)
	still_bullet(Vector2.ZERO)
	run(DT)
	check(b.player.hp == 3 and not b.player.shielded, "방벽이 한 번 막고 사라짐")
	check(b.stats.hits_taken == 0, "피격으로 세지 않음")


func _t_switch_guard() -> void:
	b.switch_formation()
	check(b.player.formation == Player.Formation.SPREAD, "집중 → 확산")
	still_bullet(Vector2.ZERO)
	run(0.4)
	check(b.player.hp == 3, "전환 0.5초 무적")
	b.bullets.live.clear()
	run(0.2)
	b.switch_formation()
	check(b.player.formation == Player.Formation.HOMING, "확산 → 유도 (재충전 중에도 대형은 바뀜)")
	still_bullet(Vector2.ZERO)
	run(DT)
	check(b.player.hp == 2, "연타로는 무적이 이어지지 않음")


func _t_double_tap() -> void:
	var at := Vector2(200, 900)
	for i in 2:
		touch(at, true)
		run(0.06)
		touch(at, false)
		run(0.08)
	check(b.player.formation == Player.Formation.SPREAD, "두 번 톡톡 → 전환")
	run(0.6)
	touch(at, true)
	run(0.06)
	touch(at, false)
	run(0.5)
	touch(at, true)
	check(b.player.formation == Player.Formation.SPREAD, "느린 두 번은 전환 아님")


func _t_tap_does_not_move() -> void:
	var from := b.player.position
	touch(Vector2(100, 500), true)
	run(0.08)
	touch(Vector2(100, 500), false)
	run(0.3)
	check(b.player.position.distance_to(from) < 1.0, "톡 치기만으로는 안 움직임")


func _t_drag_floats_above_finger() -> void:
	touch(Vector2(360, 950), true)
	drag(Vector2(500, 900))
	run(0.6)
	check(b.player.position.distance_to(Vector2(500, 900 - Battle.FINGER_LIFT)) < 3.0, "손가락 위에 떠서 따라옴 %s" % b.player.position)
	drag(Vector2(-300, 5000))
	run(0.6)
	check(b._player_area().grow(0.5).has_point(b.player.position), "화면 밖으로 나가지 않음")


func _t_revive_once() -> void:
	for round_no in 2:
		b.player.hp = 1
		b.player.invuln = 0.0
		still_bullet(Vector2.ZERO)
		run(2.0)
		if round_no == 0:
			check(b.state == Battle.State.REVIVE, "첫 죽음은 부활 제안")
			b.revive()
			check(b.player.alive and b.player.hp == 3, "부활하면 체력 회복")
			run(0.1)
	check(b.state == Battle.State.FAILED, "두 번째 죽음은 실패")


func _t_items() -> void:
	for i in 5:
		b._on_item("p", Vector2.ZERO)
	check(b.player.power == Player.MAX_POWER, "파워 상한 %d" % b.player.power)
	run(0.5)
	check(b.shots.live.any(func(s: PlayerShots.Shot) -> bool: return s.kind == PlayerShots.Kind.PIERCE), "최대 파워에서 관통탄")
	b.player.hp = 1
	b._on_item("h", Vector2.ZERO)
	check(b.player.hp == 2, "회복")


func _t_bomb() -> void:
	var e := b.spawn({"kind": "gargoyle", "x": 100.0, "y": 300.0})
	b.spawn({"kind": "harpy", "x": 500.0, "y": 300.0})
	b.bullets.ring(Vector2(360, 400), 20, 1.0)
	b.foes.map(func(x: Enemy) -> void: x.vulnerable = true)
	b._on_item("b", Vector2.ZERO)
	check(b.bullets.live.is_empty() and e.dead, "폭탄: 탄 제거 + 잡몹 처치")
	run(DT)
	check(b.foes.is_empty(), "처치된 적 정리")


func _t_whale_phases() -> void:
	var w: SkyWhale = b.spawn({"kind": "sky_whale"})
	b.player.invuln = 999.0
	run(5.0)
	check(w.phase == 1, "1페이즈로 시작")
	for i in 3:      # 모든 포탑이 아래에서 올라오는 탄에 실제로 맞는지
		for k in 3:
			w.turret_hp[k] = 100.0 if k == i else 0.0
		w.hp = 100.0
		var x := w._at(SkyWhale.TURRETS[i]).x
		var reached := false
		for y in range(1000, -100, -12):
			if w.receive(Vector2(x, y), 11.0, 1.0):
				reached = w.turret_hp[i] < 100.0
				break
		check(reached, "포탑 %d 이 몸통에 가리지 않음" % i)
	w._damage_turret(2, 500.0)
	check(w.phase == 2 and w.is_invincible(), "포탑 전멸 → 2페이즈, 변신 중 무적")
	run(2.0)
	w._damage_crystal(999999.0)
	check(w.phase == 3, "크리스탈 파손 → 3페이즈")
	run(2.0)
	w._damage_crystal(999999.0)
	run(3.0)
	check(b.boss == null and b.foes.is_empty(), "격파")


func _t_phoenix_warns() -> void:
	b.player.position = Vector2(360, 900)
	b.player.target = b.player.position
	var e: Phoenix = b.spawn({"kind": "phoenix", "x": 360.0, "y": -90.0})
	e.hp = 1e9
	var aimed_for := 0.0
	while is_instance_valid(e) and not e.gone and aimed_for < 5.0:
		if e._step == Phoenix.Step.AIM:
			aimed_for += DT
			if e._timer < 0.3:
				b.player.target = Vector2(560, 900)
		b.step(DT)
		if b.foes.is_empty():
			break
	check(aimed_for > 0.7, "돌진 전 경고 %.2f초" % aimed_for)
	check(b.player.hp == 3, "목표 고정 뒤 비키면 피할 수 있음")


func _t_resize() -> void:
	b.bounds.size = Vector2(720, 1600)
	b.background.setup(1, b.bounds.size)
	touch(Vector2(360, 1500), true)
	drag(Vector2(360, 1550))
	run(0.6)
	check(b.player.position.y > 1300.0, "긴 화면에서도 아래까지 이동")


func _t_unlock() -> void:
	var keep := [GameState.unlocked, GameState.best.duplicate(), GameState.stars.duplicate()]
	GameState.unlocked = 1
	GameState.best = [0, 0, 0]
	GameState.record(1, 500, 2, false)
	check(GameState.unlocked == 1 and GameState.best[0] == 500, "실패하면 해금 없이 점수만")
	GameState.record(1, 300, 2, true)
	check(GameState.unlocked == 2 and GameState.best[0] == 500 and GameState.stars[0] == 2, "클리어하면 다음 스테이지 해금")
	GameState.unlocked = keep[0]
	GameState.best.assign(keep[1])
	GameState.stars.assign(keep[2])


# --- 캐릭터 -----------------------------------------------------------------
## 같은 테스트 안에서 캐릭터를 바꿔 새 전투를 연다.
func swap(hero_id: String) -> void:
	GameState.hero = hero_id
	b.free()
	b = (load("res://scenes/battle.tscn") as PackedScene).instantiate()
	b.auto_run = false
	add_child(b)
	b.director.finished = true
	b.rng.seed = 1


func dummy(at: Vector2, hp := 1e6) -> Enemy:
	var e := b.spawn({"kind": "beetle", "x": at.x, "y": at.y})
	e.set_script(preload("res://tests/dummy.gd"))
	e.battle = b
	e.position = at
	e.hp = hp
	e.max_hp = hp
	e.radius = 62.0      # 보스 약점 크기
	e.vulnerable = true
	return e


func _t_hero_attacks() -> void:
	for id in Hero.IDS:
		var last := 0.0
		for lv in range(1, Player.MAX_POWER + 1):
			swap(id)
			b.player.power = lv
			var e := dummy(b.player.position + Vector2(0, -500))
			run(4.0)
			var dps := (1e6 - e.hp) / 4.0
			check(dps > last * 1.05 and dps > 80.0, "%s 파워 %d 의 화력이 이전 단계보다 높음: %.0f" % [id, lv, dps])
			last = dps


func _t_hero_ults() -> void:
	for id in Hero.IDS:
		swap(id)
		var e := dummy(b.player.position + Vector2(0, -500))
		b.stats.gauge = 100.0
		for i in 10:
			b.bullets.fire(Vector2(100 + i * 40, 300), Vector2(0, 1))
		check(b.fire_breath(), id + " 발동")
		check(b.bullets.live.is_empty(), id + " 화면 탄 소거")
		still_bullet(Vector2.ZERO)
		run(0.5)
		check(b.player.hp == 3, id + " 발동 중 무적")
		run(8.0)
		check(1e6 - e.hp > 2000.0, "%s 궁극기 피해 %.0f" % [id, 1e6 - e.hp])
		check(not b.player.is_breathing(), id + " 종료")


func _t_hero_vs_whale() -> void:
	for id in Hero.IDS:
		swap(id)
		var w: SkyWhale = b.spawn({"kind": "sky_whale"})
		b.player.invuln = 999.0
		b.player.power = 2
		for i in 60 * 60:
			b.player.target = Vector2(w.aim_point().x, 950)
			b.bullets.live.clear()
			b.step(DT)
			if w.phase == 2:
				break
		check(w.phase == 2, id + " 기본 공격만으로 포탑 3기를 부숨")


func _t_archer_homes() -> void:
	for id: String in ["archer", "knight"]:
		swap(id)
		b.player.position = Vector2(620, 950)
		b.player.target = b.player.position
		var e := dummy(Vector2(140, 420))
		run(2.0)
		check((e.hp < 1e6) == (id == "archer"), "비스듬한 적: 궁수 화살만 쫓아가 맞힘 (%s)" % id)


func _t_druid_pierces() -> void:
	for lv in [3, 4]:
		swap("druid")
		b.player.power = lv
		b.player.formation = Player.Formation.HOMING
		b.player._mate_cd = 999.0
		var p := b.player.position
		dummy(p + Vector2(0, -300))
		var back := dummy(p + Vector2(0, -430))
		run(0.95)
		var hurt := 1e6 - back.hp
		check((hurt > 0.0) == (lv == 4), "잎날은 최대 파워에서만 앞의 적을 관통: 파워 %d, 뒤쪽 피해 %.0f" % [lv, hurt])


func _t_spirits_outlast_guard() -> void:
	swap("druid")
	b.stats.gauge = 100.0
	b.fire_breath()
	run(4.0)
	check(not b.player.is_breathing() and (b.ultimate as SpiritUltimate).left > 3.0, "무적이 끝나도 정령은 남음")
	b.player.invuln = 0.0
	b.player.shielded = false
	still_bullet(Vector2.ZERO)
	run(DT)
	check(b.player.hp == 2, "정령만 남은 동안에는 피격됨")
	run(4.5)
	check((b.ultimate as SpiritUltimate).left <= 0.0, "8초 뒤 정령이 떠남")


func _t_hero_unlock() -> void:
	var keep := [GameState.unlocked, GameState.best.duplicate(), GameState.stars.duplicate()]
	GameState.stars = [0, 0, 0]
	check(GameState.open_heroes() == (["knight"] as Array[String]), "처음에는 하늘 기사만")
	GameState.record(1, 10, 0, false)
	check(not GameState.hero_open("archer"), "실패로는 합류하지 않음")
	GameState.record(1, 10, 1, true)
	check(GameState.hero_open("archer") and not GameState.hero_open("mage"), "1스테이지 클리어 → 엘프 궁수")
	GameState.record(2, 10, 1, true)
	GameState.record(3, 10, 1, true)
	check(GameState.open_heroes().size() == 4, "3스테이지까지 클리어하면 모두 합류")
	check(not GameState.hero_open("nobody"), "없는 캐릭터는 열리지 않음")
	GameState.unlocked = keep[0]
	GameState.best.assign(keep[1])
	GameState.stars.assign(keep[2])


## 실제 세이브는 건드리지 않고 따로 만든 파일로 저장·불러오기를 확인한다.
func _t_hero_saved() -> void:
	var keep := [GameState.unlocked, GameState.best.duplicate(), GameState.stars.duplicate(), GameState.current_stage, GameState.sfx_volume, GameState.shake]
	GameState.save_path = "user://test_save.cfg"
	GameState.persist = true
	GameState.stars = [2, 0, 0]
	GameState.hero = "archer"
	GameState.save()
	GameState.hero = "knight"
	GameState.load_save()
	check(GameState.hero == "archer", "고른 캐릭터가 저장됨")
	GameState.stars = [0, 0, 0]
	GameState.save()
	GameState.load_save()
	check(GameState.hero == "knight", "합류하지 않은 캐릭터가 저장돼 있으면 기사로 되돌림")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	GameState.save_path = "user://save.cfg"
	GameState.persist = false
	GameState.unlocked = keep[0]
	GameState.best.assign(keep[1])
	GameState.stars.assign(keep[2])
	GameState.current_stage = keep[3]
	GameState.sfx_volume = keep[4]
	GameState.shake = keep[5]


# --- 새 적과 보스 -------------------------------------------------------------
const NEW_BOSSES := ["gargoyle_king", "storm_harpy", "lava_beetle", "rune_golem", "fire_dragon", "clock_golem"]


## 전투를 원하는 스테이지로 새로 연다.
func open_stage(stage: int) -> void:
	GameState.current_stage = stage
	swap("knight")
	GameState.current_stage = 1


func _t_stage_tables() -> void:
	var seen := {}
	for stage in [1, 2, 3]:
		open_stage(stage)
		var steps := StageData.build(stage)
		var kinds := steps.map(func(s: Dictionary) -> String: return s.type)
		check(kinds.size() == 10 and kinds[5] == "midboss" and kinds[9] == "boss", "%d스테이지: 웨이브 5 → 중간보스 → 웨이브 3 → 보스" % stage)
		check(Director.new(b, stage).wave_total == 8, "정예도 웨이브로 센다")
		for s in steps:
			for e: Dictionary in s.get("spawns", [s]):
				if not seen.has(e.kind):
					var foe := b.spawn({"kind": e.kind})
					check(foe != null and foe is Boss == (s.type != "wave"), "출현표의 적이 실제로 있음: %s" % e.kind)
				seen[e.kind] = true
	for kind: String in NEW_BOSSES + ["goblin", "ice_spirit", "balloon"]:
		check(seen.has(kind), "스테이지에 배치됨: " + kind)


func _t_small_foes() -> void:
	b.player.position = Vector2(60, 1050)
	b.player.target = b.player.position
	b.player.invuln = 999.0
	var g := b.spawn({"kind": "goblin", "x": 0.0})
	g.hp = 1e9
	var peak := 0
	for i in 60 * 6:
		b.step(DT)
		peak = maxi(peak, b.bullets.live.size())
	check(peak >= 3, "고블린이 지나가며 돌을 떨어뜨림: %d" % peak)
	check(b.foes.is_empty(), "반대편으로 빠져나가면 정리됨")
	var ice := b.spawn({"kind": "ice_spirit", "x": 400.0})
	ice.hp = 1e9
	run(24.0)
	check(b.foes.is_empty(), "얼음 정령은 오래 버티면 물러남 (웨이브가 막히지 않음)")
	b.spawn({"kind": "balloon", "x": 600.0}).hp = 1e9
	run(20.0)
	check(b.foes.is_empty() and b.bullets.live.is_empty(), "풍선은 놓치면 터지지 않고 지나감")


func _t_balloon_pops() -> void:
	b.player.power = 1
	var e := b.spawn({"kind": "balloon", "x": 360.0, "y": 300.0})
	e.hurt(9999.0)
	check(b.bullets.live.size() == 10, "처치하면 탄을 뿌림: %d" % b.bullets.live.size())
	b.bullets.live.clear()
	b.player.breath_left = 1.0
	b.spawn({"kind": "balloon", "x": 360.0, "y": 300.0}).hurt(9999.0)
	check(b.bullets.live.is_empty(), "궁극기 중에는 뿌리지 않음")


func _t_ice_bullets() -> void:
	b.player.invuln = 999.0
	b.bullets.ice_ring(Vector2(360, 300), 8, 250.0, 0.5, 0.5, 300.0)
	run(0.7)
	var held := b.bullets.live.map(func(x: EnemyBullets.Bullet) -> Vector2: return x.pos)
	run(0.2)
	check(held == b.bullets.live.map(func(x: EnemyBullets.Bullet) -> Vector2: return x.pos), "퍼지다가 얼어붙음")
	run(1.0)
	check(b.bullets.live.all(func(x: EnemyBullets.Bullet) -> bool: return x.vel.angle_to(x.pos.direction_to(b.player.position)) < 0.05), "녹으면 플레이어를 향함")


func _t_time_stop() -> void:
	b.bullets.fire(Vector2(100, 300), Vector2(0, 100))
	b.bullets.time_stop = 1.0
	run(0.9)
	check(b.bullets.live[0].pos == Vector2(100, 300), "시간 정지 중에는 탄이 멈춤")
	still_bullet(Vector2.ZERO)
	run(DT)
	check(b.player.hp == 2, "멈춘 탄도 닿으면 다침")
	run(0.5)
	check(b.bullets.live[0].pos.y > 330.0, "시간이 다시 흐름")
	b.bullets.time_stop = 5.0
	b.bullets.take_all()
	check(b.bullets.time_stop == 0.0, "탄을 지우면 시간 정지도 풀림")


func _t_magma_bomb() -> void:
	b.bullets.bomb(Vector2(360, 300), Vector2(0, 100), 0.5, 8)
	run(0.4)
	check(b.bullets.live.size() == 1, "터지기 전에는 한 발")
	run(0.2)
	check(b.bullets.live.size() == 8, "시간이 지나면 여덟 갈래로 터짐: %d" % b.bullets.live.size())


func _t_hazard_warns() -> void:
	var x := b.player.position.x
	b.hazards.strike(Vector2(x, 0), Vector2(x, 1280), 50.0, 0.1, 0.4)
	run(0.65)
	check(b.player.hp == 3, "예고는 아무리 짧게 줘도 0.7초 이상")
	run(0.2)
	check(b.player.hp == 2, "예고가 끝나면 맞음")
	run(1.0)
	check(b.hazards.strikes.is_empty(), "끝난 공격은 사라짐")
	b.player.invuln = 0.0
	b.hazards.strike(Vector2(x, 0), Vector2(x, 1280), 50.0, 0.9, 0.4)
	b.player.target = b.player.position + Vector2(60, 0)
	run(1.6)
	check(b.player.hp == 2, "옆으로 비키면 피함")


## 가장 어려운 스테이지에서도 줄지은 공격 사이에 피할 자리가 있는지 본다.
func _t_hazard_gaps() -> void:
	for kind: String in ["storm_harpy", "clock_golem", "fire_dragon", "rune_golem"]:
		open_stage(3)
		b.player.invuln = 999.0
		var e: Boss = b.spawn({"kind": kind})
		if e.grand:
			e.phase = 3
		e.max_hp *= 1000.0      # 분노 상태의 공격까지 나오게 한다
		e.hp = e.max_hp * 0.4
		var worst := INF
		var struck := false
		for i in 60 * 30:
			b.step(DT)
			if not b.hazards.strikes.any(func(s: Hazards.Strike) -> bool: return s.striking()):
				continue
			struck = true
			var widest := 0.0
			var free := 0.0
			for x in range(46, 675, 4):
				free = 0.0 if b.hazards.hits(Vector2(x, 950), Player.CORE_RADIUS) else free + 4.0
				widest = maxf(widest, free)
			worst = minf(worst, widest)
		check(struck and worst > 90.0, "%s 의 공격 사이에 피할 폭이 남음: %.0fpx" % [kind, worst])


func _t_bosses_fall() -> void:
	for id in Hero.IDS:
		for kind: String in NEW_BOSSES:
			swap(id)
			var e: Boss = b.spawn({"kind": kind})
			b.player.power = 2
			var t := 0.0
			while b.boss == e and t < 150.0:
				b.player.invuln = 999.0
				b.player.target = Vector2(e.aim_point().x, 980)
				b.bullets.live.clear()
				b.step(DT)
				t += DT
			check(b.boss == null, "%s 기본 공격으로 %s 격파 (%.0f초)" % [id, kind, t])
			if b.boss == null and not e == null and kind == "lava_beetle":
				check(b.items.live.any(func(x: Items.Item) -> bool: return x.kind == "h"), "중간보스는 회복 아이템을 떨어뜨림")


func _t_boss_phases() -> void:
	for kind: String in ["fire_dragon", "clock_golem"]:
		swap("knight")
		var e: Boss = b.spawn({"kind": kind})
		b.player.invuln = 999.0
		run(4.0)
		b.hazards.strike(Vector2.ZERO, Vector2(0, 100), 10.0, 5.0, 5.0)
		b.bullets.ring(Vector2(360, 600), 12, 1.0)
		e.hurt(1e9)
		check(e.phase == 2 and e.is_invincible() and e.hp == e.max_hp, kind + " 2페이즈로 넘어가며 체력이 차고 무적")
		check(b.bullets.live.is_empty() and b.hazards.strikes.is_empty(), kind + " 페이즈가 바뀌면 공격을 거둠")
		e.hurt(1e9)
		check(e.phase == 2, kind + " 변신 중에는 다치지 않음")
		run(2.0)
		e.hurt(1e9)
		run(2.0)
		check(e.phase == 3 and not e.is_invincible(), kind + " 3페이즈")
		run(8.0)
		e.hurt(1e9)
		check(not e.dead and b.boss == e, kind + " 천천히 무너짐")
		run(4.5)
		check(b.boss == null and b.foes.is_empty(), kind + " 격파")


func _t_elite_waits() -> void:
	b.player.invuln = 999.0
	var d := Director.new(b, 1)
	b.director = d
	d.index = 6      # 다음이 정예
	run(3.0)
	check(b.boss is GargoyleKing and d.wave_no == 1, "정예 등장")
	var elite := b.boss
	elite.hp = 1e9
	run(30.0)
	check(d.index == 7 and b.boss == elite, "정예를 잡기 전에는 넘어가지 않음")
	elite.hurt(1e12)
	run(4.5)
	check(d.index == 8, "잡으면 다음 웨이브")


func _t_bomb_vs_boss() -> void:
	b.player.invuln = 999.0
	b.player.position.x = 60.0
	var mid := b.spawn({"kind": "lava_beetle"})
	var end := b.spawn({"kind": "fire_dragon"})
	mid.position = Vector2(500, 300)
	end.position = Vector2(400, 300)
	mid.vulnerable = true
	end.vulnerable = true
	var hp := [mid.hp, end.hp]
	b._on_item("b", Vector2.ZERO)
	check(mid.hp < hp[0] and end.hp == hp[1], "폭탄은 중간보스까지만 피해")
	mid.hurt(1e9)
	check(b.boss == end, "다른 보스가 쓰러져도 체력 막대는 그대로")
