# Durum

İşin nerede kaldığını buradan izle. Sıradaki oturum yalnız bu dosyayı okuyup devam edebilmeli.

## Şu an
- **v0.0.1 – v0.0.9 ve v1.0.0:** çıktı (Releases), ön sürüm işaretli.
- **v1.0.1:** kullanıcının altı değişikliği. Kullanıcı "tam sürüm çıkar" dedi: ön sürüm işareti olmadan çıktı.
- **v1.0.2:** yeni çizim araçları, aç kapa, tablo, + menüsü, 15 dil, örnek notlar, silme onayı, NoteClub adı. Çıktı, tam sürüm.
- **v1.0.3:** on dil daha, Yazdır, "NoteClub hakkında", çatallama aracı ve rehberi. Çıktı, tam sürüm.
- **v1.0.4:** kutu, klavye, arama ve kaydırma hataları; PDF okuma hali ve yeni sayfa kilidi. Çıktı, tam sürüm (26 Aralık 05:56).
- **v1.0.5:** altı kalemin gerçek izi, notunkine benzeyen araç şeridi, araçsız açılan çizim ve Gezinme. Çıktı, tam sürüm (26 Aralık 14:08). 1393 test, 689 senaryo, imzalı APK ile 14 emülatör işi geçti.
- **v1.0.6:** not içinde bütün kâğıdı gösteren çizimler (boyut, yan yana, kâğıt geçişi, açıklama, çoğalt, paylaş) ve yeni aç kapa. Çıktı, tam sürüm (26 Aralık 17:34). 1444 test, 729 senaryo, imzalı APK ile 17 emülatör işi geçti.
- **Sıradaki adım:** Zenda (2.0) bu kaynaktan kopyalanacak; kullanıcı "başla" demeden başlanmaz.

