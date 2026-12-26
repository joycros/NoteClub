"""Eski sürümden geçiş denemesi (v1.0.1; diğerleri için dene_yedek_v103.py ve dene_yedek_v105.py).

Eski sürüm içi dolu bırakılır: bütün parçalarıyla notlar, çizim, resim, PDF, ses,
klasörler, ikinci çalışma alanı, iki çöp kutusu, kilitli sayfa, eski haller,
saatli görev. Sonra iki yol denenir:
1. Yeni sürüm üstüne kurulur.
2. Eski sürümde alınan yedek, yeni kurulmuş uygulamada geri yüklenir.
İkisinden sonra da kayıtlar ve dosyalar eskisiyle tek tek karşılaştırılır.
"""

import hashlib
import json
import os
import sys
import urllib.request
import uuid

from cihaz import *
import dene_v004
import dene_v007

YENI = sys.argv[1]
ESKI = "/tmp/eski.apk"
ESKI_SURUM = os.environ.get("ESKI_SURUM", "v1.0.1")
# v1.0.2'den beri dosyanın adı NoteClub diye başlar.
ESKI_AD = "Noteclub" if ESKI_SURUM == "v1.0.1" else AD
KLASOR = BELGELER
once = {}


def dokum(c):
    """Bütün çizelgeler: ad -> (sütunlar, satırlar)."""
    r = {}
    for (t,) in c.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall():
        if t.startswith(("sqlite", "android")):
            continue
        sutun = [x[1] for x in c.execute(f"PRAGMA table_info({t})")]
        r[t] = [dict(zip(sutun, s)) for s in c.execute(f"SELECT * FROM {t}")]
    return r


def dosyalar():
    kok = str(Path(veri_yolu()[0]).parent / "dosyalar")
    c = kabuk(f"cd {kok} 2>/dev/null && find . -type f -exec md5sum {{}} +", sessiz=True)
    return {s.split()[1]: s.split()[0] for s in c.splitlines() if len(s.split()) == 2}


def karsilastir(nerede):
    yeni, yeni_dosya = veriyle(dokum, yalniz_oku=True), dosyalar()
    for t, satirlar in once["veri"].items():
        if t == "ayarlar":
            continue
        def anahtarla(l):
            return sorted(json.dumps({k: str(v) for k, v in s.items() if k in sutun}, sort_keys=True) for s in l)
        sutun = set(satirlar[0]) if satirlar else set()
        if not satirlar:
            continue
        a, b = anahtarla(satirlar), anahtarla(yeni[t])
        assert a == b, f"{nerede}: {t} değişti: {len(a)} / {len(b)}\n{[x for x in a if x not in b][:2]}\n{[x for x in b if x not in a][:2]}"
        print(f"{t}: {len(a)} kaydın hepsi aynı")
    eksik = {k: v for k, v in once["dosya"].items() if yeni_dosya.get(k) != v}
    assert not eksik, f"{nerede}: eksik ya da değişmiş dosya: {eksik}"
    print(f"{len(once['dosya'])} dosyanın hepsi aynı")


def eski():
    surum_ = f"https://github.com/joycros/Noteclub/releases/download/{ESKI_SURUM}/{ESKI_AD}-{ESKI_SURUM}.apk"
    urllib.request.urlretrieve(surum_, ESKI)
    dene_v004.APK = ESKI
    dene_v004.kurulum()


def eski_icerik():
    for f in (dene_v004.paneller, dene_v004.tablo, dene_v004.formul, dene_v004.resim, dene_v004.baglanti):
        print("Eski sürümde:", f.__name__, flush=True)
        f()
    dokun("Geri") if var("Geri") else geri()
    dokun("Ana sayfa") if var("Ana sayfa") else None


