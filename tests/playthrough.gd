extends Node
## 봇이 한 스테이지를 끝까지 플레이한다. 화면 없이 최대 속도로 돌려 진행 불가·밸런스를 확인한다.
##   godot --headless res://tests/playthrough.tscn -- stage=1 seed=1 skill=0.8 hero=archer
## 창 모드에서 ult=2 를 주면 두 번째 궁극기의 여러 순간을, shots=10,42.5 out=/절대/경로 를 주면 그 시각의 화면을 PNG 로 남긴다.

const DT := 1.0 / 60.0

var stage := 1
var seed_no := 1
var skill := 0.8
var manual := false
var battle: Battle
var rng := RandomNumberGenerator.new()
var steps := 0
var peak_bullets := 0
var peak_ms := 0.0
var total_ms := 0.0
var slow_steps: Array[String] = []
var marks: Array[String] = []
var last_index := -1
var boss_t := 0.0
var goal := Vector2(360, 950)
var first_breath := -1.0
var power_log: Array[String] = []
var last_power := 1
var deaths: Array[String] = []
var hits: Array[String] = []
var last_hits := 0
var shots: Array[float] = []
var out_dir := ""
var ult_no := 0
var ult_marks: Array[float] = [0.35, 1.2, 2.3, 4.6]
var ult_at := -1.0
var _capturing := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"stage": stage = int(kv[1])
			"seed": seed_no = int(kv[1])
			"skill": skill = float(kv[1])
			"out": out_dir = kv[1]
			"ult": ult_no = int(kv[1])
			"hero": GameState.hero = kv[1]
			"shots":
				for t in kv[1].split(","):
					shots.append(float(t))
	GameState.persist = false
	GameState.sfx_volume = 0.0
	GameState.auto_breath = true
	GameState.current_stage = stage
	seed(seed_no)
	rng.seed = seed_no
	battle = (load("res://scenes/battle.tscn") as PackedScene).instantiate()
	battle.auto_run = false
	add_child(battle)
	battle.rng.seed = seed_no


func _process(_d: float) -> void:
	if _capturing:
		return
	var until := Time.get_ticks_msec() + 200
	while Time.get_ticks_msec() < until:
		_one()
		if not shots.is_empty() and battle.stats.time >= shots[0]:
			_capture("%s_s%d_%05.1f" % [GameState.hero, stage, shots.pop_front()])
			return
		if ult_no > 0 and ult_at < 0.0 and battle.stats.breaths == ult_no:
			ult_at = battle.stats.time
		if ult_at >= 0.0 and not ult_marks.is_empty() and battle.stats.time >= ult_at + ult_marks[0]:
			_capture("%s_s%d_ult%.1f" % [GameState.hero, stage, ult_marks.pop_front()])
			return
		if battle.overlay.visible and battle.state != Battle.State.REVIVE:
			_report("ok" if battle.state == Battle.State.CLEAR else "failed")
			return
		if steps > 60 * 600:
			_report("TIMEOUT")
			return


func _capture(shot_name: String) -> void:
	_capturing = true
	for i in 2:
		await get_tree().process_frame
	RenderingServer.force_draw(false)      # 창이 가려져 있어도 그린다
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, shot_name])
	_capturing = false
	if shots.is_empty() and (ult_no == 0 or ult_marks.is_empty()):
		get_tree().quit()


func _one() -> void:
	steps += 1
	if battle.state == Battle.State.REVIVE:
		deaths.append("%.0fs/%s" % [battle.stats.time, _where()])
		battle.overlay.close()
		battle.revive()
	if steps % 4 == 0 and battle.player.alive:
		_think()
	battle.player.target = goal
	var t0 := Time.get_ticks_usec()
	battle.step(DT)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	peak_ms = maxf(peak_ms, ms)
	total_ms += ms
	if ms > 4.0:
		slow_steps.append("%.2fs:%.1fms" % [battle.stats.time, ms])
	peak_bullets = maxi(peak_bullets, battle.bullets.live.size())
	if battle.director.index != last_index:
		last_index = battle.director.index
		marks.append("%.0f:%s" % [battle.stats.time, _where()])
	if first_breath < 0.0 and battle.stats.breaths > 0:
		first_breath = battle.stats.time
	if battle.player.power != last_power:
		last_power = battle.player.power
		power_log.append("%.0f:P%d" % [battle.stats.time, last_power])
	if battle.stats.hits_taken > last_hits:
		last_hits = battle.stats.hits_taken
		hits.append("%.0f:%s" % [battle.stats.time, _where()])