## Genel test
- `flutter test -x ekran`: hepsi. `test/genel`: 60'tan çok ekran telefon, yatay tablet, küçük telefon (%200 yazı) ve çok dar ekranda (280 birim, %200 yazı) gezilir; taşma ve adsız düğme aranır. `dil_gezi_test` aynı ekranları yazısı en uzun dillerde gezer; başka diller için `DILLER=es,pl`.
- `test/senaryo`: kurgusal senaryolar. Liste: `flutter test -x ekran --file-reporter json:sonuc.json`, sonra `python3 araclar/senaryo_listesi.py sonuc.json`.
- `araclar/dene_genel.py` (emülatör): ani kapanma, bellek boşaltma, izin reddi, dolu telefon, en büyük yazı, 6000 not, günlük kullanım.
- `araclar/dene_v103.py` (emülatör): Hakkında, yazdırma ("PDF olarak kaydet" ile), sonradan eklenen on dil.
- `araclar/dene_okuma.py`, `dene_panel.py`, `dene_klavye.py`, `dene_gec.py` (emülatör): PDF okuma, tutamak, kilit; + ve Aa kutusu; klavye inerken dokunma (önce v1.0.3 ile sayılır); geç gelen klavye. Hepsi tablette de çalışır.
- `araclar/dene_kalemler.py` (emülatör, telefon ve tablet): altı kalem, araçsız açılış, Gezinme, şeridin sonu.
- GitHub'daki `gecici-acilis` dalı bu ölçümden kaldı, silinebilir.
- Android 10 emülatöründe uygulama ara sıra açılış ekranında takılıyor (v1.0.4'te de). İş parçacıkları ölçüldü: çizim parçacığı emülatörün kendi ekran sürücüsünde (`QemuPipeStream`, `gralloc.ranchu`) cevap bekliyor; uygulama kodu değil, gerçek telefonda bu sürücü yoktur. Orada düşen deneme yeniden çalıştırılır.
- `araclar/dene_v106.py` (emülatör, telefon ve tablet): not içindeki çizimler, menüsü, yan yana, paylaşma; gerçek klavyeyle aç kapa; 45 çizimli not.
- `araclar/dene_yedek.py`, `dene_yedek_v103.py` ve `dene_yedek_v105.py` (emülatör): v1.0.1, v1.0.3 ve v1.0.5 içi dolu bırakılır; hem üstüne kurma hem yedekten geri yükleme sonrası bütün kayıtlar ve dosyalar tek tek karşılaştırılır.
- "Yayınla" imzalı APK'yı hem bir önceki hem ilk sürümün üstüne kurar, ayrıca uzun denemeleri imzalı APK ile çalıştırır.

## Yalnız gerçek telefonda denenebilecekler
Kalem basıncı, eğimi ve avuç içi, kalem izlerinin ekrandaki dokusu ve akıcılığı, parmak izi, gerçek kamera ve mikrofon kalitesi, pil tasarrufunun hatırlatmayı geciktirmesi, gece yedeğinin tam saatinde çalışması, gerçek tablet ve katlanan telefon, menülerdeki buzlu camın akıcılığı, Samsung klavyesinin kendi davranışı, gerçek yazıcıdan kâğıda baskı. Android 7 emülatörü GitHub makinesinde açılmadığı için denenemedi; en eski denenen Android 8.

## Tarif
- Geçerli tarif: kullanıcının 24 Aralık 01:05 tarihli "Noteclub is tarifi.md" dosyası, "Noteclub degisiklikler v2.zip" içinde (proje klasöründe `/mnt/project-files/noteclub/`). Öncekilerin yerine geçer. İlk paketin ("Noteclub Duet paketi v4.zip") resimleri ve örnek sayfaları hâlâ geçerli; çelişirse tarif kazanır. Tarif ve resimler depoya konmaz.
- "Noteclub simgeler tasarimi" resmindeki alt menüde eski kitap simgesi kalmış; doğrusu klasör.

## Kullanıcının sonradan istedikleri
- [x] v0.0.2: çalışma alanını yeniden adlandırma, simge ve renk değiştirme, silme. Silmeden önce sayfa sayısı söylenir, son alan silinemez.
- [x] İki ayrı çöp kutusu: silinen alanlar çalışma alanları menüsünde (v0.0.2), her alanın kendi sayfa ve klasör çöpü sol menüde (v0.0.3).
- [x] v0.0.3: klasör rengi seçme (8 renk). Kural tek yerde: `Depo.yeniKlasorRengi`.
  - En üstteki yeni klasör: renkler alan içinde sırayla gelir. Alt klasör üstünün rengini alır.
  - Elle seçilen renk kalır; seçilmeyen üstüyle birlikte değişir, taşınınca yeni üstüne uyar, en üste çıkınca rengini korur.
  - Basılı tut, Diğer: "Klasörü düzenle" ve alt klasörde "Üst klasörün rengini kullan".
- [x] v0.0.9: Ayarlar, Görünüm grubuna "Klasör renkleri" satırı ve sayfası. Yeni klasör: Sırayla (varsayılan), Rastgele, Hep aynı renk. Alt klasör: Üst klasörün rengi (varsayılan) ya da Kendi rengi. Yalnız sonradan açılan klasörleri etkiler.
- [x] Her özellikte olumsuz ve hata durumları önceden düşünülür, yazılır, denenir (aşağıda "Hata durumları").
- [x] v0.0.9'dan sonra yüzlerce kurgusal senaryo: çoğu kısa ve otomatik, uzunları emülatörde adım adım. Liste `SENARYOLAR.md`. Otomatikler her sürümde eklenir ve her yayından önce hepsi çalışır.
- [x] v1.0.1:
  - Geliştirici adı yalnız "Zencros" (`lib/kimlik.dart`). Paket adı ve anahtar aynı.
  - Sürüm geçmişi: not başına en çok 20 eski hal; not değiştiyse çıkarken son hali de saklanır. Son saklananla aynı olan hal ikinci kez saklanmaz; notun şimdiki haliyle aynı olan en yeni kayıt listede görünmez.
  - "Geçmişi temizle" yalnız o notun eski hallerini siler, önce sorar. Basılı tutmak tek hali siler. Bütün notların geçmişini silen düğme yok (kullanıcıyla konuşuldu).
  - Kitaplık ⋯ menüsü: sağ üstte küçük liste, tek dokunuş, seçili olanda tik.
  - Nereye eklensin ve nereye taşınsın: `KlasorSecici`, adım adım. Kitaplık'ta açık klasörde, ana sayfadan en üstte, taşırken öğenin durduğu yerde başlar. Geri tuşu bir kat çıkar. Birden çok alan varsa taşıma yolu "Alanlar"dan başlar.
  - Ayarlar'da "Not yazı boyutu".
- [x] v1.0.3: 25 yabancı dilin tamamı, Yazdır (not, çizim, PDF), NoteClub hakkında sayfası, ileride çatallanabilmesi için kimliğin tek yerde toplanması. Yazılarda "diğer" kullanılır.
- [x] v1.0.2:
  - Görünen ad her yerde **NoteClub** (`lib/kimlik.dart`). Kimlik `com.zencros.noteclub`, anahtar ve siyah simge aynı. Beyaz simge yalnız dosya olarak `tasarim/beyaz_simge/` içinde. Yedek dosyasının içindeki tanıtma sözü "Noteclub" kaldı ki eski yedekler açılsın.
  - Çizim: kaligrafi kalemi, kurşun kalemde koyuluk, yana kayan renk sırası (ilk sayfa son kullanılanlar), damlalık, metne uyan fosforlu, düzenlenebilen araç şeridi. Bant aracı istenmedi.
  - Not: Notion gibi çalışan aç kapa, tablo ve iki sütunlu + menüsü; bilgi kutusu.
  - Silmeden önce sorulur: sayfa, klasör, toplu seçim, görev, etkinlik, resim, ses notu. Sorulmayanlar: çizimde seçileni silmek (geri alınır), notta parça silmek (geri alınır), hiç dokunulmamış yeni sayfanın çıkınca kalkması.
  - Diller: ilk açılışta telefonun dili, yoksa İngilizce. Ayarlar > Dil; elle seçilen kalır. Kaynak dil Türkçe, çeviriler `lib/dil/metinler/`.
  - Örnek notlar (aşağıda "Örnek notlar").
  - Boşluğa dokununca klavye açılıp kapanıyordu; düzeldi. Buzlu cam menü açılırken geç geliyordu; ilk kareden geliyor. Kaydırınca başlık saatin altına giriyordu; düzeldi.
  - İleri sürümlerle uyum (aşağıda).
- Kullanıcı bazı önemli kararları verme yetkisini bana bıraktı (24 Aralık).

## Sürümler
| Sürüm | Durum |
|---|---|
| v0.0.1 | çıktı |
| v0.0.2 – v0.0.9 | çıktı |
| v1.0.0 | çıktı |
| v1.0.1 | çıktı, tam sürüm |
| v1.0.2 | çıktı, tam sürüm |
| v1.0.3 | çıktı, tam sürüm |
| v1.0.4 | çıktı, tam sürüm |
| v1.0.5 | çıktı, tam sürüm |
| v1.0.6 | çıktı, tam sürüm |

## v1.0.6 kararları
Kullanıcı not içindeki çizimleri 26 Aralık 13:10'da, aç kapayı 13:24'te çizimlerden onayladı, 14:25'te "Başla" dedi.
- **Çizim parçası** (`cizim_parcasi.dart`, kutusu `cizim_sayfalari.dart`): düğümün alanları `cizim` (kimlik), `oran` (,45 / ,7 / 1), `aciklama`, `yan`. Aynı satırdaki ikinci çizim ayrı parça değil, `yan` alanındaki aynı alanlardır: satır tek parça gibi taşınır, silinir, geri alınır. v1.0.5 bu alanları göstermez ama silmez.
- **Eski çizimler:** boyu yazılmamış çizim Orta sayılır; not açılınca kaydı değişmez.
- **Yan yana:** ikisi yeri eşit bölüşür; menülerinde Boyut ve "Yanına çizim ekle" yoktur, bir satırda en çok iki çizim durur. Biri kaldırılınca diğeri kendi boyuna döner. Boyları farklı kâğıtlar üstten hizalanır.
- **Kâğıtlar:** sondaki boş kâğıtlar notta sayılmaz (paylaşmadaki kural). İlk bakışta dolu olan ilk kâğıt gelir. Son bakılan kâğıt uygulama açıkken hatırlanır, kaydedilmez. Kâğıtların boyu farklıysa kutu kaydırdıkça uzar ya da kısalır.
- **Çoğalt** çizgileri de kopyalar; kopya hemen altta ayrı satırdır. **Resim olarak paylaş** kutuda görünen kâğıdı verir.
- **PDF:** kâğıtta kaydırılamadığı için bütün kâğıtlar alt alta gelir. Yazdırırken koyu kâğıt beyaza döner (çizim sayfasındaki yazdırma gibi); PDF paylaşırken rengi durur.
- **Aç kapa:** + menüsünden gelen kapalıdır; altında satırları olan bir satırdan yapılırsa onlar gizlenmesin diye açık kalır. Ok, içinde yalnız boş satır varsa gridir. Dolu başlığın en başında Enter, üstüne boş liste açar. Kapalı listenin altındaki satırın başında silme tuşu yazıyı görünen başlığa ekler (`kapaliAcKapayaBirlestir`; ekran klavyesinde `AcKapaSilme`, `klavye_olaylari.dart`).
- **Kutudan seçince klavye:** klavye inerken gelen istek yutulabilir; seçimden sonra klavye inince ve 0,9 saniye sonra bir daha istenir, imleç bırakılmaz (`_kutudanDon`). Tabletin yüzen kutusu da klavyeyle açıldıysa klavyeyi geri ister.
- **Enter:** bazı klavyeler (tablete bağlı klavyede Gboard) Enter'ı önerisi süren sözcükle birlikte gönderir; editör bunu satır sonu olarak yazıya katıyordu. `klavye_olaylari.dart` (`SatirSonu`) sözcüğü yazar, sonra gerçek Enter'ı çalıştırır ve klavyeye yeni satırı bildirir (`enter_test`).
- Örnek nottaki grafiğin kâğıdı 420 × 300 oldu; bütün kâğıt görününce altında boşluk kalıyordu. Yalnız yeni kurulumda.

## v1.0.5 kararları
Kullanıcı 26 Aralık 12:00'de "6 farklı kalem var, mantığını iyi araştır, ona göre yap" dedi; Samsung Notes videosu ölçüldü (en, renk, hız). Şerit çizimini 12:31'de onayladı.
- **Kalemlerin mantığı** (`kalem_hissi.dart` basıncı, `kalem_izi.dart` izi hesaplar, `kursun_dokusu.dart` dokuyu üretir):
  - Dolma: yukarı çıkarken ince, inerken kalın; en ağır ağır değişir. Tükenmez: basınçtan neredeyse etkilenmez. Kurşun: basınç koyuluğu değiştirir, doku kâğıda sabittir, kendi üstünden geçince koyulaşır, kalem 50 dereceden çok yatınca genişler ve açılır. Keçeli: düz ve geniş. Fırça: iki ucu sivri, hızlanınca incelir ve solar. Kaligrafi: videodakiyle aynı çıktı, değişmedi.
  - Parmakla çizerken basınç hızdan ve yönden taklit edilir; gerçek ekran kaleminde kalemin basıncı kullanılır.
- **Eski çizgiler değişmez:** yeni iz yalnız `Cizgi.gercek` işaretli çizgilerde. İşaret, kayıttaki bayrak baytının boş bitidir (4); v1.0.4 onu görmez ama silmez, çizgiyi eski iziyle gösterir. Kopyalanan, taşınan çizgi işaretini korur.
- **İki seçimsiz hal:** araçsız açılış (`_okuma`: parmak kaydırır, ekran kalemi çizer) ve Gezinme (`_gezinme`: ekran kalemi de kaydırır). Gezinme'ye bir daha dokununca araçsız hale dönülür; araç seçmek ikisini de kapatır. Saklanmazlar. Boş çizim kalemle açılır.
- **Şerit:** sıra + , Gezinme, araçlar, düzenleme. Telefonda düzenleme düğmesi kayan şeridin sonundadır (kullanıcı: "En sona al"). Gezinme gizlenemez. Şerit simgeleri uygulamanın kendi çizimidir. Kalem kutularının tasarımı aynı; yalnız örnek kıvrımlar gerçek izle çizilir.

## v1.0.4 kararları
Kullanıcı 26 Aralık 02:06'da "Hepsiyle başla" dedi: düzeltmeler ve iki yeni davranış birlikte.
- **Okuma hali:** PDF her açılışta okuma halindedir; bir parmak kaydırır, ekran kalemi yine çizer. Kalem'e (ya da başka araca) dokununca çizim başlar, şeritteki kitap düğmesi okumaya döndürür. Çizim sayfalarında okuma hali yoktur. (v1.0.5'te değişti.)
- **Sayfa kilidi:** kilitli sayfa kaymaz ve büyümez, parmakla çizilir. Kilit saklanmaz: kilitli açılan PDF ilk sayfasında takılı kalırdı. Eski sürümde kilitli bırakılmış sayfa kilitsiz açılır, çizgileri durur. Kilitliyken "Geri al" çalışır; "Sayfa ekle" ve tutamak görünmez. "Parmakla çiz" elle kapatıldıysa kilitte de parmak çizmez.
- **Tutamak:** birden çok sayfası olan PDF ve çizimde, kaydırınca sağda sayfa numarasıyla görünür.
- **+ ve Aa kutusu:** editör, imleç tutamacını 3 saniye sonra gizlerken klavyeyi çağırıyordu; artık çağırmaz. Kutudan önce istenmiş ama geç gelen klavye geri gönderilir.
- **Klavye kutuyu örtmesin:** yavaş tablette tek "kapan" isteği yutulabiliyor. Kutu açıkken klavye ekranda kalırsa 0,7 saniye arayla üç kez daha istenir; yine inmezse kutu yerini klavyeye bırakır (`_ortulmesin`).
- **Klavye inerken dokunma:** Editör, imleç yerinden oynamadıysa klavyeyi yeniden istemiyordu; Android de inmekte olan klavye için gelen isteği yutabiliyordu. Artık her dokunuşta istenir, klavye kapanınca bir kez daha istenir (`_yaziyaDokunuldu`, `_klavyeKapandi`). Yalnız gerçek dokunuş sayılır; geri tuşundan sonra dokunulmazsa klavye kapalı kalır. Üçüncü bir neden sayımda çıktı: parmak, klavye inmeye başlamadan hemen önce değerse dokunuş unutuluyordu (`_parmakIndi`, `_parmakKalkti`). Emülatör sayımı (Android 14 ve 15): telefonda v1.0.3 80 dokunuşun 47'sinde, tablette 20'nin 20'sinde takıldı; v1.0.4 telefonda 240, tablette 60 dokunuşta hiç takılmadı.
- **Arama:** aksansız yazı kopyalanmaz, yalnız ekrana sığan sonuçlar hazırlanır, klavye açılırken arama yinelenmez.
- **Kalem renkleri** temaya değil kâğıda göre görünür. **Büyük yazı:** en uzun sözcüğü sığmayan başlık küçülür, sözcük bölünmez.
- "Yayınla" iş akışında `kapsam`: `tam` (varsayılan) ya da `dar`. Düşen iş yeniden çalıştırılınca aynı APK, main'deki güncel deneme betikleriyle denenir.

