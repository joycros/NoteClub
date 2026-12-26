"""Notun içindeki çizimler (tam kâğıt, boyut, yan yana, kâğıt geçişi, açıklama,
menü) ve yeni aç kapa. Telefonda da tablette de çalışır; yeni ekranların gerçek
resimlerini de bırakır.
"""

import json
import re
import sys

from cihaz import *

APK = sys.argv[1]
A, B, C = "ornek-kagitlar", "ornek-grafik", "ornek-kalemler"


def yazili(tur, yazi, *ic, **ek):
    d = {"type": tur, "data": {"delta": [{"insert": yazi}] if yazi else [], **ek}}
    if ic:
        d["children"] = list(ic)
    return d


def cizim_(id, **ek):
    return {"type": "cizim", "data": {"cizim": id, **ek}}


def not_ekle(c, id, baslik, parcalar, ozet=""):
    t = int(time.time() * 1000)
    alan = c.execute("SELECT id FROM alanlar ORDER BY sira").fetchone()[0]
    belge = json.dumps({"document": {"type": "page", "children": parcalar}}, ensure_ascii=False)
    c.execute("INSERT INTO sayfalar (id, alan_id, tur, baslik, icerik, ozet, olusturma, degisme, acilma) "
              "VALUES (?,?,'not',?,?,?,?,?,?)", (id, alan, baslik, belge, ozet, t, t, t))


def cizim_kopyala(c, kaynak, yeni, sayfa, ilk_kagit=False):
    yapi = json.loads(c.execute("SELECT yapi FROM cizimler WHERE id = ?", (kaynak,)).fetchone()[0])
    if ilk_kagit:
        yapi["sayfalar"] = yapi["sayfalar"][:1]
    c.execute("INSERT INTO cizimler (id, sayfa_id, yapi, degisme) VALUES (?,?,?,?)",
              (yeni, sayfa, json.dumps(yapi), int(time.time() * 1000)))
    for s in yapi["sayfalar"]:
        c.execute("INSERT INTO kagitlar (cizim_id, id, veri) SELECT ?, id, veri FROM kagitlar "
                  "WHERE cizim_id = ? AND id = ?", (yeni, kaynak, s["id"]))


def kurulum():
    """Uygulamanın kendi örnek çizimleriyle, içinde çizimler olan bir not."""
    kur(APK, bos=False)
    yonetici()
    koyu(True)
    ac(6)
    bul("Today", sure=90)
    time.sleep(3)

    def f(c):
        turkce(c)
        sayfa = c.execute("SELECT id FROM sayfalar WHERE tur = 'cizim'").fetchone()[0]
        grafik = c.execute("SELECT id FROM cizimler WHERE id <> sayfa_id").fetchone()[0]
        s = "deneme-notu"
        not_ekle(c, s, "Fizik: Hareket", [
            yazili("paragraph", "Soldaki sayfada kalemler, yana kaydırınca su döngüsü var."),
            cizim_(A, aciklama="Şekil 1: Kalemler ve su döngüsü"),
            yazili("paragraph", "Doğrunun altındaki alan alınan yolu verir."),
            cizim_(B, aciklama="Şekil 2: Grafik", yan={"cizim": C, "aciklama": "Şekil 3: Kalemler"}),
            yazili("heading", "Kendini sına", level=2),
            yazili("ac_kapa", "Araba 5 saniyede kaç metre gider?", yazili("paragraph", "25 metre gider."), kapali=True),
            yazili("ac_kapa", "Fren yapan arabanın ivmesi neden eksidir?",
                   yazili("paragraph", "Hız her saniye azalır."), kapali=False),
            yazili("ac_kapa", "Sonra yazılacak", kapali=True),
            yazili("paragraph", "son satır"),
        ], "Soldaki sayfada")
        cizim_kopyala(c, sayfa, A, s)
        cizim_kopyala(c, grafik, B, s)
        cizim_kopyala(c, sayfa, C, s, ilk_kagit=True)
        c.execute("DELETE FROM sayfalar WHERE id <> ?", (s,))
        c.execute("DELETE FROM klasorler")
        c.execute("DELETE FROM gorevler")
        c.execute("UPDATE alanlar SET ad = 'Kişisel'")

    veriyle(f)
    ac()
    bul("Bugün", sure=60)


def notu_ac():
    ac()
    if not var("Fizik: Hareket", tam=False) or not var("Geri"):
        dokun("Fizik: Hareket", tam=False, bekle=3.5)
    time.sleep(1)


