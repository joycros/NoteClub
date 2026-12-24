#!/usr/bin/env python3
"""Örnek gezi notunun resmini çizer: assets/ornek/gezi.jpg (kendi çizimimiz)."""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

K = 3
W, H = 1200, 750
random.seed(7)
ust, orta, alt = np.array([68, 60, 128]), np.array([244, 143, 120]), np.array([255, 214, 150])
g = np.zeros((H * K, 1, 3))
for y in range(H * K):
    t = y / (H * K) / .72
    g[y, 0] = ust + (orta - ust) * min(1, t * 1.6) if t < .625 else orta + (alt - orta) * min(1, (t - .625) / .375)
im = Image.fromarray(np.repeat(g, W * K, 1).astype('uint8'))
c = ImageDraw.Draw(im)
s = lambda *a: [v * K for v in a]
# güneş ve ışığı
isik = Image.new('RGB', im.size, (0, 0, 0))
ImageDraw.Draw(isik).ellipse(s(660, 330, 1000, 670), fill=(110, 80, 40))
isik = isik.resize((W // 4, H // 4)).filter(ImageFilter.GaussianBlur(22)).resize(im.size)
im = Image.fromarray(np.clip(np.array(im).astype(int) + np.array(isik), 0, 255).astype('uint8'))
c = ImageDraw.Draw(im)
c.ellipse(s(770, 430, 890, 550), fill=(255, 240, 205))


def tepe(taban, yuk, renk, tohum):
    r = random.Random(tohum)
    f = [(r.uniform(.6, 2.6), r.uniform(0, 6), r.uniform(.3, 1)) for _ in range(5)]
    p = [(x * K, (taban - yuk * sum(a * math.sin(x / W * 6 * w + q) for w, q, a in f) / 3) * K) for x in range(0, W + 8, 8)]
    c.polygon(p + s(W, H) and p + [(W * K, H * K), (0, H * K)], fill=renk)


def baca(x, y, h, renk, golge, sapka):
    e = h * .24
    g = lambda t: e * (.45 + .55 * t ** 1.4)
    sol = [((x - g(t / 20)) * K, (y - h + h * t / 20) * K) for t in range(21)]
    sag = [((x + g(t / 20)) * K, (y - h + h * t / 20) * K) for t in range(21)]
    c.polygon(sol + sag[::-1], fill=renk)
    ort = [((x + g(t / 20) * .25) * K, (y - h + h * t / 20) * K) for t in range(21)]
    c.polygon(ort + sag[::-1], fill=golge)
    c.polygon(s(x - e * .78, y - h * .98) + s(x - e * .1, y - h * 1.28) + s(x + e * .74, y - h * .99) + s(x + e * .3, y - h * .93) + s(x - e * .5, y - h * .92), fill=sapka)


def balon(x, y, r, a, b):
    kutu = s(x - r, y - r, x + r, y + r)
    c.ellipse(kutu, fill=a)
    c.polygon(s(x - r * .87, y + r * .5) + s(x + r * .87, y + r * .5) + s(x + r * .2, y + r * 1.45) + s(x - r * .2, y + r * 1.45), fill=a)
    for k in (-.62, 0, .62):
        e = r * .2
        n = [((x + (k * r + d * e) * math.sqrt(max(0, 1 - (t / 10) ** 2)) ) * K, (y + r * t / 10) * K) for d, ts in ((-1, range(-10, 6)), (1, range(5, -11, -1))) for t in ts]
        c.polygon(n, fill=b)
        al = [(x + (k * r - e) * .86, y + r * .5), (x + (k * r + e) * .86, y + r * .5), (x + k * r * .2 + e * .2, y + r * 1.45), (x + k * r * .2 - e * .2, y + r * 1.45)]
        c.polygon([(p * K, q * K) for p, q in al], fill=b)
    for d in (-.16, .16):
        c.line(s(x + d * r, y + r * 1.45, x + d * r * .8, y + r * 1.75), fill=(70, 45, 50), width=K * 2)
    c.rounded_rectangle(s(x - r * .17, y + r * 1.72, x + r * .17, y + r * 1.98), radius=K * 3, fill=(96, 60, 52))


tepe(545, 40, (201, 120, 122), 3)
balon(900, 190, 34, (255, 214, 130), (232, 120, 96))
balon(560, 130, 26, (255, 236, 214), (214, 108, 120))
balon(1080, 300, 22, (240, 130, 110), (255, 222, 170))
tepe(590, 34, (176, 98, 108), 9)
for x, y, h in ((90, 640, 150), (170, 650, 110), (1010, 650, 130), (1090, 660, 180), (1160, 655, 120), (450, 640, 84), (510, 644, 104)):
    baca(x, y, h, (222, 160, 136), (193, 124, 112), (140, 82, 88))
tepe(640, 22, (150, 82, 92), 4)
balon(300, 210, 92, (226, 84, 78), (255, 208, 120))
balon(705, 260, 56, (92, 150, 190), (245, 240, 225))
for x, y, h in ((330, 720, 190), (420, 735, 260), (880, 740, 230), (790, 730, 150), (30, 740, 210)):
    baca(x, y, h, (236, 178, 146), (206, 138, 118), (150, 88, 90))
tepe(712, 14, (112, 62, 78), 12)
im = im.resize((W, H), Image.LANCZOS)
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'ornek', 'gezi.jpg'), quality=84, optimize=True)
