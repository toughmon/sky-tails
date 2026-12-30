"""run_bots.sh 의 출력을 캐릭터×스테이지 표로 요약한다.  tests/run_bots.sh ... | python3 tests/bot_summary.py"""
import re, sys
from collections import defaultdict
rows, cur = defaultdict(list), None
bad = []
for line in sys.stdin:
    if m := re.match(r"\[(\S+)\] (\w+) stage=(\d) seed=(\d+) skill=([\d.]+) time=(\d+):(\d+)", line):
        g = dict(re.findall(r"(\w+)=(\d+)", line))
        cur = {"ok": m[1] == "ok", "t": int(m[6]) * 60 + int(m[7]), "hits": int(g["hits"]), "rev": int(g["revives"]), "ult": int(g["breaths"]), "first": int(g["first_breath"])}
        rows[m[2], m[3]].append(cur)
    elif line.startswith("   steps") and cur:
        marks = [(float(a), b) for a, b in re.findall(r"([\d.]+):(\w+)", line)]
        for i, (a, b) in enumerate(marks):
            if b in ("midboss", "elite", "boss"):
                cur[b] = (marks[i + 1][0] if i + 1 < len(marks) else cur["t"]) - a
    elif re.search("error|exit", line, re.I):
        bad.append(line.strip())
print(f"{'':10}st  clear   time(min~max)   midboss elite  boss  hits revive ult first")
for (h, s), r in sorted(rows.items()):
    avg = lambda k: sum(x.get(k, 0) for x in r) / len(r)
    f = lambda t: f"{int(t) // 60}:{int(t) % 60:02d}"
    print(f"{h:10}{s}   {sum(x['ok'] for x in r)}/{len(r)}   {f(avg('t'))} ({f(min(x['t'] for x in r))}~{f(max(x['t'] for x in r))})  {avg('midboss'):5.0f}  {avg('elite'):4.0f}  {avg('boss'):4.0f}   {avg('hits'):.1f}  {avg('rev'):.1f}  {avg('ult'):4.1f}  {avg('first'):3.0f}s")
print(f"{sum(len(r) for r in rows.values())} runs, {len(bad)} error lines", *bad[:5], sep="\n  " if bad else " ")
