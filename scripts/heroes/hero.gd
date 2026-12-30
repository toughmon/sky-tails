class_name Hero
extends RefCounted
## 플레이어 캐릭터. 그림·기본 공격·궁극기만 정의하고, 이동·체력·대형 같은 공통 규칙은 Player 가 맡는다.
## 새 캐릭터: INFO 에 한 줄 추가 + 이 클래스를 상속한 파일 하나 + create() 분기.

const IDS: Array[String] = ["knight", "archer", "mage", "druid"]
## stage: 이 스테이지를 클리어하면 합류한다(0 = 처음부터).
const INFO := {
	"knight": {"name": "하늘 기사", "mount": "백룡", "fell": "백룡이 쓰러졌다", "stage": 0, "color": Color(1.0, 0.62, 0.24),
		"attack": "전방 집중 화염탄", "ult": "드래곤 브레스", "ult_desc": "정면을 태우는 광역 빔", "max_power": "관통 브레스!"},
	"archer": {"name": "엘프 궁수", "mount": "그리핀", "fell": "그리핀이 쓰러졌다", "stage": 1, "color": Color(0.30, 0.90, 0.72),
		"attack": "적을 쫓는 바람 화살", "ult": "화살비", "ult_desc": "전 화면에 쏟아지는 화살", "max_power": "관통 돌풍!"},
	"mage": {"name": "보라 마법사", "mount": "와이번", "fell": "와이번이 쓰러졌다", "stage": 2, "color": Color(0.68, 0.55, 1.0),
		"attack": "부채꼴 확산 마법탄", "ult": "메테오 스톰", "ult_desc": "넓게 폭발하는 운석", "max_power": "관통 수정창!"},
	"druid": {"name": "드루이드", "mount": "거대 부엉이", "fell": "부엉이가 쓰러졌다", "stage": 3, "color": Color(0.95, 0.78, 0.36),
		"attack": "회전하며 나아가는 잎날", "ult": "정령 소환", "ult_desc": "8초 동안 스스로 싸우는 정령", "max_power": "관통 잎날!"},
}

var id := "knight"
var info: Dictionary
## 자세별 그림. 모두 정중앙이 피격 코어(기수의 몸통)다.
var body: Texture2D
var body_left: Texture2D
var body_right: Texture2D
var body_ult: Texture2D
var portrait: Texture2D           # 홈 화면용 앞모습
var muzzle := Vector2(0, -74)
var companion: Texture2D
## 대형별 동반자 위치(오른쪽 기준).
var formation_pos: Array[Vector2] = [Vector2(42, -106), Vector2(146, 6), Vector2(84, 112)]
## 대형(집중/확산/유도)마다 동반자가 쏘는 탄. 피해량과 간격은 모든 캐릭터가 같다.
var companion_shots: Array[int] = []
var shot_sound := "shot"
var ult_sound := "breath"
## 궁극기 3초 동안에도 기본 공격을 계속하는지.
var fires_in_ult := false


static func create(hero_id: String) -> Hero:
	var h: Hero
	match hero_id:
		"archer": h = ArcherHero.new()
		"mage": h = MageHero.new()
		"druid": h = DruidHero.new()
		_:
			hero_id = "knight"
			h = KnightHero.new()
	h.id = hero_id
	h.info = INFO[hero_id]
	h.body = art(hero_id)
	h.body_left = art(hero_id + "_l")
	h.body_right = art(hero_id + "_r")
	h.body_ult = art(hero_id + "_ult") if hero_id != "knight" else h.body      # 브레스는 BeamUltimate 가 그린다
	h.portrait = art("knight_front") if hero_id == "knight" else h.body
	return h


static func art(file: String) -> Texture2D:
	return load("res://assets/sprites/%s.png" % file)


static func face(hero_id: String) -> Texture2D:
	return load("res://assets/ui/face_%s.png" % hero_id)


## 매 프레임 호출. 파워 단계에 맞는 기본 공격을 쏜다.
func fire(_p: Player, _dt: float) -> void:
	pass


func make_ultimate() -> Ultimate:
	return null