## v1.0.3 kararları
- **Kimlik tek yerde:** `lib/kimlik.dart` ve `android/kimlik.properties`; uyuştuğunu `kimlik_test` denetler. Çevirilerde ad yerine `{uygulama}` yazar. Çatallama: `araclar/catalla.py` ve `CATALLAMA.md`. Deneme çatalında ("Kır Defteri", sitesiz) bütün testler çalıştırıldı.
- **Yazdırma:** PDF'i uygulama üretir, `YazdirKanali.kt` Android'in yazdırma ekranına verir. Kâğıt boyu ya da yönü orada değişince yenisi üretilir. Paket kullanılmadı. Yazdırma hizmeti olmayan telefonda "PDF olarak paylaş" önerilir.
- **PDF'te yabancı alfabeler:** gömülü yazı tipinde olmayan alfabelerin paragrafları telefonun kendi yazı tipiyle satır satır resim olarak konur; seçilemez ama doğru görünür.
- **Sağdan sola (Arapça, Urduca):** ekranlar aynalanır; çizim kâğıdı ve araç şeridi, şifre tuşları, saat seçici ve ses çizgisi aynalanmaz. Notta her satırın yönü yazılan dile göre belirlenir. Ortak yardımcılar `lib/ortak/parcalar.dart`: `SoldanSaga`, `DilinYonu`.
- **Web sitesi** düz yazıdır, açılmaz; uygulama internete bağlanmaz.

