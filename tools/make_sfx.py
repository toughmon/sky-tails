"""효과음을 합성해서 assets/sfx/*.wav 로 저장한다 (외부 음원 없음).  python tools/make_sfx.py assets/sfx"""
import sys, wave
import numpy as np
SR = 32000; OUT = sys.argv[1]; rng = np.random.default_rng(7)

def t(d): return np.arange(int(SR * d)) / SR
def env(x, a=0.004, k=6.0):
    n = len(x); e = np.exp(-k * np.arange(n) / n); m = int(a * SR); e[:m] *= np.linspace(0, 1, m); e[-200:] *= np.linspace(1, 0, 200); return x * e
def sweep(d, f0, f1, shape="sin"):
    f = np.geomspace(f0, f1, int(SR * d)); p = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(p) if shape == "sin" else 2 / np.pi * np.arcsin(np.sin(p)) if shape == "tri" else np.tanh(3 * np.sin(p))
def lp(x, fc):
    fc = np.broadcast_to(fc, x.shape); a = 1 - np.exp(-2 * np.pi * fc / SR); y = np.empty_like(x); s = 0.0
    for i in range(len(x)): s += a[i] * (x[i] - s); y[i] = s
    return y
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def mix(*xs):
    n = max(len(x) for x in xs); o = np.zeros(n)
    for x in xs: o[:len(x)] += x
    return o
def later(x, d): return np.r_[np.zeros(int(SR * d)), x]
def chord(notes, d, gap=0.06, k=5):
    return mix(*[later(env(np.sin(2 * np.pi * f * t(d)) + 0.3 * np.sin(4 * np.pi * f * t(d)), k=k), i * gap) for i, f in enumerate(notes)])
def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    print(f"{name:10s} {len(x)/SR:.2f}s peak={peak} rms={np.sqrt((x**2).mean()):.3f}")

boom = lambda d, f: env(mix(lp(noise(d), np.geomspace(3500, 180, int(SR * d))) * 1.6, sweep(d, f, 32) * 0.9), k=6)
save("shot", env(mix(sweep(0.07, 900, 380, "tri") * 0.5, lp(noise(0.07), 2600) * 0.7), k=7), 0.30)
save("hit", env(mix(sweep(0.05, 420, 190, "tri"), lp(noise(0.05), 4000) * 0.4), k=7), 0.28)
save("boom", boom(0.45, 150), 0.62)
save("bigboom", mix(boom(1.3, 110), later(boom(0.9, 80), 0.22), later(boom(0.7, 90), 0.5)), 0.85)
save("graze", env(mix(lp(noise(0.12), np.geomspace(1500, 7000, int(SR * .12))) * 0.5, sweep(0.12, 1500, 2600) * 0.35), k=5), 0.34)
save("switch", env(mix(lp(noise(0.26), np.geomspace(700, 5200, int(SR * .26))), sweep(0.26, 330, 990, "tri") * 0.35), 0.03, 4), 0.42)
save("item", chord([784, 1175], 0.22, 0.06), 0.42)
save("power", chord([523, 659, 784, 1047], 0.3, 0.06), 0.48)
save("star", env(np.sin(2 * np.pi * 1760 * t(0.09)) + 0.4 * np.sin(2 * np.pi * 2637 * t(0.09)), k=6), 0.18)
save("hurt", env(mix(sweep(0.4, 330, 70, "sq") * 0.6, lp(noise(0.4), 1200)), k=5), 0.62)
save("shield", env(mix(sweep(0.4, 1400, 500), sweep(0.4, 2100, 760) * 0.5, lp(noise(0.4), 5000) * 0.2), k=6), 0.45)
save("ready", chord([440, 554, 659, 880], 0.5, 0.07, 4), 0.46)
save("warn", mix(env(sweep(0.28, 620, 600, "tri"), k=2), later(env(sweep(0.28, 620, 600, "tri"), k=2), 0.36)), 0.34)
d = 3.0; n = lp(noise(d), 900 + 500 * np.sin(2 * np.pi * 7 * t(d))); r = np.minimum(1, np.minimum(t(d) / 0.12, (d - t(d)) / 0.5))
save("breath", (n * 1.4 + lp(noise(d), 160) * 2.2 + np.sin(2 * np.pi * 62 * t(d)) * 0.35) * r, 0.70)
save("clear", chord([523, 659, 784, 1047, 1319], 0.9, 0.12, 4), 0.52)
save("fail", chord([392, 330, 262, 196], 0.7, 0.18, 4), 0.46)
save("ui", env(sweep(0.06, 700, 900, "tri"), k=6), 0.30)
# --- 캐릭터별 기본 공격과 궁극기
save("shot_wind", env(mix(lp(noise(0.10), np.geomspace(5200, 1400, int(SR * .10))) * 0.8, sweep(0.10, 1500, 700) * 0.18), 0.008, 6), 0.26)
save("shot_magic", env(mix(sweep(0.12, 1250, 1700) * 0.4, sweep(0.12, 1880, 2500) * 0.22, lp(noise(0.12), 3000) * 0.25), k=7), 0.24)
save("shot_leaf", env(mix(lp(noise(0.16), np.geomspace(1200, 4200, int(SR * .16))) * (0.6 + 0.4 * np.sin(2 * np.pi * 26 * t(0.16))), sweep(0.16, 520, 780, "tri") * 0.16), 0.02, 5), 0.30)
d = 3.0; r = np.minimum(1, np.minimum(t(d) / 0.15, (d - t(d)) / 0.6))
gust = lp(noise(d), 1500 + 900 * np.sin(2 * np.pi * 1.7 * t(d))) * 1.1 * r
save("rain", mix(gust, *[later(env(sweep(0.16, 2600, 900) * 0.30, k=6), x) for x in np.arange(0.05, 2.7, 0.11)]), 0.60)
save("meteor", mix(env(mix(sweep(0.5, 1300, 180) * 0.3, lp(noise(0.5), np.geomspace(3800, 500, int(SR * .5)))), 0.05, 2), later(boom(0.7, 90), 0.42)), 0.72)
save("spirit", mix(chord([392, 587, 784, 1175], 1.2, 0.10, 3), env(lp(noise(1.2), 1800) * 0.35, 0.25, 3)), 0.52)
# 새 적과 보스
save("zap", mix(env(mix(lp(noise(0.42), np.geomspace(9000, 700, int(SR * .42))), sweep(0.42, 1900, 90, "sq") * 0.4), 0.002, 7), later(boom(0.4, 95), 0.03) * 0.6), 0.62)
save("tick", mix(env(sweep(0.05, 2300, 1500, "tri"), k=9), later(env(sweep(0.06, 980, 640, "tri"), k=8), 0.03)), 0.42)
save("freeze", env(mix(sweep(0.7, 1500, 210), sweep(0.7, 2240, 330) * 0.5, lp(noise(0.7), 3200) * 0.2), 0.01, 3), 0.48)
save("roar", env(mix(sweep(1.1, 150, 62, "sq") * 0.7, lp(noise(1.1), np.geomspace(1500, 260, int(SR * 1.1))) * 1.3, np.sin(2 * np.pi * 47 * t(1.1)) * 0.5), 0.07, 3), 0.78)
save("slam", mix(boom(0.6, 120), env(lp(noise(0.25), 900), k=8) * 0.7), 0.70)
