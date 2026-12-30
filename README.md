# 드래곤 브레스: 하늘 기사

Godot 4.7 세로 비행 슈팅. 기획은 [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md).

## 실행
`godot --path .` (에디터는 `godot -e --path .`)

`godot --path . -- unlock` 은 캐릭터와 스테이지를 모두 연 상태로 시작한다(개발용, 기록은 저장되지 않음).

| | 터치/마우스 | 키보드 |
|---|---|---|
| 이동 | 드래그 (용이 손가락 위에 뜬다) | 방향키 / WASD |
| 대형 전환 | 더블탭 | Space |
| 궁극기(수동 설정일 때) | 게이지 터치 | B / Enter |
| 일시정지 | 우상단 버튼 | Esc / P |

## 구조
- `scripts/battle/battle.gd` 전투 한 판. 모든 시뮬레이션이 `step(dt)` 하나로 돈다.
- `scripts/battle/stage_data.gd` 스테이지별 웨이브 표와 난이도 배수. **밸런스는 여기부터**
- `scripts/core/battle_stats.gd` 점수·콤보·그레이즈 게이지 수치
- `scripts/battle/player.gd` 이동·체력·대형 등 모든 캐릭터 공통 규칙
- `scripts/heroes/` 캐릭터 한 명당 파일 하나(기본 공격)와 궁극기 하나. 이름·설명·합류 스테이지는 `hero.gd` 의 `INFO`
- `scripts/battle/player_shots.gd` 아군 탄 종류표 `SPEC`(그림·크기·유도·관통)
- `scripts/enemies/` 적 한 종류당 파일 하나. 중간보스·정예·보스는 `boss.gd`(페이즈, 등장, 최후)를 물려받아 공격만 적는다
- `scripts/battle/enemy_bullets.gd` 적 탄(얼음탄·폭발탄·시간 정지 포함), `scripts/battle/hazards.gd` 예고 후 내리치는 직선 공격
- `scripts/ui/ui_kit.gd` 픽셀 버튼·액자·글꼴

## 캐릭터
| | 기본 공격 | 궁극기(3초 무적 공통) | 합류 |
|---|---|---|---|
| 하늘 기사 | 정면 집중 화염탄 | 드래곤 브레스: 정면 빔 | 처음부터 |
| 엘프 궁수 | 유도 화살 | 화살비: 전 화면 | 1스테이지 클리어 |
| 보라 마법사 | 부채꼴 마법탄 | 메테오 스톰: 광역 폭발 12발 | 2스테이지 클리어 |
| 드루이드 | 회전 잎날 고리 | 정령 소환: 8초 동안 자동 공격 | 3스테이지 클리어 |

## 테스트
```
godot --headless res://tests/rules.tscn      # 규칙·입력 단위 테스트
godot --headless res://tests/e2e.tscn        # 홈→전투→일시정지 실제 입력 경로
tests/run_bots.sh "1 2 3" "0.4 0.8" "3 4" "knight archer mage druid" | python3 tests/bot_summary.py
                                             # 봇이 끝까지 플레이한 결과표 (스테이지 / 실력 / 시드 / 캐릭터)
```

## 그림 (픽셀 스타일)
- 원본은 `art_source/pixel/` 의 시트 6장이고, 게임용 PNG 는 `tools/slice_pixels.py` 가 만든다. 시트의 점 크기가 제각각이라 게임의 점 크기에 맞춰 다시 찍는다.
- 그림의 점 하나 = 기준 화면(720 폭)의 2px (`scripts/core/pixel.gd`). 캐릭터 그림은 정중앙이 피격 코어다.
- 전투 화면은 `battle.tscn` 의 `View` 에 절반 해상도로 그린 뒤 `shaders/upscale.gdshader` 로 키운다. 좌표는 그대로 720 폭을 쓴다.
- 날갯짓과 피격 번쩍임은 `shaders/flap.gdshader`, 버튼·액자·글꼴은 `scripts/ui/ui_kit.gd`.
- 2·3스테이지 배경은 이전 배경(`art_source/stage*_loop.webp`)을 픽셀로 다시 찍은 것이다.

효과음은 `tools/make_sfx.py` 로 합성했다. 글꼴 갈무리(Galmuri11 Bold, Galmuri9)는 OFL (`assets/fonts/Galmuri-OFL.md`).