## Lisans kararı
- `flutter_local_notifications` paketi derlemede `desugar_jdk_libs` ister; onun lisansı GPL (sınıf yolu istisnalı). Tarif "GPL/AGPL kullanma" dediği için paket çıkarıldı, bildirimleri `Hatirlatmalar.kt` kendisi kuruyor.

## Depodaki paket kopyası
- `paketler/sqflite_android`: veritabanı paketinin düzeltilmiş kopyası. Nedeni ve ne zaman kaldırılacağı klasördeki README'de.

## Kilit ve yedek kararları
- Şifrenin yalnız özeti saklanır; özet telefonun anahtar deposundaki, dışarı çıkmayan bir anahtarla karılır. Yedeğe girmez, geri yüklemede bu telefonun kilidi kalır.
- Kilit için paket kullanılmadı: `KilitKanali.kt` Android'in kendi parmak izi penceresini açar (Android 9 ve üstü; daha eskide yalnız şifre).
- Uygulamanın açtığı ekranlar (galeri, dosya, paylaşma) `startActivityForResult` ile anlaşılır; 10 dakikadan uzun kalınırsa yine sorulur.
- Kilitli klasörün içindekiler klasör dışında hiçbir yerde görünmez (arama, Sabitlenenler, Kaldığın yer). Kendisi kilitli sayfa aramada adıyla, içeriksiz çıkar.
- Uygulama kilidi kapalıyken kilitli bir sayfa açık bırakılıp süre dolarsa kilit ekranı gelir; "Kilitli sayfayı kapat" ile şifresiz devam edilebilir.
- Otomatik yedekler uygulamanın içinde durur, çünkü Belgeler klasörünü başka uygulamalar okuyabilir ve yedekte kilitli sayfalar da var.
- Geri yükleme önce kenarda açılıp denenir, sonra yer değiştirir. Yarıda kesilirse `yarimYuklemeyiToparla` açılışta ya bitirir ya eskiye döner.

