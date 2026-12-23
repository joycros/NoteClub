"""v0.0.6 denemesi: görevler, takvim, hatırlatma bildirimleri."""

import datetime
import sys

from cihaz import *

APK = sys.argv[1]


def kurulum():
    kur(APK)
    # Deneme günün hangi saatinde koşarsa koşsun cihazda saat 10 olsun.
    adb("root")
    time.sleep(3)
    adb("wait-for-device")
    kabuk("settings put global auto_time 0")
    kabuk(f"date @{int(kabuk('date +%s')) // 86400 * 86400 + 10 * 3600}")
    koyu(True)
    ac()
    bul("Bugün", sure=40)


def yeni(tur, ad):
    dokun("Ekle")
    dokun(tur)
    time.sleep(0.6)
    yaz(ad)


def ekle():
    """Penceredeki düğme alttadır; klavye üstündeyken de görünür."""
    dokun("Ekle", bekle=1.2)


def gorevler():
    yeni("Görev", "Fizik odevi")
    cek("01_yeni")
    ekle()
    bul("Fizik odevi", tam=False)
    yeni("Görev", "Proje")
    dokun("Haftaya")
    dokun("Renk: Mavi", tam=False) if var("Renk: Mavi", tam=False) else None
    ekle()
    dokun("Görevler")
    bul("Bugün 1 görevin var", tam=False)
    cek("02_gorevler")
    dokun("Fizik odevi, bitir", tam=False)
    bul("Bugünkü görevler bitti", tam=False)
    cek("03_bitti")


def izin_reddi():
    dokun("Takvim")
    yeni("Etkinlik", "Konser")
    dokun("Yarın")
    dokun("Saat, yok")
    cek("04_saat")
    dokun("Tamam")
    ekle()
    bul("Allow", tam=False, sure=10)
    cek("05_izin")
    d = [x for x in agac() if x.hepsi.lower().startswith("don") and "allow" in x.hepsi.lower()]
    assert d, "Reddet düğmesi yok"
    nokta(*d[0].orta, bekle=1.2)
    # Bildirim birkaç saniye durur; aranırken kaybolmasın diye ilk bakışta basılır.
    l = agac()
    cek("06_red")
    assert any("Bildirim izni kapalı" in x.hepsi for x in l), "Ret bildirimi yok"
    d = [x for x in l if x.hepsi == "Ayarlar"]
    assert d, "Ayarlar düğmesi yok"
    nokta(*d[0].orta)
    time.sleep(1.5)
    cek("07_telefon_ayari")
    assert "com.android.settings" in kabuk("dumpsys activity activities | grep -m1 -i resumedactivity"), "Bildirim ayarı açılmadı"
    geri()
    geri_don()


def geri_don():
    ac(1.5)
    bul("Takvim")


def alarm():
    return kabuk(f"dumpsys alarm | grep -c 'tag=.*{PAKET}.*ScheduledNotificationReceiver'", sessiz=True).strip()


def hatirlatma():
    kabuk(f"pm grant {PAKET} android.permission.POST_NOTIFICATIONS")
    geri_don()
    yeni("Görev", "Ilac")
    dokun("Bugün") if var("Bugün") else None
    dokun("Saat, yok")
    dokun("Tamam")
    ekle()
    time.sleep(1.5)
    print("Kurulu alarm satırı:", alarm())
    assert alarm() != "0", "Hatırlatma kurulmadı"
    # Saati, bir sonraki tam saate 20 saniye kalaya getir.
    simdi = int(kabuk("date +%s"))
    hedef = (simdi // 3600 + 1) * 3600
    kabuk("input keyevent 3")
    kabuk(f"date @{hedef - 20}")
    print("Cihaz saati:", kabuk("date"))
    son = time.time() + 90
    while True:
        c = kabuk(f"dumpsys notification --noredact | grep -A60 'pkg={PAKET}'", sessiz=True)
        if "Ilac" in c:
            break
        assert time.time() < son, "Bildirim gelmedi"
        time.sleep(3)
    print("Bildirim geldi:", kabuk("date"))
    kabuk("cmd statusbar expand-notifications")
    time.sleep(1.5)
    cek("08_bildirim")
    dokun("Ilac", tam=False, bekle=2.5)
    bul("Biten", sure=20)
    cek("09_bildirimden")


def yeniden_baslatma():
    """Telefon kapanıp açılınca yarınki etkinliğin alarmı yeniden kurulur."""
    oldur()
    assert alarm() == "0", "Durdurulunca alarmlar silinmeliydi"
    kabuk(f"am broadcast -a android.intent.action.BOOT_COMPLETED --include-stopped-packages -p {PAKET}")
    son = time.time() + 20
    while alarm() == "0":
        assert time.time() < son, "Açılışta hatırlatma kurulmadı"
        time.sleep(1)
    ac()
    dokun("Takvim")
    cek("10_takvim")
    dokun("Sonraki ay")
    cek("11_sonraki_ay")


if __name__ == "__main__":
    calistir(
        [
            ("Kurulum", kurulum),
            ("Görevler", gorevler),
            ("Bildirim izni reddi", izin_reddi),
            ("Hatırlatma bildirimi", hatirlatma),
            ("Telefon yeniden açılınca", yeniden_baslatma),
        ]
    )
