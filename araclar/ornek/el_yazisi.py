#!/usr/bin/env python3
"""Örnek çizimdeki el yazısını hazırlar: assets/ornek/el_yazisi.json

Yazılar bir el yazısı tipiyle (Caveat, OFL) dizilir, harflerin orta çizgisi
bulunup kalem hareketine çevrilir. Yalnız bu hazır çizgiler uygulamaya girer.

Kullanım: el_yazisi.py Caveat-500.ttf   (scikit-image gerekir)
"""
import glob, json, os, re, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from skimage.morphology import skeletonize

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
BOY = 260          # harflerin çizildiği büyüklük
BIRIM = 200        # kayıttaki büyüklük: bir harf boyu 200 birim
tip = ImageFont.truetype(sys.argv[1], BOY)
KOM = [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]


def harf(c):
    im = Image.new('L', (BOY * 2, BOY * 2), 0)
    ImageDraw.Draw(im).text((BOY // 2, BOY * 1.3), c, font=tip, fill=255, anchor='ls')
    isk = skeletonize(np.array(im) > 128)
    p = {(x, y) for y, x in zip(*np.nonzero(isk))}

    def kom(a):
        l = [(a[0] + dx, a[1] + dy) for dx, dy in KOM if (a[0] + dx, a[1] + dy) in p]
        # Köşegen komşu, düz komşudan da ulaşılıyorsa sayılmaz.
        duz = [b for b in l if b[0] == a[0] or b[1] == a[1]]
        return duz + [b for b in l if b not in duz and not any(abs(b[0] - d[0]) + abs(b[1] - d[1]) == 1 for d in duz)]

    k = {a: kom(a) for a in p}
    dugum = {a for a in p if len(k[a]) != 2}
    gecti, yol = set(), []
    for a in sorted(dugum, key=lambda a: (a[0], a[1])):
        for b in k[a]:
            if (a, b) in gecti:
                continue
            y = [a, b]
            gecti.add((a, b))
            while y[-1] not in dugum:
                s = [n for n in k[y[-1]] if n != y[-2]]
                if not s:
                    break
                y.append(s[0])
                if s[0] == a:
                    break
            gecti.add((y[-1], y[-2]))
            yol.append(y)
    kullanilan = {a for y in yol for a in y}
    for a in sorted(p - kullanilan):       # düğümsüz halkalar: o, 0
        if a in kullanilan:
            continue
        y = [a]
        while True:
            s = [n for n in k[y[-1]] if n not in kullanilan or (n == a and len(y) > 3)]
            kullanilan.add(y[-1])
            s = [n for n in s if len(y) < 2 or n != y[-2]]
            if not s:
                break
            y.append(s[0])
            if s[0] == a:
                break
        yol.append(y)
    # Uçlardaki kısa çıkıntılar kalemin izi değil, iskeletin kusuru.
    yol = [y for y in yol if not (len(y) < 14 and len(yol) > 1 and (len(k[y[0]]) == 1) != (len(k[y[-1]]) == 1))]
    # Kavşakta aynı yöne giden parçalar tek hareket olur.
    def yon(y, bas):
        a, b = (y[0], y[min(12, len(y) - 1)]) if bas else (y[-1], y[max(-13, -len(y))])
        v = np.array(b, float) - np.array(a, float)
        return v / (np.linalg.norm(v) or 1)
    while True:
        en = None
        for i in range(len(yol)):
            for j in range(i + 1, len(yol)):
                for bi in (0, 1):
                    for bj in (0, 1):
                        u, v = (yol[i][0] if bi else yol[i][-1]), (yol[j][0] if bj else yol[j][-1])
                        if abs(u[0] - v[0]) > 4 or abs(u[1] - v[1]) > 4:
                            continue
                        n = float(np.dot(yon(yol[i], bi), yon(yol[j], bj)))
                        if n < -.45 and (en is None or n < en[0]):
                            en = (n, i, j, bi, bj)
        if not en:
            break
        _, i, j, bi, bj = en
        a = yol[i][::-1] if bi else yol[i]
        b = yol[j] if bj else yol[j][::-1]
        yol = [y for t, y in enumerate(yol) if t not in (i, j)] + [a + b]
    s = []
    for y in yol:
        a = np.array(y, float)
        if len(a) < 4:
            a = np.array([a[0], a[0] + [2, 2]])
        else:
            kapali = np.hypot(*(a[0] - a[-1])) < 3
            c = np.pad(a, ((6, 6), (0, 0)), mode='wrap' if kapali else 'edge')
            a = np.array([c[i:i + 13].mean(0) for i in range(len(a))])
            if kapali:
                a = np.vstack([a, a[:1]])
            a = sade(a, .9)
        if a[0][0] > a[-1][0] + 20:
            a = a[::-1]
        s.append((a - [BOY / 2, BOY * 1.3]) * BIRIM / BOY)
    s.sort(key=lambda a: a[:, 0].min())
    return s


def sade(a, t):
    if len(a) < 3:
        return a
    v = a[-1] - a[0]
    n = np.linalg.norm(v)
    if n < 1:
        d = np.hypot(*(a - a[0]).T)
    else:
        d = np.abs(v[0] * (a[:, 1] - a[0][1]) - v[1] * (a[:, 0] - a[0][0])) / n
    i = int(d.argmax())
    if d[i] <= t:
        return a[[0, -1]]
    return np.vstack([sade(a[:i + 1], t)[:-1], sade(a[i:], t)])


bellek = {}
def yaz(metin, tohum):
    r = np.random.default_rng(tohum)
    cikan = []
    for i, c in enumerate(metin):
        if c == ' ':
            continue
        x = tip.getlength(metin[:i + 1]) - tip.getlength(c)
        if c not in bellek:
            bellek[c] = harf(c)
        # Hiçbir harf diğerinin tıpatıp aynısı olmasın.
        b, e, dy = 1 + r.normal(0, .025), r.normal(0, .02), r.normal(0, 2.2)
        for s in bellek[c]:
            q = s * b
            q = np.column_stack([q[:, 0] - q[:, 1] * e + x * BIRIM / BOY, q[:, 1] + dy])
            cikan.append([int(round(v)) for v in q.flatten()])
    return cikan


# Kalem adları uygulamadaki çevirilerden gelir.
KALEM = ['Dolma kalem', 'Tükenmez', 'Kurşun kalem', 'Keçeli', 'Fırça', 'Kaligrafi kalemi']
ORTAK = ['v', 't', '4', '8', 'a = 2']          # her dilde aynı
son = {'ortak': {k: yaz(k, i + 90) for i, k in enumerate(ORTAK)}}
for f in sorted(glob.glob(KOK + '/assets/ornek/??.txt')):
    dil = os.path.basename(f)[:2]
    bolum = open(f, encoding='utf-8').read().split('=== yazi\n')[1]
    y = dict(re.split(r'\s*=\s*', l, maxsplit=1) for l in bolum.strip().split('\n'))
    d = open(f'{KOK}/lib/dil/metinler/{dil}.dart', encoding='utf-8').read() if dil != 'tr' else ''
    for k in KALEM:
        m = re.search(r"'%s':\s*'((?:[^'\\]|\\.)*)'" % k, d)
        y[k] = m[1].replace("\\'", "'") if m else k
    son[dil] = {k: yaz(v, i * 7 + 1) for i, (k, v) in enumerate(y.items())}
json.dump(son, open(KOK + '/assets/ornek/el_yazisi.json', 'w'), separators=(',', ':'), ensure_ascii=False)
if '--bak' in sys.argv:
    im = Image.new('RGB', (1500, 120 * len(son[sys.argv[-1]])), 'white'); c = ImageDraw.Draw(im)
    for i, l in enumerate(son[sys.argv[-1]].values()):
        for s in l:
            c.line([(20 + s[j] * .5, 80 + i * 120 + s[j + 1] * .5) for j in range(0, len(s), 2)], fill='black', width=4, joint='curve')
    im.save('/tmp/el/bak.png')