## Örnek notlar
- Yalnız yeni kurulumda bir kez konur (`ayarlar.ornek`): bekliyor, eklendi, geçildi. Silinince, güncellemede ve yedekten dönünce gelmez. Ayarlar > "Örnek notları ekle" yeniden koyar; aynı adda klasör varsa "Örnekler 2" olur.
- Metinler `assets/ornek/{tr,en,es,pt,de,fr,it}.txt`; diğer dillerde İngilizcesi. Çizimler uygulamanın kendi çizgileriyle kurulur, el yazısı `araclar/ornek/el_yazisi.py` ile hazırlanır.
- Yarın 10:00'a bir etkinlik de konur; görev değildir ki gecikmiş görünmesin.
- Klasörün, notların ve ilk çalışma alanının adı kurulduğu dilde kalır, dil değişince çevrilmez: kullanıcının notudur.
- Hepsi tek işlemde yazılır; bir dosya bile okunamazsa hiçbiri konmaz, uygulama boş açılır.

## İleri sürümlerle uyum
- Bilinmeyen not parçası "Bu parça daha yeni bir sürümden" diye görünür, kayıtta aynen kalır. Bilinmeyen sayfa türü listede durur, taşınır, kopyalanır, yedeklenir ama açılmaz.
- Resim, ses ve çizim sayfasında tanınmayan alanlar sayfa burada kaydedilse de korunur (`lib/veri/ileri_uyum.dart`; yeni alan eklenince adı oradaki listeye yazılır). Bilinmeyen kâğıt deseni düz görünür, adı kayıtta kalır.
- Veri düzeni daha yeni olan yedek açılmaz, "önce uygulamayı güncelle" denir; hiçbir şey silinmez.
- Araç şeridi ve kalem ayarları gibi telefona özel seçimlerde bilinmeyenler ilk haline döner.

