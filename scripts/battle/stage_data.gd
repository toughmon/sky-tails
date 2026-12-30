class_name StageData
extends RefCounted
## 스테이지 구성표. 웨이브 5 → 중간보스 → 웨이브 3 → 보스 (기획서 고정 구조).
## 웨이브 자리에 배열 대신 이름을 적으면 그 웨이브는 정예 하나와 싸운다.
## 출현 항목: t=웨이브 시작 후 초, kind, x, (선택) drop·vx·speed·amp·phase·hover

const TITLE := ["하늘섬 바다", "용의 협곡", "밤의 마법 수도"]
const MIDBOSS := ["airship", "lava_beetle", "rune_golem"]
const BOSS := ["sky_whale", "fire_dragon", "clock_golem"]
const HP_SCALE := [1.0, 1.35, 1.7]
const HARD := [1.0, 1.18, 1.36]
const BULLET_SPEED := [1.0, 1.08, 1.16]


## [{type="wave", spawns=[...]}, ..., {type="midboss", kind}, ..., {type="elite", kind}, ..., {type="boss", kind}]
static func build(stage: int) -> Array[Dictionary]:
	var w: Array = [_stage1(), _stage2(), _stage3()][stage - 1]
	var out: Array[Dictionary] = []
	for i in w.size():
		if i == 5:
			out.append({"type": "midboss", "kind": MIDBOSS[stage - 1]})
		if w[i] is String:
			out.append({"type": "elite", "kind": w[i]})
			continue
		var spawns: Array = w[i]
		spawns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
		out.append({"type": "wave", "spawns": spawns})
	out.append({"type": "boss", "kind": BOSS[stage - 1]})
	return out


# --- 배치 도우미 -----------------------------------------------------------
static func _vee(kind: String, n: int, cx: float, t: float, extra := {}) -> Array:
	var out := []
	for i in n:
		var k := (i + 1) / 2 * (1 if i % 2 else -1)
		out.append(_e(kind, clampf(cx + k * 82.0, 50.0, 670.0), t + absf(k) * 0.32, extra))
	return out


static func _row(kind: String, n: int, x0: float, x1: float, t: float, dt := 0.0, extra := {}) -> Array:
	var out := []
	for i in n:
		out.append(_e(kind, lerpf(x0, x1, 0.5 if n == 1 else float(i) / (n - 1)), t + dt * i, extra))
	return out


## 좌우에서 번갈아
static func _zig(kind: String, n: int, t: float, dt: float, left := 170.0, right := 550.0, extra := {}) -> Array:
	var out := []
	for i in n:
		var e := _e(kind, left if i % 2 == 0 else right, t + dt * i, extra)
		if kind == "harpy":
			e["phase"] = 0.0 if i % 2 == 0 else PI
		out.append(e)
	return out


static func _e(kind: String, x: float, t: float, extra := {}) -> Dictionary:
	var d := {"kind": kind, "x": x, "t": t}
	d.merge(extra)
	return d


static func _drop(kind: String, x: float, t: float, item: String) -> Array:
	return [_e(kind, x, t, {"drop": item})]


# --- 1. 하늘섬 바다: 적을 하나씩 소개 ---------------------------------------
static func _stage1() -> Array:
	return [
		_vee("gargoyle", 5, 360, 0.0) + _row("gargoyle", 4, 120, 420, 4.0, 0.25) + _row("gargoyle", 4, 600, 300, 7.0, 0.25)
			+ _vee("gargoyle", 5, 360, 10.0) + _drop("gargoyle", 360, 12.0, "p"),
		_zig("harpy", 6, 0.0, 1.3) + _vee("gargoyle", 5, 230, 5.5) + _vee("gargoyle", 5, 490, 8.5) + _drop("beetle", 360, 10.0, "p"),
		_row("gargoyle", 5, 110, 610, 0.0) + _zig("phoenix", 6, 2.0, 1.6, 180, 540) + _vee("gargoyle", 5, 360, 7.0)
			+ _drop("harpy", 360, 9.0, "s") + _row("gargoyle", 5, 610, 110, 11.5, 0.2),
		_row("rune_orb", 1, 360, 360, 0.0) + _zig("harpy", 6, 2.5, 1.5) + _row("balloon", 4, 130, 590, 6.0, 0.7)
			+ _row("rune_orb", 2, 180, 540, 11.0),
		_drop("beetle", 220, 0.0, "p") + _zig("phoenix", 6, 3.0, 1.5, 130, 590) + _drop("harpy", 500, 5.0, "b")
			+ _vee("gargoyle", 7, 360, 7.5) + _row("harpy", 3, 160, 560, 11.0, 0.5),
		_zig("harpy", 8, 0.0, 1.0) + _zig("phoenix", 3, 3.5, 1.6) + _zig("balloon", 4, 5.0, 1.0, 150, 570) + _vee("gargoyle", 7, 360, 10.5),
		"gargoyle_king",
		_row("beetle", 2, 190, 530, 0.0) + _zig("harpy", 6, 3.0, 1.1) + _zig("phoenix", 4, 6.0, 1.2, 120, 600)
			+ _row("balloon", 3, 160, 560, 8.0, 0.5) + _vee("gargoyle", 7, 360, 11.0) + _drop("gargoyle", 360, 13.0, "h"),
	]


