class_name BattleStats
extends RefCounted
## 한 판의 점수·콤보·브레스 게이지 규칙. 화면과 무관한 순수 로직이라 단독 테스트가 가능하다.

const COMBO_WINDOW := 2.0
## 배율 x1..x5 에 필요한 연속 처치 수.
const COMBO_STEPS: Array[int] = [0, 4, 10, 18, 28]
const GAUGE_MAX := 100.0
const GRAZE_GAIN := 6.0
const GRAZE_SCORE := 30

var score := 0
var kills := 0
var chain := 0
var max_multiplier := 1
var combo_left := 0.0
var gauge := 0.0
var grazes := 0
var breaths := 0
var hits_taken := 0
var revives := 0
var time := 0.0


func multiplier() -> int:
	var m := 1
	for i in COMBO_STEPS.size():
		if chain >= COMBO_STEPS[i]:
			m = i + 1
	return m


func add_points(points: int) -> int:
	var gained := points * multiplier()
	score += gained
	return gained


func add_kill(points: int) -> int:
	kills += 1
	chain += 1
	combo_left = COMBO_WINDOW
	max_multiplier = maxi(max_multiplier, multiplier())
	return add_points(points)


## 마법탄을 스쳤을 때. 이번 그레이즈로 게이지가 막 가득 찼으면 true.
func add_graze(charge: bool) -> bool:
	grazes += 1
	add_points(GRAZE_SCORE)
	if chain > 0:
		combo_left = COMBO_WINDOW
	if not charge or gauge >= GAUGE_MAX:
		return false
	gauge = minf(GAUGE_MAX, gauge + GRAZE_GAIN)
	return gauge >= GAUGE_MAX


func spend_breath() -> bool:
	if gauge < GAUGE_MAX:
		return false
	gauge = 0.0
	breaths += 1
	return true


func tick(dt: float) -> void:
	time += dt
	if chain > 0:
		combo_left -= dt
		if combo_left <= 0.0:
			chain = 0
			combo_left = 0.0


## 별 3개: 클리어 / 부활 없이 피격 2회 이하 / 그레이즈 100회 이상.
func star_flags() -> Array[bool]:
	return [true, revives == 0 and hits_taken <= 2, grazes >= 100]