## Hata durumları
| Durum | Ne olur | Test |
|---|---|---|
| Telefon doluyken yazmak | Yazı bellekte durur, "Kaydedilemedi" denir, 4 saniyede bir yeniden denenir, kaydedilmeden çıkılırken sorulur | `not_test`, emülatör (E05) |
| Kayıt dosyası açılamaz | Hiçbir şey silinmez, "Yeniden dene" ekranı gelir | elle |
| Yazarken uygulama kapanır | Son yarım saniyeye kadar yazılan durur; uygulama arkaya geçerken hemen kaydedilir | emülatör |
| Klasörü kendi içine taşımak | Satırı soluktur, içine girilmez; istense de yapılmaz | `kitaplik_test`, senaryo B21 |
| Yer seçerken klasör silinir | Hâlâ duran en yakın üst klasöre çıkılır | senaryo B08, B26 |
| Yer seçerken kilitli klasöre girilir | İçi görünmez, orada klasör açılamaz, ama içine eklenebilir | senaryo B12 |
| Güncellemeden önce 50 eski hali olan not | En yeni 20'si görünür, fazlası ilk temizlikte silinir | senaryo S01 – S03 |
| Geçmiş doluyken en eski hale dönülür | Yer açmak için o hal silinmez, not ona döner | senaryo S17 |
| Eski hal açıkken geçmiş temizlenir | "Bu eski hal artık yok" denir, not değişmez | senaryo S25 |
| Çöpten dönen öğenin eski yeri de çöpte | Aynı alanda kitaplığın en üstüne döner | `kitaplik_test` |
| Kalıcı silinen klasörün içinden önceden ayrıca silinmiş sayfa | Çöpte kalır | `kitaplik_test` |
| Açık alan ya da açık klasör silinir | Başka alana ya da kitaplığa geçilir | `alan_test`, `kitaplik_test` |
| Aynı, çok uzun, emojili ad; boş ad | İlk üçü olur, boş ad kaydedilmez | `kitaplik_test` |
| Çift dokunuş | Tek klasör, tek kopya, tek not | `kitaplik_test` |
| 300 klasör, 30 kat, 4000 sayfa | Liste ve arama hızlı kalır | `kitaplik_test` |
| Bilinmeyen parça, sayfa türü ya da alan | Açılır, bozulmaz, silinmez | senaryo IU01 – IU09 |
| Örnek dosyası okunamaz | Uygulama örneksiz açılır, yarım örnek kalmaz | senaryo OR04 – OR06 |
| Dil bizde yok ya da kayıttaki dil tanınmıyor | İngilizce ya da telefonun dili | senaryo DL16, DL27 |
| Yazarken dil değişir | Yazı ve imleç yerinde kalır | senaryo DL20 |
| Silme sorusunda vazgeçmek, geri tuşu, dışarı dokunmak | Hiçbir şey silinmez, seçim durur | senaryo SO01 – SO12 |
| Çizim nottayken kaydı kaybolmuş | Kutusunda "Boş çizim" yazar, not açılır, dokununca çizilebilir | senaryo NC23 |
| Çizim parçasının alanları bozuk | Çizim orta boyda görünür | senaryo NC02 |
| "Yanına çizim ekle" deyip çizmeden dönmek | Yanına hiçbir şey konmaz | senaryo NC18 |
| Menü açıkken çizim silinmiş | Seçim hiçbir şeyi değiştirmez | senaryo NC31 |
| Telefon doluyken çizimi çoğaltmak | "Kaydedilemedi" denir, notta yarım kopya kalmaz | senaryo NC32 |
| Tabloda karışık işler | Hücreler hiç kaybolmaz, geri alınır | senaryo TB11 – TB22 |
| Eski sürümden geçiş | Her veri adımı ayrı denenir; yayından önce eski APK'nın üstüne kurulur | `gecis_test`, "Yayınla" |

