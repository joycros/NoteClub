"""Büyük genel deneme: dolu telefon, izin reddi, ani kapanma, düşük bellek,
büyük yazı, binlerce not ve bir günlük kullanım. Senaryo numaraları E ile başlar.
"""

import json
import sqlite3
import sys
import uuid

from cihaz import *
from dene_v007 import dosya_sec, pdf
from dene_v004 import png

APK = sys.argv[1]


def not_ac(ad=None, satir=None):
    dokun("Ekle")
    dokun("Not")
    dokun("Buraya ekle", bekle=2)
    if ad:
        yaz(ad)
        enter()
    if satir:
        yaz(satir)


def ana():
    for _ in range(6):
        if var("Ana sayfa") and var("Takvim"):
            dokun("Ana sayfa")
            return
        geri()
    raise AssertionError("Ana sayfaya dönülemedi")


def kurulum():
    adb("root", sessiz=True)
    time.sleep(3)
    adb("wait-for-device")
    kur(APK)
    koyu(True)
    png("/tmp/bir.png")
    pdf("/tmp/ohm.pdf")
    adb("push", "/tmp/bir.png", "/sdcard/Pictures/bir.png")
    adb("push", "/tmp/ohm.pdf", "/sdcard/Download/ohm.pdf")
    kabuk("content call --uri content://media/external/file --method scan_volume --arg external_primary", sessiz=True)
    ac()
    bul("Bugün", sure=40)


def ani_kapanma():
    """E01: yazıp bir saniye sonra uygulama öldürülür."""
    not_ac("Ani", "son yazilan cumle")
    time.sleep(1)
    oldur()
    ac()
    bul("Bugün", tam=False, sure=30)
    dokun("Ani", tam=False, bekle=2)
    bul("son yazilan cumle", tam=False)
    ana()


