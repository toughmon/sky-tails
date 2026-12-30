extends Node
## 저장 데이터와 설정. 오토로드 이름: GameState

const STAGE_COUNT := 3

var current_stage := 1
var hero := "knight"
var unlocked := 1
var best: Array[int] = [0, 0, 0]
var stars: Array[int] = [0, 0, 0]
var auto_breath := true
var sfx_volume := 0.8
var shake := true
## 테스트에서 실제 세이브 파일을 건드리지 않도록 끈다.
var persist := true
var save_path := "user://save.cfg"


func _ready() -> void:
	Pixel.fit_window()
	load_save()
	# 개발용:  godot --path . -- unlock   → 모두 열린 상태로 시작하고, 기록은 저장하지 않는다
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("unlock"):
		persist = false
		unlocked = STAGE_COUNT
		for i in STAGE_COUNT:
			stars[i] = maxi(stars[i], 1)


func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	unlocked = clampi(int(cfg.get_value("progress", "unlocked", 1)), 1, STAGE_COUNT)
	for i in STAGE_COUNT:
		best[i] = maxi(0, int(cfg.get_value("progress", "best_%d" % (i + 1), 0)))
		stars[i] = clampi(int(cfg.get_value("progress", "stars_%d" % (i + 1), 0)), 0, 3)
	var saved := str(cfg.get_value("progress", "hero", "knight"))
	hero = saved if hero_open(saved) else "knight"
	auto_breath = bool(cfg.get_value("settings", "auto_breath", true))
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", 0.8)), 0.0, 1.0)
	shake = bool(cfg.get_value("settings", "shake", true))
	current_stage = unlocked


func save() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.set_value("progress", "hero", hero)
	for i in STAGE_COUNT:
		cfg.set_value("progress", "best_%d" % (i + 1), best[i])
		cfg.set_value("progress", "stars_%d" % (i + 1), stars[i])
	cfg.set_value("settings", "auto_breath", auto_breath)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "shake", shake)
	cfg.save(save_path)


## 캐릭터는 정해진 스테이지를 클리어하면 합류한다. 클리어 여부는 별 개수로 알 수 있어 따로 저장하지 않는다.
func hero_open(id: String) -> bool:
	if not Hero.INFO.has(id):
		return false
	var need: int = Hero.INFO[id].stage
	return need == 0 or stars[need - 1] > 0


func open_heroes() -> Array[String]:
	return Hero.IDS.filter(hero_open)


## 결과를 기록하고, 최고 점수를 갱신했으면 true.
func record(stage: int, score: int, star_count: int, cleared: bool) -> bool:
	var i := stage - 1
	var is_best := score > best[i]
	best[i] = maxi(best[i], score)
	if cleared:
		stars[i] = maxi(stars[i], star_count)
		unlocked = maxi(unlocked, mini(stage + 1, STAGE_COUNT))
	save()
	return is_best