| Tablo hücresine başka parça eklemek | Parça tablonun altına gelir | `not_tam_test` |
| Pencereden (formül, bağlantı) dönünce klavye kapanır, açılır | İmleç yerinde kalır | `not_tam_test`, emülatör |
| Notun resmi bulunamaz ya da bozuktur | Yerinde "Resim bulunamadı" yazar, not açılır, PDF çıkar | `not_tam_test` |
| Çizim kaydının bir kısmı bozuktur | Bozuk çizgi atlanır, kalanı açılır | `cizim_test` |
| Çok büyük çizim ya da not (2 MB üstü) | Parça parça okunur; Android'in satır sınırına takılmaz | `cizim_test` |
| Çizerken ikinci parmak değer | Yeni başlayan çizgi silinir, kâğıt kayar; uzun çizgi sürer | `cizim_test` |
| Kalemle yazarken avuç değer | Avuç yok sayılır | `cizim_test` |
| Özel renk kâğıtla aynı tonda kalır | Tonu ters çevrilir, görünür kalır | `cizim_test` |
| Hiç dokunulmamış çizim | Listede kalmaz | `cizim_test` |
| Bildirim izni reddedilir | Görev kaydedilir, hatırlatma gelmeyeceği söylenir, "Ayarlar" düğmesi çıkar | `gorev_test`, emülatör |
| Kayıt sürerken ekran kapanır, başka uygulamaya geçilir | Kayıt sürer, bildirimden bitirilebilir | emülatör |
| Kayıt sürerken uygulama ya da telefon kapanır | Ham kayıt durur; sonraki açılışta sayfasına yazılır, sayfası yoksa "Kurtarılan kayıt" olur | `ses_test`, emülatör |
| Kayıt biterken yer kalmaz | Ham dosya silinmez, yer açılınca kurtarılır | `ses_test` |
| Mikrofon izni yok, mikrofon meşgul | Söylenir, boş sayfa kalmaz | `ses_test` |
| Kaydederken sayfa silinir ya da kopyalanır | Silinince kayıt biter ve geri alınabilir; kopya kaydı sahiplenmez | `ses_test` |
| Bozuk ya da kaybolmuş ses, resim, PDF | Sayfa açılır, durum söylenir | `ses_test`, `pdf_resim_test` |
| Parolalı ya da bozuk PDF | Söylenir, sayfa ve dosya kalmaz | `pdf_resim_test`, emülatör |
| Taramada izin yok, kamera yok, çekim olmaz | Nedeni yazar, galeriden devam edilebilir | `pdf_resim_test` |
| Taramadan sayfalar varken çıkmak | Önce sorulur | `pdf_resim_test` |
| Belge bulunamaz | Bütün fotoğraf seçili gelir, köşeler elle sürüklenir | `tarama_test` |
| Bildirim sistemi hiç çalışmaz | Görevler yine çalışır | `gorev_test` |
| Görev biter, silinir, saati değişir | Eski hatırlatma kalkar | `gorev_test` |
| Telefon yeniden başlar, uygulama güncellenir | Hatırlatmalar yeniden kurulur; telefon kapalıyken saati geçenler açılınca hemen gösterilir | emülatör |
| Saat ya da saat dilimi değişir | Hatırlatma yazılan yerel saatte gelir | emülatör |
| Saat dilimi değişir | Uygulama açılınca yeni yerel saate göre yeniden kurulur | elle |
| 200'den çok saatli iş | En yakın 200'ü kurulur, kalanlar uygulama açıldıkça | `gorev_test` |
| Notta her şey geri alınır, yeni şey yazılır, Yinele'ye basılır | Eski adım yeni yazıya karışmaz; Yinele bütün adımları sırayla getirir | `not_test` |
| Günü geçen görev | "Bugün" grubunda kırmızı tarihle kalır | `gorev_test` |
| Gece yarısı uygulama açıkken geçer | "Bugün" kendiliğinden yeni güne döner | elle |
| Saat 23'ten sonra saat seçmek | Hazır gelen saat geçmişe düşmez | `gorev_test` |