def en_():
    k = bul("Çizim, Şekil 1", tam=False).kutu
    return k[2] - k[0], k[3] - k[1]


def icerik():
    return veriyle(lambda c: json.loads(
        c.execute("SELECT icerik FROM sayfalar WHERE id = 'deneme-notu'").fetchone()[0]), yalniz_oku=True)["document"]["children"]


def cizimler():
    return [n["data"] for n in icerik() if n["type"] == "cizim"]


def ilkini_goster():
    """Yatay tablette kâğıt ekrana sığmaz; altındaki sayfa sayısı görünene
    kadar biraz kaydırır."""
    en, boy = boyut()
    for _ in range(4):
        if var("1 / 2", tam=False):
            return
        kaydir(en * .1, boy * .7, en * .1, boy * .55, ms=600, bekle=1.2)


def gorunum():
    notu_ac()
    cek("a01_orta")
    ilkini_goster()
    k = bul("Çizim, Şekil 1", tam=False).kutu
    e, b = k[2] - k[0], k[3] - k[1]
    en, boy = boyut()
    print("Kutu", k, "ekran", en, boy)
    if k[1] > boy * .02 and k[3] < boy * .98:
        assert abs(b / e - 594 / 420) < .02, "Kâğıdın tamamı görünmüyor"
    kaydir(en / 2, boy * .75, en / 2, boy * .25, ms=700)
    time.sleep(1.5)
    cek("a02_yan_yana")
    sol, sag = bul("Çizim, Şekil 2", tam=False).kutu, bul("Çizim, Şekil 3", tam=False).kutu
    assert sol[2] < sag[0] and abs((sol[2] - sol[0]) - (sag[2] - sag[0])) < 4, (sol, sag)
    kaydir(en / 2, boy * .75, en / 2, boy * .25, ms=700)
    time.sleep(1)
    cek("a03_ac_kapa")
    kaydir(en / 2, boy * .3, en / 2, boy * .9, ms=500)
    kaydir(en / 2, boy * .3, en / 2, boy * .9, ms=500)


def kagit_gecisi():
    """Yana kaydırınca kâğıt değişir, not kaymaz; dokununca tam ekran açılır."""
    ilkini_goster()
    k = bul("Çizim, Şekil 1", tam=False).kutu
    y = min((k[1] + k[3]) / 2, boyut()[1] * .7)
    w = k[2] - k[0]
    bul("1 / 2", tam=False)
    kaydir(k[0] + w * .85, y, k[0] + w * .15, y, ms=250, bekle=1.5)
    bul("2 / 2", tam=False)
    cek("b01_ikinci_kagit")
    assert bul("Çizim, Şekil 1", tam=False).kutu == k, "Yana kaydırırken not kaydı"
    kaydir(k[0] + w * .15, y, k[0] + w * .85, y, ms=250, bekle=1.5)
    bul("1 / 2", tam=False)
    nokta((k[0] + k[2]) / 2, y, bekle=3)
    bul("Gezinme", sure=20)
    cek("b02_tam_ekran")
    dokun("Geri", bekle=2.5)


def menu_ac(ad="Çizim, Şekil 1"):
    k = bul(ad, tam=False).kutu
    x, y = (k[0] + k[2]) // 2, int(min((k[1] + k[3]) / 2, boyut()[1] * .6))
    kabuk(f"input swipe {x} {y} {x} {y} 800")
    time.sleep(1.5)


def boylar():
    orta = en_()[0]
    menu_ac()
    for m in ("Boyut", "Küçük", "Orta", "Tam", "Çizmeye devam et", "Yanına çizim ekle", "Açıklamayı değiştir",
              "Çoğalt", "Resim olarak paylaş", "Çizimi kaldır"):
        bul(m)
    cek("c01_menu")
    dokun("Küçük")
    geri(1.5)
    kucuk = en_()[0]
    cek("c02_kucuk")
    menu_ac()
    dokun("Tam")
    geri(1.5)
    tam = en_()[0]
    cek("c03_tam")
    print("Enler", kucuk, orta, tam)
    assert abs(kucuk / tam - .45) < .01 and abs(orta / tam - .7) < .01
    menu_ac()
    dokun("Orta")
    geri(1.5)


