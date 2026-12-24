import sys
from cihaz import *
from dene_v007 import kurulum, ekle, ana

def bir():
    adb("logcat", "-c", sessiz=True)
    ekle("Resim")
    for i in range(8):
        print(i, kabuk("dumpsys activity activities | grep -i resumedactivity | head -2", sessiz=True).strip())
        time.sleep(1)
    cek("c")
    print([d.hepsi for d in agac() if d.hepsi][:40])
    print("\n".join(x[:260] for x in adb("logcat", "-d", "-v", "brief").splitlines() if any(k in x for k in ("ActivityManager", "ActivityTaskManager", "flutter", "ocument", "icker", "AndroidRuntime")))[-9000:])

calistir([("Kurulum", kurulum), ("Bir", bir)])