# --- 2. 용의 협곡: 불새의 돌진과 고블린 기수의 폭격 --------------------------------------
static func _stage2() -> Array:
	return [
		_vee("gargoyle", 7, 360, 0.0) + _zig("goblin", 2, 2.5, 2.6) + _zig("phoenix", 3, 4.0, 1.4) + _vee("gargoyle", 5, 200, 7.0) + _vee("gargoyle", 5, 520, 8.5)
			+ _drop("gargoyle", 360, 10.5, "p"),
		_drop("beetle", 360, 0.0, "p") + _row("gargoyle", 6, 90, 630, 2.0, 0.2) + _zig("phoenix", 8, 5.0, 1.0, 120, 600),
		_zig("harpy", 6, 0.0, 1.0) + _drop("beetle", 180, 4.0, "p") + _zig("goblin", 5, 5.0, 1.3) + _drop("harpy", 360, 10.0, "s"),
		_row("rune_orb", 2, 160, 560, 0.0) + _zig("phoenix", 6, 3.0, 1.1, 200, 520) + _row("balloon", 3, 160, 560, 6.0, 0.5) + _vee("gargoyle", 7, 360, 9.0),
		_row("beetle", 2, 200, 520, 0.0) + _row("phoenix", 3, 140, 580, 4.0, 0.3) + _drop("harpy", 360, 6.0, "b")
			+ _row("phoenix", 3, 580, 140, 8.0, 0.3) + _vee("gargoyle", 7, 360, 11.0),
		_row("phoenix", 4, 110, 610, 0.0, 0.35) + _zig("harpy", 6, 2.5, 0.9) + _zig("goblin", 4, 5.0, 0.9) + _row("phoenix", 4, 610, 110, 8.5, 0.35),
		_drop("beetle", 360, 0.0, "p") + _row("rune_orb", 2, 140, 580, 2.0) + _zig("phoenix", 7, 5.0, 1.1) + _drop("harpy", 200, 9.0, "s"),
		_row("beetle", 3, 140, 580, 0.0, 0.8) + _zig("harpy", 6, 4.0, 0.9) + _zig("goblin", 4, 6.0, 1.4) + _zig("phoenix", 6, 7.0, 1.1, 120, 600)
			+ _drop("gargoyle", 360, 13.0, "h"),
	]


# --- 3. 밤의 마법 수도: 오브 탄막과 얼음 정령 ------------------------------------
static func _stage3() -> Array:
	return [
		_row("ice_spirit", 1, 360, 360, 0.0) + _zig("harpy", 6, 1.5, 1.0) + _vee("gargoyle", 7, 360, 7.0) + _drop("gargoyle", 360, 9.5, "p"),
		_zig("harpy", 8, 0.0, 0.9) + _drop("beetle", 360, 4.0, "p") + _zig("goblin", 4, 5.0, 1.2) + _row("gargoyle", 7, 80, 640, 9.0, 0.15),
		_row("rune_orb", 2, 180, 540, 0.0) + _zig("phoenix", 7, 3.0, 1.1) + _drop("harpy", 360, 6.0, "s") + _vee("gargoyle", 7, 360, 9.5),
		_row("ice_spirit", 2, 170, 550, 0.0, 0.8) + _zig("harpy", 8, 3.5, 1.0) + _row("balloon", 3, 160, 560, 6.0, 0.4) + _drop("beetle", 360, 9.0, "p"),
		_row("beetle", 2, 180, 540, 0.0) + _row("rune_orb", 1, 360, 360, 2.5) + _zig("phoenix", 8, 4.0, 1.0, 120, 600)
			+ _drop("harpy", 360, 8.0, "b") + _zig("harpy", 4, 10.0, 0.6),
		_zig("harpy", 10, 0.0, 0.8) + _row("ice_spirit", 2, 160, 560, 4.0) + _row("phoenix", 4, 110, 610, 9.0, 0.3),
		"storm_harpy",
		_row("beetle", 2, 160, 560, 0.0, 0.6) + _row("rune_orb", 1, 360, 360, 2.0) + _row("ice_spirit", 2, 180, 540, 4.0, 0.6) + _zig("harpy", 8, 5.0, 0.9)
			+ _zig("phoenix", 6, 9.0, 0.8) + _drop("gargoyle", 360, 14.0, "h"),
	]
