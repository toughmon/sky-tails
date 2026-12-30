#!/bin/bash
# 봇 플레이를 병렬로 돌려 요약을 출력한다.  tests/run_bots.sh "스테이지들" "스킬들" "시드들" "캐릭터들"
cd "$(dirname "$0")/.." || exit 1
JOBS=${JOBS:-$(( $(getconf _NPROCESSORS_ONLN) * 2 / 3 ))}
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
for h in ${4:-knight archer mage druid}; do for st in ${1:-1 2 3}; do for sk in ${2:-0.5 0.8}; do for sd in ${3:-1}; do echo "$st $sk $sd $h"; done; done; done; done |
  xargs -P $JOBS -L 1 sh -c 'timeout 90 godot --headless res://tests/playthrough.tscn -- stage=$1 skill=$2 seed=$3 hero=$4 > "$0/$4_$1_$2_$3.txt" 2>&1 || echo "[exit $?] stage=$1 skill=$2 seed=$3 hero=$4" >> "$0/$4_$1_$2_$3.txt"' "$tmp"
cat "$tmp"/*.txt | grep -v "^Godot\|^$" | head -${LINES_MAX:-800}
