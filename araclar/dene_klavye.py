"""Klavye geri tuşuyla inerken yazıya yeniden dokunulur; klavye geri gelmelidir.

Aynı deneme önce v1.0.3 ile yapılır ve yalnız sayılır, sonra yeni sürümle
yapılır; yenisinde hiç takılmamalıdır.
"""

import sys
import urllib.request

import dene_panel
from cihaz import *
from dene_panel import kurulum, notu_ac

YENI = sys.argv[1]
ESKI = "/tmp/onceki.apk"
ARALIK = [0, .05, .1, .15, .2, .25, .3, .4, .5, .7]


def bekle_klavye(acik, sure):
    son = time.time() + sure
    while klavye_acik() != acik:
        if time.time() > son:
            return False
        time.sleep(.2)
    return True


def say(ad, kez=1):
    """Takılan deneme sayısı: dokunuştan sonra klavyenin gelmediği."""
    notu_ac()
    takilan = []
    x, y = bul("ikinci satir", tam=False).orta
    for baska in (False, True):
        # Aynı yere dokunmak ya da imleci başka yere koymak ayrı yoldan gider.
        x2 = x if not baska else x // 3
        for s in ARALIK * kez:
            for _ in range(4):
                nokta(x, y, bekle=.3)
                if bekle_klavye(True, 6):
                    break
            assert klavye_acik(), f"{ad}: klavye hiç açılmadı"
            time.sleep(1.5)
            kabuk(f"input keyevent 4; sleep {s}; input tap {x2} {y}")
            time.sleep(4)
            geldi = bekle_klavye(True, 4)
            time.sleep(1)
            geldi = geldi and klavye_acik()
            print(f"{ad}, {'başka' if baska else 'aynı'} yer, {s} sn: {'geldi' if geldi else 'TAKILDI'}", flush=True)
            if not geldi:
                takilan.append((baska, s))
                cek(f"{ad}_takildi_{len(takilan)}")
                if kez > 1:
                    # Klavyeyi kimin, ne zaman istediği ve kapattığı.
                    print(kabuk("date; dumpsys input_method | grep -A70 SoftInputShowHideHistory | grep -E 'SoftInputShowHide|when=|reason=' | tail -24", sessiz=True), flush=True)
                # Editör bırakılmışsa bir sonraki dokunuş baştan başlar.
                time.sleep(2)
    # Geri tuşundan sonra dokunulmazsa klavye kapalı kalır.
    nokta(x, y, bekle=3)
    geri(5)
    assert not klavye_acik(), f"{ad}: klavye kendiliğinden geldi"
    cek(f"{ad}_kapali")
    print(f"{ad}: {len(ARALIK) * 2 * kez} denemede {len(takilan)} kez takıldı {takilan}", flush=True)
    return takilan


def onceki():
    urllib.request.urlretrieve(
        "https://github.com/joycros/Noteclub/releases/download/v1.0.3/NoteClub-v1.0.3.apk", ESKI)
    dene_panel.APK = ESKI
    kurulum()
    say("v1.0.3")


def yeni():
    dene_panel.APK = YENI
    kurulum()
    assert not say("yeni", kez=2), "Klavye inerken dokununca geri gelmedi"


if __name__ == "__main__":
    calistir([("Önceki sürümde sayılır", onceki), ("Yeni sürümde takılmaz", yeni)])