def eski_medya():
    dene_v007.pdf("/tmp/ohm.pdf")
    dene_v007.ses("/tmp/kimya.wav")
    adb("push", "/tmp/ohm.pdf", "/sdcard/Download/ohm.pdf")
    kabuk("mkdir -p /sdcard/Music")
    adb("push", "/tmp/kimya.wav", "/sdcard/Music/kimya.wav")
    kabuk("content call --uri content://media/external/file --method scan_volume --arg external_primary", sessiz=True)
    time.sleep(3)
    dene_v007.telefondaki()
    dene_v007.ekle("PDF")
    dene_v007.dosya_sec("ohm.pdf")
    bul("Çizim kâğıdı", sure=20)
    dene_v007.ana()
    dene_v007.ekle("Çizim")
    time.sleep(2)
    en, boy = boyut()
    for i in range(4):
        kaydir(en * .2, boy * (.35 + i * .06), en * .8, boy * (.38 + i * .06), ms=300, bekle=.3)
    time.sleep(1.5)
    dene_v007.ana()


def eski_duzen():
    """Klasör, alan, çöp, kilit ve görev kayıtları doğrudan eklenir."""
    kabuk(f"pm grant {PAKET} android.permission.POST_NOTIFICATIONS", sessiz=True)

    def f(c):
        t = int(time.time() * 1000)
        alan = c.execute("SELECT id FROM alanlar ORDER BY sira").fetchone()[0]
        kimlik = lambda: str(uuid.uuid4())
        is_, silik = kimlik(), kimlik()
        for a, ad, s in ((is_, "İş", None), (silik, "Eski alan", t)):
            c.execute("INSERT INTO alanlar (id, ad, sira, olusturma, degisme, silinme) VALUES (?,?,?,?,?,?)",
                      (a, ad, 5, t, t, s))
        k1, k2, k3 = kimlik(), kimlik(), kimlik()
        for k, ust, ad, renk, s in ((k1, None, "Fizik", "mercan", None), (k2, k1, "Işık", "mercan", None),
                                    (k3, None, "Çöpteki klasör", "mavi", t)):
            c.execute("INSERT INTO klasorler (id, alan_id, ust_id, ad, renk, olusturma, degisme, silinme) "
                      "VALUES (?,?,?,?,?,?,?,?)", (k, alan, ust, ad, renk, t, t, s))
        belge = json.dumps({"document": {"type": "page", "children": [
            {"type": "paragraph", "data": {"delta": [{"insert": "ğüşiöç ĞÜŞİÖÇ yazısı"}]}}]}}, ensure_ascii=False)
        for a, k, ad, kilit, s in ((alan, k2, "Kırınım", 0, None), (alan, None, "Kilitli not", 1, None),
                                   (is_, None, "İş notu", 0, None), (silik, None, "Alan çöpündeki", 0, None),
                                   (alan, None, "Çöpteki not", 0, t), (alan, k3, "Çöp klasöründeki", 0, None)):
            c.execute("INSERT INTO sayfalar (id, alan_id, klasor_id, tur, baslik, icerik, ozet, kilitli, olusturma, "
                      "degisme, silinme) VALUES (?,?,?,'not',?,?,?,?,?,?,?)",
                      (kimlik(), a, k, ad, belge, "ğüşiöç ĞÜŞİÖÇ yazısı", kilit, t, t, s))

        # İçinde çizim ve aç kapalar olan not; çizgiler çizim sayfasından kopya.
        n, c1, c2 = kimlik(), kimlik(), kimlik()
        kaynak = c.execute("SELECT id FROM sayfalar WHERE tur = 'cizim' AND silinme IS NULL").fetchone()[0]
        delta = lambda x: {"delta": [{"insert": x}]}
        belge = json.dumps({"document": {"type": "page", "children": [
            {"type": "cizim", "data": {"cizim": c1}},
            {"type": "ac_kapa", "data": {**delta("Acik liste"), "kapali": False},
             "children": [{"type": "paragraph", "data": delta("acik ic")}, {"type": "cizim", "data": {"cizim": c2}}]},
            {"type": "ac_kapa", "data": {**delta("Kapali liste"), "kapali": True},
             "children": [{"type": "paragraph", "data": delta("kapali ic")}]}]}}, ensure_ascii=False)
        c.execute("INSERT INTO sayfalar (id, alan_id, tur, baslik, icerik, ozet, olusturma, degisme) "
                  "VALUES (?,?,'not','Çizimli not',?,'Acik liste',?,?)", (n, alan, belge, t, t))
        for x in (c1, c2):
            c.execute("INSERT INTO cizimler (id, sayfa_id, yapi, degisme) SELECT ?, ?, yapi, degisme FROM cizimler WHERE id = ?",
                      (x, n, kaynak))
            c.execute("INSERT INTO kagitlar (cizim_id, id, veri) SELECT ?, id, veri FROM kagitlar WHERE cizim_id = ?", (x, kaynak))

    veriyle(f)
    ac()
    bul("Bugün", sure=40)
    dokun("Ekle")
    dokun("Görev")
    yaz("Saatli is")
    dokun("Yarın")
    dokun("Saat, yok")
    dokun("Tamam")
    dokun("Ekle", bekle=2)
    cek("e1_eski_ana")


