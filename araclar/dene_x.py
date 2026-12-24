import sys
from cihaz import *
from dene_v004 import kurulum, yeni, formul, boyut

def yer(a):
    print(a, [(d.hepsi, d.kutu) for d in agac() if d.hepsi in ("Resim","Ses","Klavyeyi kapat","Yazı boyu","Menü","Ekle","Formül")])
    print(kabuk("dumpsys window InputMethod | grep -E 'mFrame|frame=|touchable' | head -4", sessiz=True))

def bir():
    yeni("Bir")
    yaz("ilk satir")
    enter()
    yer("once")
    formul()
    cek("a")
    yer("hemen")
    time.sleep(3)
    yer("3 sn sonra")
    cek("b")
    dokun("Resim", bekle=0.2)
    for i in range(8):
        print(i, kabuk("dumpsys activity activities | grep -m1 -i resumedactivity", sessiz=True).strip())
        time.sleep(1)
    cek("c")
    yer("dokunduktan sonra")

calistir([("Kurulum", kurulum), ("Bir", bir)])