def aciklama():
    menu_ac()
    dokun("Açıklamayı değiştir", bekle=1.5)
    for _ in range(4):
        kabuk("input keyevent 123 " + "67 " * 45)  # Android 10'da tuş birleşimi yok
        time.sleep(2)
        yaz("Kalemler ve su")
        if kutudaki() == "Kalemler ve su":
            break
        print("Yavaş emülatörde harfler karıştı:", kutudaki(), flush=True)
    cek("d01_aciklama")
    dokun("Kaydet", bekle=2)
    bul("Çizim, Kalemler ve su", tam=False)
    cek("d02_yeni_aciklama")
    dokun("Geri al")
    bul("Çizim, Şekil 1", tam=False)


def cogalt_paylas():
    menu_ac()
    dokun("Çoğalt", bekle=2)
    dokun("Geri", bekle=2)
    l = cizimler()
    assert len(l) == 3 and l[1]["cizim"] != l[0]["cizim"] and l[1]["aciklama"] == l[0]["aciklama"], l
    n = veriyle(lambda c: c.execute("SELECT count(*) FROM kagitlar WHERE cizim_id = ?", (l[1]["cizim"],)).fetchone()[0], yalniz_oku=True)
    assert n == 2, "Kopyanın kâğıtları yok"
    notu_ac()
    menu_ac()
    dokun("Çizimi kaldır", bekle=2)
    menu_ac()
    dokun("Resim olarak paylaş", bekle=5)
    cek("e01_paylas")
    u = kabuk("dumpsys activity activities | grep -m3 -iE 'chooser|Resumed'", sessiz=True)
    print(u)
    assert re.search("chooser|resolver", u, re.I), "Paylaşma penceresi açılmadı"
    geri(2)
    dokun("Geri", bekle=2)
    assert len(cizimler()) == 2


def yanina():
    """Yanına ekle: boş dönülürse eklenmez; çizilirse yan yana durur, kapanıp
    açılınca da öyle kalır."""
    notu_ac()
    for ciz in (False, True):
        menu_ac()
        dokun("Yanına çizim ekle", bekle=3)
        bul("Gezinme", sure=20)
        en, boy = boyut()
        if ciz:
            for i in range(4):
                kaydir(en * .35, boy * (.35 + i * .06), en * .65, boy * (.38 + i * .06), ms=300, bekle=.3)
            time.sleep(1.5)
        dokun("Geri", bekle=2.5)
        cek(f"f0{1 + ciz}_yanina_{'cizildi' if ciz else 'bos'}")
        e, b = en_()
        print("En", e)
    dokun("Geri", bekle=2)
    l = cizimler()
    assert "yan" in l[0], l
    notu_ac()
    # Sayfaları olan çizimin adı "yazı" olarak gelir, tek sayfalınınki "etiket".
    k = sorted((d.kutu for d in agac() if "Çizim" in d.hepsi and d.hepsi != "Çizim ekle"
                and d.kutu[3] - d.kutu[1] > 250), key=lambda k: (k[1], k[0]))[:2]
    assert k[0][1] == k[1][1] and k[0][2] < k[1][0], k
    menu_ac()
    assert not var("Boyut") and not var("Yanına çizim ekle"), "Yan yanayken bunlar olmamalı"
    dokun("Çizimi kaldır", bekle=2.5)
    cek("f03_ilki_kaldirildi")
    dokun("Geri al", bekle=2.5)
    bul("Çizim, Şekil 1", tam=False)
    dokun("Geri", bekle=2)
    assert cizimler()[0].get("yan") == l[0]["yan"], "Geri alınca eskisi dönmedi"