def alarm():
    return int(kabuk(f"dumpsys alarm | grep -cE '^ *tag=.*{PAKET}.HATIRLAT'", sessiz=True).strip() or 0)


def eski_yedek():
    print("Kurulu hatırlatma:", alarm())
    once["alarm"] = alarm()
    dokun("Menü")
    dokun("Ayarlar", bekle=1.5)
    dokun("Şimdi yedekle", tam=False)
    dokun("Yedekle", bekle=4)
    bul("Belgeler", tam=False)
    print(kabuk(f"ls -l /sdcard/Documents /sdcard/Documents/Noteclub {KLASOR}", sessiz=True))
    once["zip"] = [x for x in kabuk(f"ls {KLASOR}").split("\n") if ".zip" in x][0].strip()
    geri()
    veriyle(lambda c: c.execute("DELETE FROM ayarlar WHERE anahtar = 'dil'"))
    once["veri"], once["dosya"] = veriyle(dokum, yalniz_oku=True), dosyalar()
    print({t: len(l) for t, l in once["veri"].items()}, len(once["dosya"]), "dosya")
    assert len(once["dosya"]) >= 3 and once["veri"]["cizimler"] and once["veri"]["surumler"]


def ustune():
    try:
        kur(YENI, ustune=True)
    except RuntimeError as h:
        # Deneme APK'sının imzası yayımlanandan başkadır; Android üstüne
        # kurmaz. Eski verinin tamamı yeni kurulumun altına taşınır. Gerçek
        # üstüne kurma imzalı APK ile yayın sırasında denenir.
        if "INCOMPATIBLE" not in str(h):
            raise
        print("İmza farklı: veri taşınarak deneniyor")
        oldur()
        yol = f"/data/data/{PAKET}"
        kabuk(f"rm -rf /data/local/tmp/eski; cp -a {yol} /data/local/tmp/eski")
        kur(YENI, bos=False)
        kabuk(f"pm grant {PAKET} android.permission.POST_NOTIFICATIONS", sessiz=True)
        sahip = kabuk(f"stat -c %u:%g {yol}").strip()
        kabuk(f"rm -rf {yol}/*; cp -a /data/local/tmp/eski/. {yol}/; chown -R {sahip} {yol}; "
              f"restorecon -R {yol}", sessiz=True)
    ac()
    # Dil ayarı eski kayıtta yoktur; emülatörün dili İngilizcedir.
    bul("Today", sure=60)
    cek("e2_ustune")
    for x in ("Samples", "Örnekler"):
        assert not var(x, tam=False), "Eski notların yanına örnek kondu"
    time.sleep(3)
    # Üstüne kurunca Android alarmları siler; uygulama açılınca yeniden kurar.
    assert alarm() == once["alarm"], f"Hatırlatma sayısı {once['alarm']} idi, {alarm()} oldu"
    karsilastir("Üstüne kurma")
    veriyle(turkce)
    ac()
    bul("Bugün", sure=40)
    gez("e3")


