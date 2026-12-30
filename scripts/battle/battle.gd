class_name Battle
extends Node2D
## 전투 한 판. 모든 시뮬레이션은 step(dt) 하나로 돌아가므로 화면 없이도 테스트할 수 있다.

enum State { PLAYING, REVIVE, CLEAR, FAILED }

const FINGER_LIFT := 125.0       # 용이 손가락보다 위에 떠 있는 거리
const HOLD_TO_DRAG := 0.16
const DRAG_SLOP := 8.0
const DOUBLE_TAP_GAP := 0.30
const TAP_TIME := 0.25
const DOUBLE_TAP_DIST := 110.0
const BOMB_DAMAGE := 260.0

## 전투 화면은 절반 해상도로 그린 뒤 두 배로 키운다. 좌표는 그대로 720 폭을 쓴다.
@onready var view: SubViewport = $View
@onready var screen: Sprite2D = $Screen
@onready var world: Node2D = $View/World
@onready var background: Background = $View/World/Background
@onready var items: Items = $View/World/Items
@onready var enemy_layer: Node2D = $View/World/Enemies
@onready var shots: PlayerShots = $View/World/Shots
@onready var hazards: Hazards = $View/World/Hazards
@onready var player: Player = $View/World/Player
@onready var bullets: EnemyBullets = $View/World/Bullets
@onready var fx: Fx = $View/World/Fx
@onready var hud: Hud = $Hud
@onready var overlay: BattleOverlay = $Overlay

var stage := 1
var stats := BattleStats.new()
var rng := RandomNumberGenerator.new()
var director: Director
var foes: Array[Enemy] = []
var bounds := Rect2(0, 0, 720, 1280)
var state := State.PLAYING
var paused := false
var auto_run := true             # 테스트에서 끄고 step() 을 직접 부른다
var boss: Boss
var ultimate: Ultimate

var _shake := 0.0
var _slow := 1.0
var _slow_left := 0.0
var _end_delay := 0.0
var _grazed: Array[Vector2] = []
var _touching := false
var _dragging := false
var _moved := false
var _touch_time := 0.0
var _touch_from := Vector2.ZERO
var _touch_pos := Vector2.ZERO
var _last_tap := -10.0
var _last_tap_pos := Vector2.ZERO
var _clock := 0.0


func _ready() -> void:
	stage = GameState.current_stage
	rng.randomize()
	_fit_view()
	screen.texture = view.get_texture()
	get_viewport().size_changed.connect(_on_resized)
	background.setup(stage, bounds.size)
	bullets.speed_scale = StageData.BULLET_SPEED[stage - 1]
	shots.battle = self
	player.battle = self
	player.position = Vector2(360, bounds.size.y - 330.0)
	player.target = player.position
	ultimate = player.hero.make_ultimate()
	ultimate.battle = self
	world.add_child(ultimate)
	world.move_child(ultimate, enemy_layer.get_index() if ultimate.behind_foes else player.get_index())
	items.picked.connect(_on_item)
	director = Director.new(self, stage)
	hud.setup(self)
	overlay.setup(self)
	hud.toast("STAGE %d" % stage, StageData.TITLE[stage - 1])


func _fit_view() -> void:
	bounds.size = get_viewport_rect().size
	view.size = Vector2i(360, ceili(bounds.size.y / Pixel.SIZE))
	view.size_2d_override = view.size * int(Pixel.SIZE)


func _on_resized() -> void:
	_fit_view()
	background.setup(stage, bounds.size)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_GO_BACK_REQUEST:
			if auto_run and is_node_ready():
				pause()


func pause() -> void:
	if state == State.PLAYING and not paused:
		paused = true
		_release_touch()
		overlay.show_pause()


func resume() -> void:
	paused = false


# --- 진행 -----------------------------------------------------------------
func _process(delta: float) -> void:
	if auto_run and not paused:
		step(minf(delta, 1.0 / 30.0))


func step(real_dt: float) -> void:
	_clock += real_dt
	if _slow_left > 0.0:
		_slow_left -= real_dt
		if _slow_left <= 0.0:
			_slow = 1.0
	var dt := real_dt * _slow
	background.tick(dt)
	_read_keys(real_dt)
	_hold_touch(real_dt)
	if state == State.PLAYING:
		if player.alive:
			stats.tick(dt)
			director.tick(dt)
		_simulate(dt)
	elif state == State.CLEAR:
		_simulate(dt)
	fx.tick(dt)
	hud.tick(real_dt)
	_shake = maxf(0.0, _shake - real_dt * 26.0)
	world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake if GameState.shake else Vector2.ZERO
	if _end_delay > 0.0:
		_end_delay -= real_dt
		if _end_delay <= 0.0:
			_show_end()