def arka_plan():
    """E02: yazarken başka uygulamaya geçilir, telefon belleği boşaltır."""
    dokun("Ani", tam=False, bekle=2)
    nokta(*[x // 2 for x in boyut()])
    bul("son yazilan cumle", tam=False)
    tus(3, 3)
    # Uygulama arkaya tam geçmeden "am kill" bir şey yapmaz.
    for _ in range(10):
        kabuk(f"am kill {PAKET}")
        time.sleep(1.5)
        if not kabuk(f"pidof {PAKET}", sessiz=True).strip():
            break
    ac()
    bul("Bugün", tam=False, sure=30)
    dokun("Ani", tam=False, bekle=2)
    bul("son yazilan cumle", tam=False)
    ana()


def izin_reddi():
    """E03: kamera ve mikrofon izni verilmez."""
    for tur in ("Tara", "Ses"):
        dokun("Ekle")
        dokun(tur)
        dokun("Buraya ekle", bekle=2)
        if tur == "Ses":
            dokun("Kayda başla", bekle=2)
        for _ in range(3):
            d = [x for x in agac() if x.hepsi.lower() == "deny" or (x.hepsi.lower().startswith("don") and "allow" in x.hepsi.lower())]
            if not d:
                break
            nokta(*d[0].orta, bekle=1.5)
        cek(f"g01_izin_{tur}")
        print(tur, [d.hepsi for d in agac() if d.hepsi][:12])
        ana()
    dokun("Kitaplık")
    assert not var("Ses kaydı, ", tam=False), "İzin yokken boş kayıt sayfası kaldı"
    ana()


def tutulmayan_ekran():
    """E04: telefon, başka ekrana geçilince uygulama ekranını kapatır."""
    kabuk("settings put global always_finish_activities 1")
    try:
        dokun("Ekle")
        dokun("PDF")
        dokun("Buraya ekle", bekle=2)
        dosya_sec("ohm.pdf")
        time.sleep(4)
        cek("g02_ekran_kapandi")
        print([d.hepsi for d in agac() if d.hepsi][:12])
    finally:
        kabuk("settings put global always_finish_activities 0")
    oldur()
    ac()
    bul("Bugün", tam=False, sure=30)


def dolu_telefon():
    """E05: telefonda yer kalmaz; yazılan ekranda durur, yer açılınca kaydolur."""
    not_ac("Dolu", "ilk")
    time.sleep(1.5)
    bos = int(kabuk("df /data | tail -1").split()[3])
    kabuk(f"fallocate -l {max(1, bos - 60)}K /data/local/tmp/dolgu || true")
    kabuk("dd if=/dev/zero of=/data/local/tmp/dolgu2 bs=4096 2>/dev/null || true", sessiz=True)
    print(kabuk("df /data | tail -1"))
    AGAC[0] = "/dev/a.xml"
    try:
        for i in range(4):
            yaz(f" yer yokken yazilan satir {i}")
            time.sleep(1)
        cek("g03_dolu")
        gorunen = [d.hepsi for d in agac() if d.hepsi]
        print(gorunen)
        assert any("satir 3" in x for x in gorunen), "Yazılan ekrandan kayboldu"
    finally:
        kabuk("rm -f /data/local/tmp/dolgu /data/local/tmp/dolgu2")
        AGAC[0] = "/sdcard/a.xml"
    time.sleep(8)
    ana()
    oldur()
    ac()
    bul("Bugün", tam=False, sure=30)
    dokun("Dolu", tam=False, bekle=2)
    bul("satir 3", tam=False)
    ana()


def buyuk_yazi():
    """E06: telefonun yazısı ve görüntüsü en büyük yapılır."""
    kabuk("settings put system font_scale 2.0")
    y = int(re.findall(r"\d+", kabuk("wm density"))[-1])
    kabuk(f"wm density {int(y * 1.25)}")
    time.sleep(3)
    ac()
    try:
        for i, ad in enumerate(("Ana sayfa", "Kitaplık", "Görevler", "Takvim")):
            dokun(ad)
            cek(f"g04_buyuk_{i}")
        dokun("Ekle")
        cek("g04_buyuk_ekle")
        geri()
        dokun("Kitaplık")
        dokun("Dolu", tam=False, bekle=2)
        cek("g04_buyuk_not")
    finally:
        kabuk("settings put system font_scale 1.0")
        kabuk("wm density reset")
    time.sleep(3)
    ac()
    ana()


def binlerce_not():
    """E07: 6000 not, 200 klasör, 800 görev varken açılış ve kaydırma."""
    oldur()
    yol = kabuk(f"find /data/data/{PAKET} -name 'noteclub.db'").split()[0]
    kabuk(f"sqlite3 {yol} 'PRAGMA wal_checkpoint(TRUNCATE);' || true", sessiz=True)
    for ek in ("", "-wal", "-shm"):
        adb("pull", yol + ek, f"/tmp/n.db{ek}", sessiz=True)
    c = sqlite3.connect("/tmp/n.db")
    alan = c.execute("SELECT id FROM alanlar ORDER BY sira").fetchone()[0]
    t = int(time.time() * 1000)
    kl = [str(uuid.uuid4()) for _ in range(200)]
    for i, k in enumerate(kl):
        c.execute(
            "INSERT INTO klasorler (id, alan_id, ust_id, ad, renk, olusturma, degisme) VALUES (?,?,?,?,?,?,?)",
            (k, alan, None if i < 60 else kl[i - 60], f"Klasor {i}", "mavi", t, t),
        )
    metin = "Kirinim ve girisim uzerine uzun bir not satiri. " * 20
    belge = json.dumps({"document": {"type": "page", "children": [
        {"type": "paragraph", "data": {"delta": [{"insert": metin}]}} for _ in range(8)]}})
    for i in range(6000):
        z = t - (i + 1) * 60000
        c.execute(
            "INSERT INTO sayfalar (id, alan_id, klasor_id, tur, baslik, icerik, ozet, olusturma, degisme) "
            "VALUES (?,?,?,'not',?,?,?,?,?)",
            (str(uuid.uuid4()), alan, kl[i % 200] if i % 2 else None, f"Cok not {i}", belge, (metin + "\n") * 8, z, z),
        )
    gorev_sutun = [r[1] for r in c.execute("PRAGMA table_info(gorevler)")]
    print("Görev sütunları:", gorev_sutun)
    c.commit()
    c.execute("PRAGMA wal_checkpoint(TRUNCATE)")
    c.close()
    print("Veri dosyası:", os.path.getsize("/tmp/n.db") // 1024, "KB")
    sahip = kabuk(f"stat -c %u:%g {yol}").strip()
    kabuk(f"rm -f {yol}-wal {yol}-shm")
    adb("push", "/tmp/n.db", yol)
    kabuk(f"chown {sahip} {yol}; restorecon {yol}; chmod 660 {yol}")
    for i in range(3):
        oldur()
        c1 = kabuk(f"am start -W -n {PAKET}/{KOD}.MainActivity")
        z = time.time()
        bul("Bugün", tam=False, sure=60)
        print("Açılış:", re.findall(r"TotalTime: (\d+)", c1), f"içerik {time.time() - z:.1f} sn sonra göründü")
    dokun("Kitaplık", bekle=2)
    kabuk(f"dumpsys gfxinfo {PAKET} reset", sessiz=True)
    en, boy = boyut()
    for _ in range(12):
        kaydir(en * .5, boy * .75, en * .5, boy * .25, ms=160, bekle=.3)
    cek("g05_cok_not")
    print(kabuk(f"dumpsys gfxinfo {PAKET} | grep -E 'Total frames|Janky|percentile' | head -6", sessiz=True))
    ana()
    dokun("Ara", bekle=1.5)
    z = time.time()
    yaz("Cok not 4321")
    bul("Cok not 4321", tam=False, sure=20)
    cek("g06_arama")
    # Aynı yazı arama kutusunda da var; alttaki sonuçtur.
    d = max((d for d in agac() if "Cok not 4321" in d.hepsi), key=lambda d: d.kutu[1])
    nokta(*d.orta, bekle=2)
    bul("Kirinim", tam=False)
    ana()


def gunluk():
    """E08: ders günü: klasör, not, kontrol listesi, çizim, sabitleme, görev, silme, geri alma."""
    dokun("Kitaplık")
    not_ac("Optik dersi", "mercekler")
    enter()
    dokun("Yapılacak") if var("Yapılacak") else None
    yaz("odevi yap")
    cek("g07_not")
    geri()
    if not var("Menü"):
        geri()
    dokun("Menü")
    dokun("Sabitle")
    ana()
    bul("Optik dersi", tam=False)
    dokun("Ekle")
    dokun("Çizim")
    dokun("Buraya ekle", bekle=3)
    en, boy = boyut()
    for i in range(4):
        kaydir(en * .2, boy * (.35 + i * .06), en * .8, boy * (.38 + i * .06), ms=300, bekle=.2)
    cek("g08_cizim")
    dokun("Geri al")
    ana()
    dokun("Ekle")
    dokun("Görev")
    yaz("Rapor yaz")
    dokun("Ekle", bekle=1.5)
    dokun("Görevler")
    dokun("Rapor yaz, bitir")
    cek("g09_gorevler")
    ana()
    dokun("Optik dersi", tam=False, bekle=2)
    dokun("Menü")
    sil()
    dokun("Geri al", bekle=1.5)
    bul("Optik dersi", tam=False)
    oldur()
    ac()
    bul("Optik dersi", tam=False, sure=30)


calistir([
    ("Kurulum", kurulum),
    ("Ani kapanma", ani_kapanma),
    ("Arka planda bellek boşaltma", arka_plan),
    ("İzin reddi", izin_reddi),
    ("Tutulmayan ekran", tutulmayan_ekran),
    ("Dolu telefon", dolu_telefon),
    ("En büyük yazı", buyuk_yazi),
    ("Günlük kullanım", gunluk),
    ("Binlerce not", binlerce_not),
])