def gez(on):
    """Eski sürümün sayfaları yeni sürümde açılır."""
    dokun("Kitaplık", bekle=1.5)
    cek(f"{on}_kitaplik")
    dokun("Butun parcalar", tam=False, bekle=3)
    bul("ilk satir", tam=False)
    cek(f"{on}_not")
    en, boy = boyut()
    kaydir(en / 2, boy * .75, en / 2, boy * .25)
    cek(f"{on}_not_alt")
    geri(1.5)
    dokun("Çizimli not", tam=False, bekle=3)
    k = bul("Çizim").kutu
    cek(f"{on}_cizimli")
    if k[3] < boy * .95:
        assert abs((k[3] - k[1]) / (k[2] - k[0]) - 594 / 420) < .03, f"Kâğıdın tamamı görünmüyor: {k}"
    kaydir(en / 2, boy * .75, en / 2, boy * .3)
    bul("acik ic", tam=False)
    assert not var("kapali ic", tam=False), "Kapalı liste açık geldi"
    cek(f"{on}_cizimli_alt")
    geri(1.5)
    for ad, iz in (("ohm", "Çizim kâğıdı"), ("Adsız çizim", "Çizim kâğıdı"), ("kimya", "Dinle")):
        dokun(ad, tam=False, bekle=3)
        bul(iz, sure=20)
        cek(f"{on}_{ad[:4]}")
        dokun("Geri", bekle=1.5)
    dokun("Fizik", tam=False)
    dokun("Işık", tam=False)
    dokun("Kırınım", tam=False, bekle=2)
    bul("ğüşiöç", tam=False)
    geri(1.2)
    for _ in range(3):
        if var("Ana sayfa") and not var("Geri"):
            break
        geri(1.2)
    dokun("Görevler")
    bul("Saatli is", tam=False)
    dokun("Ana sayfa")


def yedekten():
    """Yeni kurulmuş, örnek notlu uygulamaya eski yedek konur."""
    kur(YENI, bos=False)
    yonetici()
    kabuk(f"pm grant {PAKET} android.permission.POST_NOTIFICATIONS", sessiz=True)
    ac()
    bul("Today", sure=60)
    assert var("Welcome", tam=False), "Örnek notlar gelmedi"
    veriyle(turkce)
    ac()
    bul("Bugün", sure=40)
    cek("e4_ornekli")
    dokun("Menü")
    dokun("Ayarlar", bekle=1.5)
    for _ in range(4):
        if var("Yedekten geri yükle", tam=False):
            break
        en, boy = boyut()
        kaydir(en / 2, boy * .75, en / 2, boy * .35)
    dokun("Yedekten geri yükle", tam=False, bekle=2)
    dokun("Dosyadan seç", tam=False, bekle=2)
    dene_v007.dosya_sec(once["zip"])
    bul("Bu yedeğe dönülsün mü?", sure=40)
    cek("e5_onay")
    dokun("Geri yükle", bekle=8)
    son = time.time() + 60
    while not (var("Today", tam=False) or var("Bugün", tam=False)):
        assert time.time() < son, "Geri yüklenemedi"
        time.sleep(1)
    cek("e6_geri_yuklendi")
    time.sleep(3)
    assert alarm() == once["alarm"], f"Hatırlatma sayısı {once['alarm']} idi, {alarm()} oldu"
    karsilastir("Yedekten geri yükleme")
    veriyle(turkce)
    ac()
    bul("Bugün", sure=40)
    assert not var("hoş geldin", tam=False), "Örnekler yedekle karıştı"
    gez("e7")


calistir([
    (f"{ESKI_SURUM} kurulumu", eski),
    (f"{ESKI_SURUM} içinde dolu notlar", eski_icerik),
    (f"{ESKI_SURUM} içinde ses, PDF, çizim", eski_medya),
    (f"{ESKI_SURUM} içinde klasör, alan, çöp, kilit, görev", eski_duzen),
    (f"{ESKI_SURUM} içinde yedek", eski_yedek),
    ("Yeni sürüm üstüne", ustune),
    ("Yeni kurulumda yedekten geri yükleme", yedekten),
])