func _simulate(dt: float) -> void:
	player.tick(dt, _player_area())
	for e: Enemy in foes.duplicate():
		if not e.dead:
			e.tick(dt)
	bullets.aim = player.position
	bullets.tick(dt, bounds)
	hazards.tick(dt)
	shots.tick(dt, bounds)
	items.tick(dt, bounds, player.position, player.alive)
	ultimate.tick(dt)
	if player.alive:
		_collide()
	for e: Enemy in foes.duplicate():
		if e.dead or e.gone:
			foes.erase(e)
			e.queue_free()


func _player_area() -> Rect2:
	return Rect2(46, 190, 628, bounds.size.y - 190 - 205)


func _collide() -> void:
	if player.is_breathing():
		bullets_to_stars(bullets.take_if(func(p: Vector2) -> bool:
			return ultimate.burns(p) or p.distance_to(player.position) < 130.0))
		return
	_grazed.clear()
	if bullets.test_player(player.position, Player.CORE_RADIUS, Player.GRAZE_RADIUS, player.can_be_hit(), _grazed):
		hit_player()
	for at in _grazed:
		var filled := stats.add_graze(true)
		fx.graze(at.lerp(player.position, 0.3))
		Sfx.play("graze", 0.12, 0.7)
		if filled:
			_on_gauge_full()
	if player.can_be_hit():
		for e in foes:
			if not e.dead and e.touches(player.position, Player.CORE_RADIUS):
				hit_player()
				break
	if player.can_be_hit() and hazards.hits(player.position, Player.CORE_RADIUS):
		hit_player()


# --- 규칙 -----------------------------------------------------------------
func hit_player() -> void:
	if state != State.PLAYING or not player.can_be_hit():
		return
	var hurt := player.take_hit()
	bullets.take_if(func(p: Vector2) -> bool: return p.distance_to(player.position) < 170.0)
	if not hurt:
		Sfx.play("shield")
		fx.shock(player.position, 190.0, Color(0.5, 0.95, 1.0))
		return
	stats.hits_taken += 1
	shake(13.0)
	Sfx.play("hurt")
	fx.shock(player.position, 220.0, Color(1.0, 0.4, 0.3))
	hud.flash(Color(1.0, 0.15, 0.1, 0.32))
	if not player.alive:
		fx.explode(player.position, 280.0)
		Sfx.play("bigboom")
		slow_motion(0.3, 0.9)
		_end_delay = 1.2


func _on_gauge_full() -> void:
	Sfx.play("ready")
	if GameState.auto_breath:
		fire_breath()
	else:
		fx.text("%s 준비!" % player.hero.info.ult, player.position + Vector2(0, -130), Color(1.0, 0.8, 0.3), 30)


func fire_breath() -> bool:
	if state != State.PLAYING or not player.alive or player.is_breathing() or not stats.spend_breath():
		return false
	player.start_breath()
	ultimate.begin()
	bullets_to_stars(bullets.take_all())
	Sfx.play(player.hero.ult_sound, 0.0)
	shake(9.0)
	var glow: Color = player.hero.info.color
	hud.flash(Color(glow, 0.30))
	fx.shock(player.position, 520.0, glow, 0.6)
	fx.text("%s!" % player.hero.info.ult, player.position + Vector2(0, -150), glow.lightened(0.45), 40)
	return true


func bullets_to_stars(points: Array[Vector2]) -> void:
	for p in points:
		items.drop("star", p, true)
		if points.size() < 60:
			fx.spark(p, 44.0)


func switch_formation() -> void:
	if state != State.PLAYING or not player.alive:
		return
	var guarded := player.switch_formation()
	Sfx.play("switch", 0.04)
	if guarded:
		var p := fx.puff(Fx.SWIRL, Vector2.ZERO, 122.0, 244.0, 0.5)
		p.follow = player
		p.spin = 9.0
	fx.text(Player.FORMATION_NAME[player.formation], player.position + Vector2(0, -120), Color(1.0, 0.86, 0.5), 28)


