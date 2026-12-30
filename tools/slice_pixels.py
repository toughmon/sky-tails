"""픽셀 시트(art_source/pixel/*.webp) -> 게임용 PNG(assets/).

    uv venv v && uv pip install --python v/bin/python pillow numpy scipy
    v/bin/python tools/slice_pixels.py art_source/pixel assets [heroes enemies effects ui scenery icon]

시트의 '픽셀'은 2~4px 로 크기가 제각각이라 그대로 쓰면 번져 보인다. 그래서 모든 그림을
게임의 픽셀 하나(기준 화면 720 에서 2px)에 맞는 크기로 줄이고 색 수와 알파를 정리해 다시 찍는다.
width 인자는 모두 기준 화면(720 폭)에서의 표시 폭이다.
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from scipy.cluster.vq import kmeans2

SRC, OUT = sys.argv[1], sys.argv[2]
T = 2                       # 게임 픽셀 하나의 크기(기준 화면 px)
FLAP_PAD = 7                # 날갯짓 셰이더가 열을 위아래로 옮길 여유
SHEET = {"char": "pixel-characters-v10", "enemy": "pixel-enemies-bosses-v10", "fx": "pixel-skills-effects-v10",
         "ui": "pixel-ui-icons-v10", "set": "pixel-asset-sheet-v9", "mock": "style-d-pixel-v8"}
A = {k: np.asarray(Image.open(f"{SRC}/{v}.webp").convert("RGB")).astype(float) for k, v in SHEET.items()}
BG = {k: np.median(np.r_[v[:12].reshape(-1, 3), v[:, :12].reshape(-1, 3)], axis=0) for k, v in A.items()}
BG["mock"] = np.median(A["mock"][560:700, 330:350].reshape(-1, 3), axis=0)      # 목업의 하늘색


def crop(sheet, box):
    """시트 밖으로 나가는 부분은 배경색으로 채운다."""
    x0, y0, x1, y1 = map(int, box); a = A[sheet]
    o = np.tile(BG[sheet], (y1 - y0, x1 - x0, 1))
    cx0, cy0, cx1, cy1 = max(x0, 0), max(y0, 0), min(x1, a.shape[1]), min(y1, a.shape[0])
    o[cy0 - y0:cy1 - y0, cx0 - x0:cx1 - x0] = a[cy0:cy1, cx0:cx1]
    return o


def key(a, B, tol=24, hole=70):
    """배경색 영역(바깥 + 넓은 구멍)을 뺀 마스크. 테두리의 밝은 번짐 1px 도 깎는다."""
    bg = np.abs(a - B).max(2) < tol
    lab, n = ndi.label(bg)
    edge = set(np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])) - {0}
    size = ndi.sum(bg, lab, range(1, n + 1)) if n else []
    out = np.isin(lab, list(edge | {i + 1 for i, s in enumerate(size) if s > hole}))
    return ndi.binary_erosion(~out, border_value=1)


def largest(m, keep=1, join=1):
    lab, n = ndi.label(ndi.binary_dilation(m, iterations=join))
    if n == 0:
        return m
    order = np.argsort(ndi.sum(m, lab, range(1, n + 1)))[::-1][:keep] + 1
    return m & np.isin(lab, order)


def pixelate(a, m, w, colors=30, levels=(1.0,), sharp=0.7, halo=None, h=None):
    """a(RGB), m(0~1 알파)를 폭 w 게임 픽셀로 다시 찍는다. levels: 허용할 알파 단계."""
    w = max(1, round(w)); h = h or max(1, round(a.shape[0] * w / a.shape[1])); m = m.astype(float)
    f = Image.BOX if a.shape[1] / w > 1.7 else Image.LANCZOS
    r = lambda c: np.asarray(Image.fromarray(c.astype("float32"), mode="F").resize((w, h), f))
    al = r(m).clip(0, 1); rgb = np.dstack([r(a[..., i] * m) for i in range(3)]) / np.maximum(al, 0.04)[..., None]
    rgb = (rgb + sharp * (rgb - np.dstack([ndi.gaussian_filter(rgb[..., i], 0.9) for i in range(3)]))).clip(0, 255)
    lv = np.r_[0.0, sorted(levels)]; q = lv[np.abs(al[..., None] - lv).argmin(2)]
    if len(levels) == 1:
        q = np.where(al >= 0.5, levels[0], 0.0)
    if halo is not None:            # 외곽에 남은 배경색 비슷한 픽셀을 지운다
        for _ in range(2):
            rim = (q > 0) & ndi.binary_dilation(q == 0, structure=np.ones((3, 3)))
            q = np.where(rim & (np.abs(rgb - halo).max(2) < 58), 0.0, q)
    on = q > 0; p = rgb[on]
    if len(p) > colors * 3:
        np.random.seed(1); c, lab = kmeans2(p, colors, minit="++", iter=16); rgb[on] = c[lab]
    o = np.zeros((h, w, 4), "uint8"); o[..., :3] = rgb.clip(0, 255); o[..., 3] = q * 255; o[~on] = 0
    return o


def trim(o, pad=0):
    ys, xs = np.where(o[..., 3] > 0); c = o[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return np.pad(c, ((pad, pad), (pad, pad), (0, 0)))


def vpad(o, n=FLAP_PAD):
    return np.pad(o, ((n, n), (0, 0), (0, 0)))


def save(path, o, up=1):
    os.makedirs(os.path.dirname(f"{OUT}/{path}"), exist_ok=True)
    im = Image.fromarray(o, "RGBA")
    if up > 1:
        im = im.resize((im.width * up, im.height * up), Image.NEAREST)
    im.save(f"{OUT}/{path}.png", optimize=True); print(f"{path:22s} {im.width}x{im.height}")


def solid(sheet, box, width, path=None, keep=1, tol=24, wipe=(), pad=0, colors=30, join=1, hole=70):
    """단단한 물체: 배경을 빼고 가장 큰 덩어리만."""
    a = crop(sheet, box); m = key(a, BG[sheet], tol, hole)
    for l, t, r, b in wipe:
        m[max(t - box[1], 0):max(b - box[1], 0), max(l - box[0], 0):max(r - box[0], 0)] = False
    if keep:
        m = largest(m, keep, join)
    ys, xs = np.where(m); a, m = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1], m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    o = pixelate(a, m, width / T, colors, halo=BG[sheet] if sheet in ("char", "enemy", "set") else None)
    if pad:
        o = vpad(o, pad)
    if path:
        save(path, o)
    return o


def glow(sheet, box, width, path=None, turn=0, levels=(0.35, 0.7, 1.0), cut=0.10, colors=30, main=False, mask=None, fill=False):
    """발광 이펙트: 어두운 배경을 빼서 알파를 역산한다. turn: 진행 방향을 위로 돌리는 각도(반시계, 도)."""
    a = crop(sheet, box); B = BG[sheet]
    al = np.clip(((a - B) / (255 - B)).max(2), 0, 1); al = np.clip((al - cut) / (0.62 - cut), 0, 1)
    if main:
        al = al * ndi.binary_dilation(largest(al > 0.35, 1, 2), iterations=3)
    if mask is not None:
        al = al * mask(*np.mgrid[:a.shape[0], :a.shape[1]])
    if fill:                        # 배경만큼 어두운 속까지 불투명하게
        al = np.where(ndi.binary_fill_holes(al > 0.3), 1.0, al)
    al3 = al[..., None]; c = np.clip((a - (1 - al3) * B) / np.maximum(al3, 0.05), 0, 255)
    if turn:
        im = Image.fromarray(np.dstack([c * al3, al * 255]).clip(0, 255).astype("uint8"), "RGBA").rotate(turn, Image.BICUBIC, expand=True)
        z = np.asarray(im).astype(float); al = z[..., 3] / 255; c = z[..., :3] / np.maximum(al, 0.05)[..., None]
    ys, xs = np.where(al > 0.3); s = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    o = pixelate(c[s].clip(0, 255), al[s], width / T, colors, levels)
    if path:
        save(path, o)
    return o


def outline(path, color=(8, 44, 56)):
    """밝은 하늘에서도 보이도록 어두운 테두리 1픽셀을 두른다."""
    p = np.pad(np.asarray(Image.open(f"{OUT}/{path}.png")), ((1, 1), (1, 1), (0, 0))); on = p[..., 3] > 0
    p[ndi.binary_dilation(on) & ~on] = (*color, 255); save(path, p)


def despeck(path, dark=(16, 14, 30)):
    """어두운 그림의 윤곽에 남은 밝은 회색 점을 외곽선 색으로 덮는다."""
    p = np.asarray(Image.open(f"{OUT}/{path}.png")).copy()
    for _ in range(2):
        c = p[..., :3].astype(int); on = p[..., 3] > 0
        rim = on & ndi.binary_dilation(~on, structure=np.ones((3, 3)))
        p[rim & (c.min(2) > 96) & (c.max(2) - c.min(2) < 60)] = (*dark, 255)
    save(path, p)


def recolor(path, new, f):
    p = np.asarray(Image.open(f"{OUT}/{path}.png")).astype(float) / 255
    rgb = f(p[..., :3].max(2), p[..., 2], p[..., :3].mean(2))
    save(new, (np.dstack([np.clip(rgb, 0, 1), p[..., 3]]) * 255).round().astype("uint8"))


GRAY = lambda v, b, l: np.dstack([l * 0.75 + 0.02, l * 0.80 + 0.03, l * 0.95 + 0.05])
VIOLET = lambda v, b, l: np.dstack([0.42 * v + 0.58 * b, 0.26 * v + 0.74 * b, 0.95 * v + 0.05 * b])
CRIMSON = lambda v, b, l: np.dstack([1.18 * v + 0.02, 0.10 * v + 0.62 * l * l + 0.22 * b, 0.16 * v + 0.30 * b])
CYAN = lambda v, b, l: np.dstack([0.10 + 0.90 * b, 0.70 * v + 0.30 * b, 0.90 * v + 0.10 * b])


# ---------------------------------------------------------------- 캐릭터
def heroes():
    """그림의 정중앙이 기수의 몸통(= 피격 코어)이 되도록 자르므로 게임에서 위치를 맞출 필요가 없다."""
    # 이름: (시트, 표시 배율, 반폭, 반높이, {자세: 시트에서 기수 몸통의 위치})
    H = {
        "knight": ("set", 0.84, 134, 158, {"": (394, 298), "_l": (630, 280), "_r": (854, 280)}),
        "knight_front": ("char", 0.90, 128, 134, {"": (174, 151)}),
        "archer": ("char", 0.78, 128, 118, {"": (175, 372), "_l": (455, 372), "_r": (752, 372)}),
        "mage": ("char", 0.78, 130, 100, {"": (178, 582), "_l": (468, 582), "_r": (780, 582)}),
        "druid": ("char", 0.68, 156, 122, {"": (181, 790), "_l": (490, 790), "_r": (775, 790)}),
    }
    for n, (sheet, s, hw, hh, pose) in H.items():
        for tag, (cx, cy) in pose.items():
            a = crop(sheet, (cx - hw, cy - hh, cx + hw, cy + hh)); m = largest(key(a, BG[sheet]))
            save(f"sprites/{n}{tag}", vpad(pixelate(a, m, 2 * hw * s / T, 36, halo=BG[sheet])))
    # 궁극기 자세: 주변의 불꽃·바람까지 남긴다. 기사는 게임이 직접 브레스를 그리므로 필요 없다
    U = {"archer": (0.78, (1438, 380), (1296, 218, 1584, 481), ()), "mage": (0.78, (1437, 594), (1278, 440, 1594, 678), (1398, 436, 1474, 482)),
         "druid": (0.68, (1482, 812), (1338, 680, 1634, 926), ())}
    for n, (s, (cx, cy), (x0, y0, x1, y1), wipe) in U.items():
        w = max(cx - x0, x1 - cx); h = max(cy - y0, y1 - cy)
        a = crop("char", (cx - w, cy - h, cx + w, cy + h)); m = key(a, BG["char"], 26, 30)
        if wipe:
            m[max(wipe[1] - cy + h, 0):wipe[3] - cy + h, wipe[0] - cx + w:wipe[2] - cx + w] = False
        lab, k = ndi.label(ndi.binary_dilation(m, iterations=1)); big = largest(m)
        for i, (my, mx) in enumerate(ndi.center_of_mass(m, lab, range(1, k + 1)), 1):
            if not (y0 + 6 < my + cy - h < y1 - 34 and x0 < mx + cx - w < x1):
                m[(lab == i) & ~big] = False
        save(f"sprites/{n}_ult", vpad(pixelate(a, m, 2 * w * s / T, 40, halo=BG["char"])))
    solid("set", (1444, 296, 1526, 392), 72, "sprites/baby", pad=4)
    for n, box, w in [("bird", (1212, 1016, 1320, 1110), 66), ("imp", (1348, 998, 1484, 1116), 74), ("sprout", (1515, 996, 1618, 1114), 58)]:
        solid("char", box, w, f"sprites/{n}", pad=4)
    for n, (cx, cy) in {"knight": (174, 150), "archer": (175, 345), "mage": (179, 550), "druid": (181, 762)}.items():
        a = crop("char", (cx - 50, cy - 50, cx + 50, cy + 50))
        save(f"ui/face_{n}", pixelate(a, key(a, BG["char"]), 48, 32, halo=BG["char"]))


# ---------------------------------------------------------------- 적
def enemies():
    solid("enemy", (56, 78, 302, 246), 126, "sprites/gargoyle", pad=FLAP_PAD)
    solid("enemy", (360, 55, 550, 266), 112, "sprites/harpy", pad=FLAP_PAD)
    solid("enemy", (606, 52, 836, 276), 122, "sprites/phoenix", pad=FLAP_PAD)
    solid("enemy", (886, 70, 1042, 266), 104, "sprites/rune_orb")
    solid("enemy", (1098, 68, 1290, 280), 132, "sprites/beetle")
    solid("enemy", (34, 746, 320, 1100), 336, "sprites/airship", colors=40)
    solid("enemy", (1312, 54, 1596, 300), 156, "sprites/goblin", pad=FLAP_PAD)
    solid("enemy", (1612, 50, 1780, 274), 104, "sprites/ice_spirit")
    solid("enemy", (1824, 76, 1998, 270), 108, "sprites/balloon")
    solid("enemy", (44, 340, 504, 700), 336, "sprites/gargoyle_king", colors=36, pad=FLAP_PAD, hole=8)
    solid("enemy", (514, 316, 1066, 698), 350, "sprites/storm_harpy", colors=40, pad=FLAP_PAD)
    solid("enemy", (1100, 376, 1370, 694), 290, "sprites/lava_beetle", colors=40)
    solid("enemy", (1430, 338, 1764, 698), 336, "sprites/rune_golem", colors=40, hole=8)
    solid("enemy", (314, 734, 772, 1102), 500, "sprites/fire_dragon", colors=44, pad=FLAP_PAD, hole=8)
    solid("enemy", (768, 728, 1054, 1102), 372, "sprites/clock_golem", colors=44, hole=8)
    for n in ("rune_golem", "clock_golem", "lava_beetle", "fire_dragon"):
        despeck("sprites/" + n)
    outline("sprites/goblin", (34, 8, 10))      # 협곡 배경과 색이 비슷하다
    # 화룡의 주황은 협곡 배경과 겹치므로 진홍으로 옮기고 테두리를 두른다
    recolor("sprites/fire_dragon", "sprites/fire_dragon", CRIMSON)
    outline("sprites/fire_dragon", (30, 4, 14))
    # 하늘고래 3페이즈: 껍질 중심축과 꼬리 끝이 겹치도록 같은 기준점으로 자른다
    s, hw, hh, cy = 1.75, 164, 222, 946
    for i, (cx, x0, x1) in enumerate([(1225, 1064, 1380), (1535, 1381, 1690), (1849, 1690, 2016)], 1):
        a = crop("enemy", (cx - hw, cy - hh, cx + hw, cy + hh)); m = key(a, BG["enemy"], *((24, 60) if i < 3 else (46, 10)))      # 불꽃 사이의 배경까지 뺀다
        m[:, :max(x0 - (cx - hw), 0)] = False; m[:, x1 - (cx - hw):] = False
        m = largest(m, 1, 2) if i < 3 else m
        save(f"sprites/whale{i}", vpad(pixelate(a, m, 2 * hw * s / T, 44, halo=BG["enemy"])))
    # 껍질 포탑: 비행선 발리스타를 아래로 돌려 쓴다
    a = crop("enemy", (36, 992, 100, 1046)); m = key(a, BG["enemy"]); m[:, 52:] = False
    z = np.rot90(np.dstack([a, m * 255.0]), 1)
    save("sprites/turret", trim(pixelate(z[..., :3], z[..., 3] > 128, 36, 20, halo=BG["enemy"])))


# ---------------------------------------------------------------- 이펙트 / 아이템
def effects():
    glow("fx", (62, 736, 252, 914), 26, "fx/bolt", turn=225, main=True, levels=(1.0,))
    recolor("fx/bolt", "fx/bolt_cyan", CYAN)
    glow("fx", (898, 172, 994, 326), 24, "fx/arrow", turn=150, main=True, levels=(1.0,)); outline("fx/arrow")
    glow("fx", (296, 746, 512, 886), 62, "fx/gale", turn=90, main=True, levels=(1.0,)); outline("fx/gale")
    glow("fx", (562, 742, 732, 914), 28, "fx/shard", turn=43, main=True, levels=(0.7, 1.0))
    glow("fx", (818, 734, 976, 912), 22, "fx/leaf", turn=40, main=True, levels=(1.0,))
    glow("fx", (1156, 92, 1332, 318), 104, "fx/meteor", turn=212, main=True, fill=True,
         mask=lambda y, x: ((y + 1.15 * x < 275) | (y > 110) & (x < 112)) & ~((x > 118) & (y < 62)))
    glow("fx", (1686, 32, 1786, 172), 58, "fx/spirit", main=True, levels=(0.7, 1.0))
    glow("fx", (1546, 746, 1702, 908), 100, "fx/boom0", levels=(1.0,))
    glow("fx", (1742, 702, 1988, 924), 170, "fx/boom1", levels=(1.0,))
    # 큰 폭발이 가운데부터 식어 꺼지는 장면
    p = np.asarray(Image.open(f"{OUT}/fx/boom1.png")).astype(float); h, w = p.shape[:2]
    yy, xx = np.mgrid[:h, :w]; r = np.hypot((xx - w * 0.52) / w, (yy - h * 0.55) / h) * 2
    noise = ndi.zoom(np.random.default_rng(3).random((h // 4 + 1, w // 4 + 1)), 4, order=0)[:h, :w]
    p[..., 3] *= r + noise * 0.42 > 0.62; p[..., :3] *= (0.92, 0.62, 0.45); save("fx/boom2", p.clip(0, 255).astype("uint8"))
    glow("fx", (1050, 942, 1232, 1104), 120, "fx/boom3", levels=(0.7, 1.0), cut=0.16)
    for i in range(3):
        recolor(f"fx/boom{i}", f"fx/boom{i}_violet", VIOLET)
    recolor("fx/boom3", "fx/boom3_violet", lambda v, b, l: np.dstack([v * 0.72, v * 0.66, v]))
    glow("fx", (78, 954, 216, 1100), 64, "fx/spark", levels=(0.7, 1.0))
    glow("fx", (1776, 948, 1962, 1106), 150, "fx/swirl", levels=(0.7, 1.0))
    recolor("fx/swirl", "fx/swirl", lambda v, b, l: np.dstack([v * 0.55 + 0.1, v * 0.5 + 0.5, v * 0.4 + 0.6]))
    glow("fx", (606, 414, 894, 706), 260, "fx/heal")
    glow("fx", (1500, 416, 1834, 706), 300, "fx/crystal", levels=(1.0,))
    glow("fx", (1306, 746, 1468, 912), 110, "fx/warning", levels=(0.7, 1.0))
    # 방벽: 속은 비치고 테두리만 또렷하게
    glow("fx", (194, 428, 462, 692), 208, "fx/shield", levels=(0.12, 0.7, 1.0),
         mask=lambda y, x: np.where(np.hypot(x - 134, y - 132) < 104, 0.16, 1.0) * (np.hypot(x - 134, y - 132) < 130))
    # 적 마법탄: 핵은 희게, 테는 어둡게 해서 어떤 배경에서도 읽히게 한다
    o = solid("set", (1756, 994, 1860, 1100), 36); h, w = o.shape[:2]
    yy, xx = np.mgrid[:h, :w]; r = np.hypot(xx - (w - 1) / 2, yy - (h - 1) / 2) / (w / 2)
    rgb = o[..., :3].astype(float); k = np.clip((0.46 - r) / 0.2, 0, 1)[..., None]; e = (r > 0.84)[..., None]
    rgb = np.where(e, np.array([96, 0, 70.0]), rgb * (1 - k) + np.array([255, 232, 248.0]) * k)
    save("fx/enemy_orb", np.dstack([rgb, np.where(r < 1.02, 255, 0)]).astype("uint8"))
    solid("ui", (296, 498, 432, 644), 36, "fx/star")
    solid("ui", (690, 508, 826, 646), 58, "fx/item_p")
    solid("ui", (440, 862, 562, 1010), 54, "fx/item_s", tol=30)
    solid("ui", (1880, 466, 2012, 646), 56, "fx/item_b", keep=0, tol=25)
    solid("fx", (1550, 960, 1706, 1104), 56, "fx/item_h")


# ---------------------------------------------------------------- UI
def _erase(a, x0, x1, src):
    """x0~x1 열을 src 열로 덮어 글자나 아이콘을 지운다."""
    b = a.copy(); b[:, x0:x1] = ndi.median_filter(a[:, src - 3:src + 4], (1, 7, 1))[:, 3:4]
    return b


def ui():
    B = BG["ui"]
    for n, box in {"orange": (46, 150, 214, 284), "blue": (228, 150, 398, 284), "green": (412, 150, 582, 284)}.items():
        a = crop("ui", box); m = largest(key(a, B, 20)); ys, xs = np.where(m)
        s = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; a, m = a[s], m[s]
        a = _erase(a, 22, a.shape[1] - 22, 20)
        save(f"ui/btn_{n}", pixelate(a, m, 40, 14, h=30), up=T)
    recolor("ui/btn_blue", "ui/btn_gray", GRAY)
    for n, x in {"bronze": 598, "silver": 234, "gold": 416}.items():
        a = crop("ui", (x, 838, x + 170, 1034)); m = key(a, B, 34); ys, xs = np.where(m)
        s = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; a = a[s]; h, w = a.shape[:2]
        yy, xx = np.mgrid[:h, :w]; edge = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)) < 17
        o = pixelate(a, edge, 40, 12, h=46)
        fill = np.zeros_like(o); fill[1:-1, 1:-1] = (13, 22, 46, 240)
        o = np.where(o[..., 3:] > 0, o, fill); save(f"ui/frame_{n}", o, up=T)
    a = crop("ui", (920, 170, 1110, 265)); m = largest(key(a, B, 14, 1e9)); ys, xs = np.where(m)
    s = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; a, m = a[s], m[s]
    empty = a.copy(); w = a.shape[1]; empty[:, 12:w - 12] = a[:, w - 40:w - 39]
    save("ui/gauge_frame", pixelate(empty, m, 46, 12), up=T)
    a = crop("ui", (742, 186, 890, 248)); save("ui/gauge_fill", pixelate(a, np.ones(a.shape[:2]), 74, 10, h=12), up=T)
    recolor("ui/gauge_fill", "ui/gauge_fill_cyan", CYAN)
    solid("ui", (1120, 168, 1220, 268), 44, "ui/heart"); solid("ui", (1228, 168, 1326, 268), 44, "ui/heart_empty", tol=10)
    solid("ui", (1336, 160, 1432, 274), 60, "ui/pause", tol=12)
    solid("ui", (1438, 170, 1522, 264), 52, "ui/gear")
    solid("ui", (1386, 886, 1446, 970), 44, "ui/lock", tol=30)
    solid("mock", (486, 26, 584, 110), 62, "ui/combo")
    a = crop("mock", (452, 1936, 520, 2020)); m = largest((a[..., 0] > 150) & (a[..., 2] < 170)); save("ui/flame", trim(pixelate(a, ndi.binary_dilation(m, iterations=2), 23, 16)))


# ---------------------------------------------------------------- 배경
def mock_piece(box, keep=1, tol=30, off=None, on=None, tex=0.3125):
    """목업(1152 폭)에서 하늘을 빼고 한 덩어리를 떼어 낸다. off/on: (y, x) -> 강제로 빼거나 넣을 곳."""
    a = crop("mock", box); m = key(a, BG["mock"], tol, 200); yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
    yy += box[1]; xx += box[0]
    if off:
        m &= ~off(yy, xx)
    if on:
        m |= on(yy, xx)
    return trim(pixelate(a, largest(m, keep), a.shape[1] * tex, 40, sharp=0.35))


def paste(dst, o, x, y, tint=(1, 1, 1), mix=None):
    """세로로 이어지는 dst 에 o 를 찍는다. mix: (하늘색, 섞는 비율) - 멀리 있는 것처럼 흐리게."""
    h, w = o.shape[:2]; H, W = dst.shape[:2]
    for j in range(h):
        x0, x1 = max(x, 0), min(x + w, W); r = o[j, x0 - x:x1 - x]; on = r[:, 3] > 0
        c = r[on, :3] * np.array(tint)
        if mix:
            c = c * (1 - mix[1]) + mix[0] * mix[1]
        dst[(y + j) % H, x0:x1][on] = c.clip(0, 255)


def repaint(n, colors, sat, gain, flat=5):
    """기존 배경(assets 의 세로 반복 그림)을 픽셀로: 잔 디테일을 뭉개고 색 수를 줄인다."""
    im = Image.open(f"{SRC}/../stage{n}_loop.webp").convert("RGB"); h = round(im.height / T)
    a = np.asarray(im.resize((360, h), Image.BOX)).astype(float)
    a = np.dstack([ndi.median_filter(a[..., i], flat, mode="wrap") * 0.65 + a[..., i] * 0.35 for i in range(3)])
    l = a.mean(2, keepdims=True); a = ((l + (a - l) * sat) * np.array(gain)).clip(0, 255)
    np.random.seed(1); p = a.reshape(-1, 3); c, _ = kmeans2(p[::7], colors, minit="++", iter=20)
    return c[((p[:, None] - c[None]) ** 2).sum(2).argmin(1)].reshape(a.shape)


def scenery():
    sky = BG["mock"]
    left = mock_piece((0, 440, 330, 1230),
        off=lambda y, x: (y < 488) & (x > 50) | (y < 456) | (y > 952) & (x > np.clip(194 - (y - 952) * 0.65, 161, 194)) & (y < 1165) | (x > 184) & (y > 1100),
        on=lambda y, x: (x >= 94) & (x < 158) & (y > 760) & (y < 1190))
    right = mock_piece((840, 825, 1152, 1660), off=lambda y, x: (y < 870) & (x < 980), on=lambda y, x: (x >= 1076) & (x < 1138) & (y > 1130) & (y < 1620))
    clouds = [mock_piece((8, 1428, 312, 1570), tol=22), mock_piece((905, 720, 1140, 826), tol=22), mock_piece((822, 1640, 1034, 1732), tol=22)]
    for n, o in zip("abc", clouds):
        save(f"bg/cloud_{n}", o)
    big = mock_piece((8, 1428, 312, 1570), tol=22, tex=0.52); save("bg/cloud_d", big)
    # 1. 부유섬 유적: 목업의 섬·구름을 하늘색 위에 배치
    H = 1440; a = np.tile(sky, (H, 360, 1)); flip = lambda o: o[:, ::-1]; far = (sky, 0.55)
    for o, x, y in [(clouds[0], 190, 60), (big, -60, 330), (clouds[1], 230, 395), (clouds[2], 120, 560), (big, 230, 700), (clouds[1], -20, 800),
                    (clouds[0], 60, 1010), (clouds[2], 250, 1100), (big, -40, 1290), (clouds[1], 170, 1360)]:
        paste(a, o, x, y, mix=far)
    for o, y, side in [(left, 90, 0), (right, 420, 1), (flip(right), 780, 0), (flip(left), 1080, 1)]:
        paste(a, o, 0 if side == 0 else 360 - o.shape[1], y)
    save_bg("stage1", a)
    # 2, 3: 세로로 이어지는 기존 배경을 팩의 색(노을 주황 / 달밤 청보라)에 맞춰 다시 찍는다
    save_bg("stage2", repaint(2, 26, 1.12, (1.10, 0.98, 0.98)))
    save_bg("stage3", repaint(3, 26, 1.30, (0.95, 1.00, 1.22)))
    # 스테이지 카드 그림: v9 시트의 풍경화
    for i, (x, y) in enumerate([(57, 830), (349, 800), (639, 762)], 1):
        b = A["set"][y:y + 136, x:x + 240]; save(f"ui/card{i}", pixelate(b, np.ones(b.shape[:2]), 100, 40))


def save_bg(n, a):
    Image.fromarray(a.clip(0, 255).astype("uint8")).quantize(64, dither=Image.NONE).save(f"{OUT}/bg/{n}.png", optimize=True); print(f"bg/{n}  {a.shape[1]}x{a.shape[0]}")


def icon():
    o = np.asarray(Image.open(f"{OUT}/sprites/knight_front.png")); c = np.zeros((64, 64, 4), "uint8")
    c[..., :3] = BG["mock"]; c[..., 3] = 255; h, w = o.shape[:2]; o = o[h // 2 - 31:h // 2 + 33, w // 2 - 32:w // 2 + 32]
    c = np.where(o[..., 3:] > 0, o, c); save("ui/icon", c, up=8)


if __name__ == "__main__":
    only = set(sys.argv[3:])
    for f in (heroes, enemies, effects, ui, scenery, icon):
        if not only or f.__name__ in only:
            f()