## Önemli kararlar
- **Çizim kaydı:** her kâğıt ayrı satır (`kagitlar`), ikili düzen (`cizim_kodu.dart`). Kâğıt eni 420 birim = A4. Belge değişmez nesnedir; geri alma eski belgeyi geri koyar.
- **Çizimde sürüm geçmişi yok:** geri alma sayfa açıkken 100 adımdır.
- **İlk kalem görülünce** parmak çizmez olur; çizimin ⋯ menüsünden değişir.
- **Flutter 3.41.9:** `appflowy_editor` 6.2.0 daha yeni Flutter ile (3.44 ve sonrası) derlenmiyor.
- **`image` 4.11.0'ın altında:** 4.11.0 bu bağımlılık takımıyla derlenmiyor.
- **Kayıt:** SQLite (`sqflite`). Geçişler `lib/veri/veritabani.dart` içinde numaralı adımlar; eski adım değiştirilmez, yenisi eklenir.
- **AppFlowy lisansı:** MPL-2.0 seçeneği, paket değiştirilmeden kullanılıyor.
- **Sürüm çıkarma:** Çalışma ortamı git etiketi gönderemiyor; "Yayınla" elle başlatılır, etiketi kendisi oluşturur.
- **İlk alanın adı:** "Kişisel", kullanıcı değiştirebilir.
- **Süzgeçler:** Tümü dışındakiler alt klasörlerin sayfalarını da gösterir.
- **Arama:** yalnız açık çalışma alanında.
- **Görevler:** bütün çalışma alanlarında ortak. Etkinlikler yalnız Takvim'de ve ana sayfadaki gün listesinde görünür.
- **Hatırlatma:** işin tam saatinde gelir. Tam saat izni kapatılmışsa birkaç dakika kayabilir.
- **Telefon yalnız dikey, tablet iki yön:** sınır 600 dp.

## Tasarımı bende olan ekranlar
Nereye eklensin ve nereye taşınsın, alan düzenleme, silinen alanlar, yeni klasör, Kutular görünümü, çöp kutusu, arama, Aa paneli, sürüm geçmişi, formül ve bağlantı pencereleri, paylaş menüsü, çizimin ⋯ ve + menüleri, Sayfalar penceresi, renk seçici, hazır kalemler, gün ve saat seçme, görev düzenleme.

## Nasıl çalışılır
- Yerelde Android SDK yok. `flutter analyze` ve `flutter test` yerelde, APK ve emülatör GitHub Actions'ta.
- "Dene": `araclar/dene_*.py` dosyasını emülatörde çalıştırır, ekranları iş kaydına `@@EKRAN` satırlarıyla yazar.
- "Yayınla": imzalı APK, imza denetimi, önceki sürümün üstüne kurma denemesi, sonra Releases (v0.x ön sürüm, v1.0.1 ve sonrası tam sürüm).
- `test/ekran/`: ekran görüntüsü üretir, `flutter test --update-goldens test/ekran`, çıktı `test/ekran/cikti/` (depoya girmez).

## Bilinen hatalar
Yok.

## Test edilemeyenler
Gerçek telefonda deneme yapılamıyor; emülatör kullanılıyor. Kalem basıncı, gerçek avuç teması ve kalem düğmesi yalnız taklitle denendi.
| Tablet döndürülür, ekran bölünür | Açık sayfa ve yazılan durur; yatayda listenin yanına, dikeyde tam ekrana geçer, dar pencerede telefon düzeni gelir | `tablet_test` |
| Aynı sayfa iki yerde açılmak istenir | İkincisi açılmaz, açık olana dönülür; yan yanayken "zaten açık" denir | `tablet_test` |
| Yan yana sayfalardan biri kapanır ya da silinir | Diğeri bütün ekranı kaplar | `tablet_test` |
| Bölmede başka sayfaya geçerken kaydedilmemiş yazı | Önce kaydedilir; kaydedilemezse geçiş durur, sorulur | `tablet_test`, `not_test` |
| Telefonun saati geri alınır | Kilit dönüşte sorulur, 30 saniyelik bekleme uzamaz | `kilit_test` |
| Şifre unutulur, telefonda ekran kilidi yok | Sıfırlanamaz; bu, şifre konurken söylenir | `kilit_test` |
| Kilitli klasörden sayfa taşınır, çöpten döner, kopyalanır | Kilidi üstünde kalır | `kilit_test` |
| Yedek dosyası yarım, bozuk, yabancı ya da daha yeni sürümden | Söylenir, notlar olduğu gibi kalır | `yedek_test`, emülatör |
| Geri yüklerken telefon kapanır | Açılışta ya yenisi tamamdır ya eskisi yerindedir | `yedek_test` |
| Yedek için yer yok | Söylenir; gece yedeğinde Ayarlar'da yazar | `yedek_test` |