func spawn(cfg: Dictionary) -> Enemy:
	var e: Enemy
	match cfg.kind:
		"gargoyle": e = Gargoyle.new()
		"harpy": e = Harpy.new()
		"phoenix": e = Phoenix.new()
		"rune_orb": e = RuneOrb.new()
		"beetle": e = Beetle.new()
		"goblin": e = Goblin.new()
		"ice_spirit": e = IceSpirit.new()
		"balloon": e = Balloon.new()
		"airship": e = Airship.new()
		"gargoyle_king": e = GargoyleKing.new()
		"storm_harpy": e = StormHarpy.new()
		"lava_beetle": e = LavaBeetle.new()
		"rune_golem": e = RuneGolem.new()
		"fire_dragon": e = FireDragon.new()
		"clock_golem": e = ClockGolem.new()
		"sky_whale": e = SkyWhale.new()
		_:
			push_error("알 수 없는 적: %s" % cfg.kind)
			return null
	enemy_layer.add_child(e)
	e.setup(self, cfg, StageData.HP_SCALE[stage - 1], StageData.HARD[stage - 1])
	foes.append(e)
	if e.is_boss:
		boss = e
	return e


func on_enemy_killed(e: Enemy) -> void:
	var gained := stats.add_kill(e.points)
	fx.text("%d" % gained, e.position, Color(1.0, 0.92, 0.6), 34 if e.is_boss else 22)
	fx.explode(e.position, e.boom_size)
	if e.drop != "":
		items.drop(e.drop, e.position)
	e.on_killed()
	if e is Boss:
		if boss == e:
			boss = null
		_boss_down(e)
	else:
		Sfx.play("boom", 0.12)
		for i in (3 if e.max_hp > 150.0 else 1):
			items.drop("star", e.position + Vector2(rng.randf_range(-30, 30), rng.randf_range(-20, 20)))


func _boss_down(e: Boss) -> void:
	Sfx.play("bigboom")
	shake(20.0)
	slow_motion(0.35, 0.8)
	hud.flash(Color(1.0, 0.95, 0.8, 0.55))
	_silence()
	for i in 7:
		fx.explode(e.position + Vector2(rng.randf_range(-130, 130), rng.randf_range(-190, 230)), rng.randf_range(170, 320), i * 0.09)
	for i in 24:
		items.drop("star", e.position + Vector2(rng.randf_range(-120, 120), rng.randf_range(-160, 160)), true)
	for i in e.gifts.size():
		items.drop(e.gifts[i], e.position + Vector2(-60 + 120 * i, 60))


## 적의 공격을 모두 거둔다.
func _silence() -> void:
	hazards.clear()
	bullets_to_stars(bullets.take_all())


func on_part_destroyed(at: Vector2, points: int) -> void:
	fx.text("%d" % stats.add_kill(points), at, Color(1.0, 0.92, 0.6), 28)
	fx.explode(at, 190.0)
	Sfx.play("boom")
	shake(9.0)


func on_boss_phase(e: Boss) -> void:
	_silence()
	Sfx.play("bigboom")
	shake(16.0)
	hud.flash(Color(1.0, 0.3, 0.9, 0.30))
	var note := e.notes[e.phase - 2]
	hud.toast(note[0], note[1], true)
	items.drop("p" if e.phase == 2 else "s", Vector2(360, 420))


func on_boss_dying(_e: Boss) -> void:
	_silence()
	slow_motion(0.4, 0.7)


func on_stage_clear() -> void:
	if state != State.PLAYING:
		return
	state = State.CLEAR
	player.invuln = 999.0
	Sfx.play("clear", 0.0)
	hud.toast("STAGE CLEAR", StageData.TITLE[stage - 1])
	_end_delay = 2.0


func _show_end() -> void:
	if state == State.CLEAR:
		overlay.show_result(true)
	elif stats.revives == 0:
		state = State.REVIVE
		overlay.show_revive()
	else:
		give_up()


## 부활 1회. 광고/재화 연동 지점은 여기 하나로 모아 둔다.
func revive() -> void:
	if state != State.REVIVE:
		return
	state = State.PLAYING
	stats.revives += 1
	bullets_to_stars(bullets.take_all())
	player.revive()
	fx.shock(player.position, 420.0, Color(1.0, 0.8, 0.4), 0.7)
	var p := fx.puff(Fx.HEAL, Vector2(0, -20), 200.0, 390.0, 1.0)
	p.follow = player
	Sfx.play("power")


func give_up() -> void:
	state = State.FAILED
	Sfx.play("fail", 0.0)
	overlay.show_result(false)