def ac_kapa():
    """Gerçek klavyeyle: yeni liste kapalı gelir, Enter altına yenisini açar,
    silme tuşu yazıyı gizli satıra karıştırmaz."""
    ac()  # önceki adım kayda bakarken uygulamayı kapattı
    ekle("Not")
    dokun("Buraya ekle", bekle=2)
    yaz("Listeler")
    enter()
    time.sleep(1)
    dokun("Ekle", bekle=1.5)
    cek("g01_arti")
    dokun("Aç kapa listesi", bekle=2)
    cek("g02_yeni")
    assert not var("İçi boş", tam=False), "Yeni liste açık geldi"
    yaz("birinci")
    enter()
    yaz("ikinci")
    enter()
    cek("g03_enter")
    enter()  # boş liste düz satıra döner
    yaz("alt satir")
    dokun("Aç", bekle=1.5)
    cek("g04_acik_bos")
    dokun("İçi boş", tam=False, bekle=2)
    yaz("ic yazi")
    cek("g05_dolu")
    dokun("Kapat", bekle=1.5)
    cek("g06_kapali")
    dokun("Geri", bekle=2) if not klavye_acik() else (geri(1.5), dokun("Geri", bekle=2))

    # Tablette klavye ilk harfi kendisi büyütür.
    def oku(c):
        j = json.loads(c.execute("SELECT icerik FROM sayfalar WHERE baslik = 'Listeler'").fetchone()[0])
        return [(n["type"], "".join(x["insert"] for x in n["data"]["delta"]).lower(), len(n.get("children", [])))
                for n in j["document"]["children"]]
    l = veriyle(oku, yalniz_oku=True)
    print(l)
    assert [x[1] for x in l[:3]] == ["birinci", "ikinci", "alt satir"], l
    assert l[0][0] == l[1][0] == "ac_kapa" and l[2][0] == "paragraph" and l[0][2] == 1, l

    # Silme: kapalı ve dolu tek liste, altında bir satır.
    veriyle(lambda c: c.execute("UPDATE sayfalar SET icerik = ? WHERE baslik = 'Listeler'", (json.dumps({
        "document": {"type": "page", "children": [
            yazili("ac_kapa", "birinci", yazili("paragraph", "gizli"), kapali=True),
            yazili("paragraph", "alt")]}}),)))
    ac()
    dokun("Listeler", tam=False, bekle=3)
    dokun("alt", bekle=1.5)
    kabuk("input keyevent 122")  # satır başı
    time.sleep(.5)
    kabuk("input keyevent 67")
    time.sleep(1.5)
    cek("g07_silme")
    geri(1.5)
    dokun("Geri", bekle=2)
    l = veriyle(oku, yalniz_oku=True)
    print(l)
    assert l[0][1:] == ("birincialt", 1) and (len(l) == 1 or l[1][1] == ""), l


def acik_tema():
    koyu(False)
    notu_ac()
    cek("h01_acik")
    en, boy = boyut()
    kaydir(en / 2, boy * .75, en / 2, boy * .25, ms=700)
    time.sleep(1.5)
    cek("h02_acik_alt")
    koyu(True)
    dokun("Geri", bekle=1.5)


def cok_cizim():
    """30 satırda 45 çizim: hızla kaydırılır, uygulama kapanmamalı."""
    def f(c):
        kaynak = c.execute("SELECT id FROM cizimler WHERE id = ?", (A,)).fetchone()[0]
        l = []
        for i in range(30):
            a, b = f"cok-{i}-a", f"cok-{i}-b"
            cizim_kopyala(c, kaynak, a, "cok-notu")
            ek = {"oran": (.45, .7, 1.0)[i % 3]}
            if i % 2:
                cizim_kopyala(c, kaynak, b, "cok-notu")
                ek["yan"] = {"cizim": b}
            l += [cizim_(a, **ek), yazili("paragraph", f"satir {i}")]
        return l

    def g(c):
        c.execute("PRAGMA foreign_keys = OFF")
        not_ekle(c, "cok-notu", "Cok cizim", [])
        l = f(c)
        c.execute("UPDATE sayfalar SET icerik = ? WHERE id = 'cok-notu'",
                  (json.dumps({"document": {"type": "page", "children": l}}),))
    veriyle(g)
    ac()
    t = time.time()
    dokun("Cok cizim", tam=False, bekle=1)
    bul("Çizim", tam=False)
    print("Açılış", round(time.time() - t, 1))
    en, boy = boyut()
    for yon in (1, -1):
        for _ in range(18):
            a, b = (.8, .2) if yon == 1 else (.3, .9)
            kabuk(f"input swipe {en // 2} {int(boy * a)} {en // 2} {int(boy * b)} 120")
        time.sleep(1.5)
        cek(f"i0{1 if yon == 1 else 2}_cok")
    print(kabuk(f"dumpsys meminfo {PAKET} | grep -E 'TOTAL PSS|Graphics|Native Heap' | head -4", sessiz=True))
    dokun("Geri", bekle=2)


calistir([
    ("Kurulum ve hazır not", kurulum),
    ("Tam kâğıt ve yan yana", gorunum),
    ("Kâğıt geçişi ve tam ekran", kagit_gecisi),
    ("Menü ve boyutlar", boylar),
    ("Açıklama", aciklama),
    ("Çoğalt ve paylaş", cogalt_paylas),
    ("Yanına çizim ekle", yanina),
    ("Aç kapa, gerçek klavye", ac_kapa),
    ("Açık tema", acik_tema),
    ("Çok çizimli not", cok_cizim),
])