func _where() -> String:
	var i := battle.director.index
	if i < 0 or i >= battle.director.steps.size():
		return "end"
	var s: Dictionary = battle.director.steps[i]
	return "W%d" % battle.director.wave_no if s.type == "wave" else str(s.type)


func _danger(at: Vector2) -> float:
	var bad := 0.0
	for b in battle.bullets.live:
		if b.pos.distance_squared_to(at) > 90000.0:
			continue
		for t: float in [0.05, 0.15, 0.28, 0.45]:
			var d := (b.pos + b.vel * t).distance_to(at)
			if d < 26.0:
				bad += 100.0 / (0.3 + t)
			elif d < 44.0:
				bad += 5.0
	for e in battle.foes:
		if e.dead:
			continue
		if e.touches(at, 26.0) or e.touches(at + Vector2(0, -60), 20.0):
			bad += 260.0
		if e is Phoenix and at.distance_to((e as Phoenix)._mark) < 105.0 and (e as Phoenix)._step != Phoenix.Step.ENTER:
			bad += 300.0
	for s in battle.hazards.strikes:
		if s.gap(at) < 24.0:
			bad += 320.0 if s.warn - s.age < 0.55 else 90.0
	return bad


func _think() -> void:
	if rng.randf() > skill:       # 사람처럼 가끔 판단이 늦는다
		return
	var p := battle.player
	var want := Vector2(360, battle.bounds.size.y - 330.0)
	var aim := battle.nearest_aim_point(p.position)
	if aim != Vector2.INF:
		want.x = clampf(aim.x, 70.0, 650.0)
	for it in battle.items.live:
		if it.kind != "star" and it.pos.y > 380.0 and it.pos.y < battle.bounds.size.y - 200.0:
			want = it.pos
	var best := p.position
	var best_cost := INF
	for r: float in [0.0, 45.0, 100.0, 170.0]:
		for k in (1 if r == 0.0 else 12):
			var c: Vector2 = (p.position + Vector2.from_angle(TAU * k / 12.0) * r).clamp(battle._player_area().position, battle._player_area().end)
			var cost := _danger(c) + 0.6 * _danger((c + p.position) * 0.5) + c.distance_to(want) * 0.06
			if cost < best_cost:
				best_cost = cost
				best = c
	goal = best
	var boss_on := battle.boss != null
	var wish := Player.Formation.FOCUS if boss_on else Player.Formation.SPREAD
	if (best_cost > 160.0 and p.switch_cooldown <= 0.0 and rng.randf() < skill * 0.5) or (p.formation != wish and p.switch_cooldown <= 0.0 and rng.randf() < 0.05):
		battle.switch_formation()


func _report(result: String) -> void:
	set_process(false)
	var s := battle.stats
	print("[%s] %s stage=%d seed=%d skill=%.2f time=%d:%02d score=%d kills=%d grazes=%d breaths=%d first_breath=%.0fs hits=%d revives=%d max_x%d peak_bullets=%d peak_step=%.1fms" % [
		result, GameState.hero, stage, seed_no, skill, int(s.time) / 60, int(s.time) % 60, s.score, s.kills, s.grazes, s.breaths, first_breath, s.hits_taken, s.revives, s.max_multiplier, peak_bullets, peak_ms])
	print("   avg_step=%.3fms over4ms=%s" % [total_ms / steps, slow_steps.slice(0, 8)])
	print("   steps ", " ".join(marks))
	print("   power ", " ".join(power_log), " | hits ", " ".join(hits), " | deaths ", " ".join(deaths))
	get_tree().quit(1 if result == "TIMEOUT" else 0)
