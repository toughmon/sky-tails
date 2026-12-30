class_name Director
extends RefCounted
## 스테이지 진행표를 읽어 웨이브와 보스를 순서대로 내보낸다.

const WAVE_LIMIT := 21.0      # 덜 잡아도 이 시간이 지나면 다음 웨이브
const REST := 1.3

var battle: Battle
var steps: Array[Dictionary] = []
var index := -1
var wave_no := 0
var wave_total := 0
var finished := false

var _t := 0.0
var _cursor := 0
var _rest := 1.6
var _boss: Enemy


func _init(b: Battle, stage: int) -> void:
	battle = b
	steps = StageData.build(stage)
	for s in steps:
		if s.type == "wave":
			wave_total += 1


func tick(dt: float) -> void:
	if finished:
		return
	if _rest > 0.0:
		_rest -= dt
		if _rest <= 0.0:
			_begin_next()
		return
	_t += dt
	var step := steps[index]
	if step.type == "wave":
		var spawns: Array = step.spawns
		while _cursor < spawns.size() and float(spawns[_cursor].t) <= _t:
			battle.spawn(spawns[_cursor])
			_cursor += 1
		if _cursor >= spawns.size() and (battle.foes.is_empty() or _t > WAVE_LIMIT):
			_rest = REST
	elif _boss == null or not is_instance_valid(_boss) or _boss.dead:
		_boss = null
		_rest = 2.2


func _begin_next() -> void:
	index += 1
	_t = 0.0
	_cursor = 0
	if index >= steps.size():
		finished = true
		battle.on_stage_clear()
		return
	match steps[index].type:
		"wave":
			wave_no += 1
			battle.announce_wave(wave_no, wave_total)
		"midboss":
			battle.announce_boss(Airship.NAME)
			_boss = battle.spawn({"kind": "airship"})
		"boss":
			battle.announce_boss(SkyWhale.NAME)
			_boss = battle.spawn({"kind": "sky_whale"})