func _on_item(kind: String, at: Vector2) -> void:
	match kind:
		"star":
			stats.add_points(20)
			Sfx.play("star", 0.10, 0.8)
			return
		"p":
			if player.power < Player.MAX_POWER:
				player.power += 1
				fx.text(player.hero.info.max_power if player.power == Player.MAX_POWER else "파워 업", at, Color(1.0, 0.7, 0.3), 28)
			else:
				fx.text("+%d" % stats.add_points(1000), at, Color(1.0, 0.7, 0.3), 28)
			Sfx.play("power")
		"s":
			player.shielded = true
			fx.text("마법 방벽", at, Color(0.5, 0.95, 1.0), 28)
			Sfx.play("shield")
		"b":
			_bomb()
			return
		"h":
			if player.hp < Player.MAX_HP:
				player.hp += 1
				fx.text("회복", at, Color(0.5, 1.0, 0.6), 28)
			else:
				fx.text("+%d" % stats.add_points(1000), at, Color(0.5, 1.0, 0.6), 28)
			fx.puff(Fx.HEAL, Vector2(0, -20), 180.0, 330.0, 0.8).follow = player
			Sfx.play("item")
	fx.spark(player.position, 130.0)


func _bomb() -> void:
	Sfx.play("bigboom")
	shake(16.0)
	hud.flash(Color(1.0, 0.7, 0.3, 0.45))
	var c := Vector2(360, bounds.size.y * 0.42)
	fx.puff(Fx.CRYSTAL, c, 300.0, 760.0, 0.7)
	fx.shock(c, 700.0, Color(1.0, 0.65, 0.25), 0.7)
	for e: Enemy in foes.duplicate():
		if not e.dead and e.vulnerable and not e.is_boss:
			e.hurt(BOMB_DAMAGE)
		elif e is Boss and not e.dead and not (e as Boss).grand:
			e.hurt(BOMB_DAMAGE * 2.0)
	bullets_to_stars(bullets.take_all())      # 풍선이 터지며 뿌린 탄까지 지운다


func nearest_aim_point(from: Vector2) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	for e in foes:
		if e.dead or not e.vulnerable:
			continue
		var a := e.aim_point()
		var d := a.distance_squared_to(from)
		if d < best_d:
			best_d = d
			best = a
	return best


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func slow_motion(factor: float, seconds: float) -> void:
	_slow = factor
	_slow_left = seconds


func announce_wave(n: int, total: int) -> void:
	hud.toast("WAVE %d" % n, "%d / %d" % [n, total])


func announce_boss(boss_name: String) -> void:
	hud.warning(boss_name)
	Sfx.play("warn", 0.0)


# --- 입력 -----------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if paused or state != State.PLAYING:
		return
	if event is InputEventScreenTouch and event.index == 0:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_press(touch.position)
		else:
			if _touching and _touch_time < TAP_TIME and not _moved:
				_last_tap = _clock
				_last_tap_pos = touch.position
			_release_touch()
	elif event is InputEventScreenDrag and event.index == 0 and _touching:
		_touch_pos = (event as InputEventScreenDrag).position
		if _touch_pos.distance_to(_touch_from) > DRAG_SLOP:
			_moved = true
			_dragging = true
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_SPACE: switch_formation()
			KEY_B, KEY_ENTER: fire_breath()
			KEY_ESCAPE, KEY_P: pause()


func _press(at: Vector2) -> void:
	if not GameState.auto_breath and hud.gauge_rect().has_point(at) and fire_breath():
		return
	_touching = true
	_dragging = false
	_moved = false
	_touch_time = 0.0
	_touch_from = at
	_touch_pos = at
	if _clock - _last_tap < DOUBLE_TAP_GAP and at.distance_to(_last_tap_pos) < DOUBLE_TAP_DIST:
		_last_tap = -10.0
		switch_formation()


## 짧게 톡 친 것만으로는 용이 움직이지 않는다. 끌거나 누르고 있어야 따라온다.
func _hold_touch(dt: float) -> void:
	if not _touching:
		return
	_touch_time += dt
	if _touch_time > HOLD_TO_DRAG:
		_dragging = true
	if _dragging:
		player.target = _touch_pos + Vector2(0, -FINGER_LIFT)


func _release_touch() -> void:
	_touching = false
	_dragging = false
	player.target = player.position


func _read_keys(dt: float) -> void:
	var dir := Vector2(
		float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)))
	if dir != Vector2.ZERO:
		player.target = player.position + dir.normalized() * 560.0 * dt * 3.4
