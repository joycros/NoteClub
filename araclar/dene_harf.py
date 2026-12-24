"""Hızlı yazarken harf kaybı var mı?"""

import sys

from cihaz import *


def ham(metin):
    for i, k in enumerate(metin.split(" ")):
        if i:
            kabuk("input keyevent 62")
        kabuk("input text '" + k + "'")


def kutular():
    return [d.yazi for d in agac() if d.sinif.endswith("EditText")]


def deneme():
    kur(sys.argv[1])
    for tur in range(8):
        oldur()
        ac()
        bul("Bugün", sure=40)
        if tur >= 4:
            time.sleep(8)
        for k in range(2):
            dokun("Ekle")
            dokun("Görev" if tur % 2 else "Not")
            if tur % 2 == 0:
                dokun("Kişisel kitaplığı")
            for _ in range(20):
                if klavye_acik():
                    break
                time.sleep(0.3)
            time.sleep(0.4 if tur < 6 else 4)
            kabuk("logcat -c")
            ham("abcdefghij klmnop")
            time.sleep(1.5)
            print(f"TAMAM: tur {tur} kez {k}: {kutular()}", flush=True)
            g = [s for s in adb("logcat", "-d", "-v", "time").splitlines()
                 if any(x in s for x in ("InputMethod", "ImeTracker", "Choreographer", "flutter", "InputConnection", "Davey", "restart"))]
            print("\n".join("  TAMAM " + s[:230] for s in g[:14]), flush=True)
            geri()
            geri()
            geri() if not var("Ekle") else None


calistir([("Harf kaybı", deneme)])
