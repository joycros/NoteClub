# Kurgusal senaryolar

Bir insanın uygulamada yapabileceği şeyler, adım adım denenir. Aşağıdaki liste otomatik çalışan senaryolardır; her düzeltmeden sonra hepsi yeniden çalışır. Bütün veriler uydurmadır.

Numarasında R olanlar rastgele işlem dizileridir: her biri 80 ile 150 arasında karışık işlem yapar ve her adımda kaydın bozulmadığına bakar. Dizi numarası sabittir, aynı dizi her seferinde aynı işlemleri yapar.

## Senaryoların bulduğu hatalar

| Bulan | Hata | Durum |
|---|---|---|
| N21, NR dizileri | Notta "Yinele" art arda basınca yalnız ilk adımı getiriyordu; her şey geri alınıp yeni bir şey yazılınca eski adım yeni yazıya karışıyor, not bozulabiliyordu | v0.0.6'da düzeldi |
| Y05 | İçi boş gelen yedek dosyası "yüklendi" sayılıp notların yerine boş kitaplık konuyordu | v0.0.9'da düzeldi |
| Kod incelemesi, S17 | Geçmiş doluyken en alttaki en eski hale dönmek istenince o hal yer açmak için siliniyor, not değişmediği halde "dönüldü" deniyordu | v1.0.1'de düzeldi |
| Ekran gezisi | Fransızca, Almanca, Lehçe, Felemenkçe, Malayca ve Macarcada silgi kutusundaki bir satır sığmıyordu | v1.0.2'de düzeldi |
| BC dizisi | Menüler açılırken buzlu cam ancak geçişin sonunda geliyordu (kullanıcı videosu) | v1.0.2'de düzeldi |
| SA dizisi | Kaydırınca başlık saatin altına giriyordu | v1.0.2'de düzeldi |
| `klavye_test` | Notun altındaki boşluğa dokununca klavye açılıp kapanıyordu (kullanıcı videosu) | v1.0.2'de düzeldi |
| YA03 | Kapalı ve dolu aç kapanın altındaki satırın başında silme tuşuna basınca yazı da imleç de içerideki gizli satıra gidiyordu | v1.0.6'da düzeldi |
| YA02 | Dolu aç kapa başlığının en başında Enter'a basınca başlık, içindekilerden ayrılıyordu | v1.0.6'da düzeldi |
| NC15 | Aç kapanın içine eklenip hiç çizilmeyen boş çizim notta kalıyordu | v1.0.6'da düzeldi |
| Kod incelemesi | 2 MB'tan uzun notun eski hali Android'in okuma sınırına takılıp açılmayabiliyordu | v1.0.1'de düzeldi |

## Telefon ve tablet emülatöründe bulunan hatalar

| Hata | Durum |
|---|---|
| Klavye daha inerken + kutusundan bir şey seçilince klavye gelmiyor, imleç kayboluyor, ardından yazılan harfler boşa gidiyordu | v1.0.6'da düzeldi |
| Tablette yazarken + kutusundan bir şey seçilince klavye geri gelmiyordu; yazıya yeniden dokunmak gerekiyordu | v1.0.6'da düzeldi |
| Tablete bağlı klavyede sözcükten hemen sonra basılan Enter yeni satır açmıyor, yazı aynı satırın içinde alta geçiyordu | v1.0.6'da düzeldi |
| Aç kapa oku ile başlığı ekran okuyucuda tek düğme sayılıyordu; oka basınca başlığa gidiliyordu | v1.0.6'da düzeldi |
| Nottaki + ve Aa kutusu 3 saniye sonra kendiliğinden kapanıyor, klavye geliyordu | v1.0.4'te düzeldi |
| Klavye geri tuşuyla inerken yazıya dokununca klavye geri gelmiyordu | v1.0.4'te düzeldi |
| Tablette klavye geç gelince açık + kutusunun üstünü örtüyordu | v1.0.4 çıkmadan düzeldi |
| 6000 not varken arama yavaş telefonda uygulamayı donduruyordu | v1.0.4'te düzeldi |
| PDF ve çizimde iki parmakla kaydırıp bırakınca sayfa akmadan duruyordu | v1.0.4'te düzeldi |
| Yazdırılan çizimin kâğıdı ekrandaki gibi hafif kırık beyazdı, yazıcı zemini nokta nokta basacaktı | v1.0.3'te düzeldi |
| Tablette bağlı klavyeyle yazmaya başlayınca Android ekrandaki klavyeyi indiriyor, uygulama bunu "yazma bitti" sanıp imleci bırakıyordu; kalan harfler kayboluyordu | v1.0.2'de düzeldi |
| Tablette dikey tutarken açılan sayfa, tablet yan çevrilince listenin yanına geçmiyor, bütün ekranı kaplıyordu | v0.0.8'de düzeldi |
| Uzun bildirimler (örneğin "Bu dosya açılamadı, bozuk olabilir") okunmadan kayboluyordu | v0.0.6'da düzeldi |
| Ayarlarda aç kapa satırlarının yalnız küçük düğmesi çalışıyor, satırın kendisine basınca bir şey olmuyordu | v0.0.9'da düzeldi |
| "Dosyadan seç" boş bir liste açıyor, yedeği bulmak için klasör klasör gezmek gerekiyordu; şimdi doğrudan yedeklerin klasörü açılır | v0.0.9'da düzeldi |
| Bağlı klavye kullanılınca ekranın çevresinde ince yeşil çizgi kalıyordu | v0.0.9'da düzeldi |
| Çok büyük yazıda ve çok dar ekranda 8 yerde yazı ya da düğme sığmıyordu | v0.0.9'da düzeldi |
| Bazı düğmelerin adı ekran okuyucuda iki kez ya da hiç okunmuyordu | v0.0.9'da düzeldi |
| Nota formül ya da resim ekleyip dönünce "Yapıştır, Tümünü seç" kutusu kendiliğinden açılıyor, imleç bazen şeridin altında kalıyordu | v0.0.9'da düzeldi |
| Telefon tamamen dolup sonra yer açılınca kayıtlar takılı kalıyor, uygulama kapanana kadar hiçbir şey kaydolmuyordu | v0.0.9'da düzeldi |
| Kilit özelliği eklenince galeriden resim seçme hiç açılmaz olmuştu | v0.0.9 çıkmadan düzeldi |
| Yavaş telefonda nota formül ekleyip dönünce imleç ve araç şeridi kayboluyordu | v0.0.9'da düzeldi |
| Tabloda bağlı klavyenin Enter tuşu sağdaki hücre yerine alt satıra geçiyordu | v0.0.9'da düzeldi |
| Android 9'da kamera netlemede takılırsa belge tarama ekranı kilitleniyordu; şimdi kamera yeniden açılıyor ve "yeniden dene" deniyor | v1.0.0'da düzeldi |

## Emülatörde denenen uzun senaryolar

Yazma ve dokunma dışarıdan, gerçek bir kullanıcı gibi yapılır; dosyaları `araclar/dene_*.py`.

| No | Yapılan | Beklenen |
|---|---|---|
| E01 | Yazıp bir saniye sonra uygulama zorla kapatılır | Yazılan durur |
| E02 | Yazarken başka uygulamaya geçilir, telefon uygulamayı bellekten atar | Yazılan durur |
| E03 | Kamera ve mikrofon izni verilmez | Ne yapılacağı söylenir, boş sayfa kalmaz |
| E04 | PDF seçerken telefon uygulama ekranını kapatır | PDF yine açılır |
| E05 | Telefonda hiç yer kalmamışken yazılır, sonra yer açılır | Yazılan ekranda durur, yer açılınca kaydolur |
| E06 | Telefonun yazısı ve görüntüsü en büyük yapılır | Bütün sayfalar kullanılır |
| E07 | 6000 not, 200 klasör varken açılır, kaydırılır, aranır | Takılmaz |
| E08 | Bir ders günü: not, yapılacak, sabitleme, çizim, görev, silme, geri alma, kapatıp açma | Hepsi yerinde |
| E09 | 40 sayfalık PDF okunur, tutamakla sona gidilir, kilitlenip çizilir, yeniden açılır, ekran çevrilir (telefon ve tablet) | Parmak kaydırır; kilitliyken sayfa oynamaz, çizilir; çizilen kaydolur |
| E10 | + ve Aa kutusu açılıp 6 saniye beklenir, başlığa geçilir (telefon; tablette iki yönde ve klavyesiz de) | Kutu açık, klavye kapalı kalır |
| E11 | Klavye geri tuşuyla inerken aynı yere ve başka yere, 0 ile 0,7 saniye arasında on ayrı anda dokunulur | Klavye her seferinde geri gelir; dokunulmazsa kapalı kalır |
| E12 | v1.0.3 içi dolu bırakılır; üstüne yenisi kurulur, ayrıca yedeği temiz kuruluma yüklenir | Bütün kayıtlar ve dosyalar aynı kalır |
| E13 | Yazıya dokunulup klavye gelmeden, 0 ile 1,2 saniye arasında + ya da Aa açılır (telefon ve tablet) | Kutu ile klavye üst üste kalmaz; yazıya dokununca klavye gelir |
| E14 | Not içindeki çizim: boylar, sayfa geçişi, yanına ekleme, açıklama, çoğaltma, paylaşma, kaldırıp geri alma (telefon, tablet, Android 10) | Kâğıdın tamamı görünür; kapatıp açınca hepsi yerinde |
| E15 | Aç kapa gerçek klavyeyle: ekleme, Enter, içine yazma, kapatma, altındaki satırın başında silme | Yazı gizli satıra karışmaz |
| E16 | 45 çizimli not hızla iki yöne kaydırılır | Uygulama kapanmaz, çizimler yerinde |
| E17 | v1.0.5 içi dolu bırakılır; üstüne yenisi kurulur, yedeği temiz kuruluma yüklenir | Çizimler ve aç kapalar aynı kalır |

<!-- liste -->

**729 senaryo, 729 geçti, 0 kaldı.**

## Kitaplık, klasör, arama, çalışma alanı (72)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| K01 | 5 ders klasörü, her birine 4 sayfa eklenip uygulama kapatılıp açılır | Klasörler eklenme sırasıyla, sayıları 4 olarak döner | geçti |
| K02 | Üç kat iç içe klasörün en altına sayfa eklenir | Üstteki bütün klasörlerin sayısı artar, yol doğru yazılır | geçti |
| K03 | Orta klasör silinir, sonra çöpten geri alınır | Alt klasör ve sayfa eski yerine, aynı yolla döner | geçti |
| K04 | Önce sayfa, sonra klasörü, sonra üst klasörü silinir; sayfa geri alınır | Sayfa kitaplığın en üstünde görünür, klasörler çöpte kalır | geçti |
| K05 | Üst klasör geri alınır ama ayrıca silinmiş alt klasör çöpte bırakılır | Yalnız üst klasör görünür, alttaki çöpte kalır | geçti |
| K06 | Klasör A, B içine; sonra B, A içine taşınmak istenir | İkincisi yapılmaz, hiçbir klasör kaybolmaz | geçti |
| K07 | Bir klasör ile onun içindeki sayfa birlikte seçilip başka yere taşınır | İkisi de hedefe gider, sayfa iki kez sayılmaz | geçti |
| K08 | Klasör, içinde kendisiyle aynı adlı klasör olan yere taşınır | İkisi de durur, karışmaz | geçti |
| K09 | Kopyanın kopyası alınır, sonra asıl silinir | Kopyalar içleriyle birlikte sağlam kalır | geçti |
| K10 | Sayfanın kopyası değiştirilir | Asıl sayfanın yazısı değişmez | geçti |
| K11 | Adı boş bırakılmış not sayfası kopyalanıp silinir ve geri alınır | Her yerde "Adsız not" diye görünür, türü değişmez | geçti |
| K12 | Adı boş bırakılmış çizim sayfası kopyalanıp silinir ve geri alınır | Her yerde "Adsız çizim" diye görünür, türü değişmez | geçti |
| K13 | Adı boş bırakılmış ses sayfası kopyalanıp silinir ve geri alınır | Her yerde "Adsız ses" diye görünür, türü değişmez | geçti |
| K14 | Adı boş bırakılmış resim sayfası kopyalanıp silinir ve geri alınır | Her yerde "Adsız resimler" diye görünür, türü değişmez | geçti |
| K15 | Adı boş bırakılmış PDF sayfası kopyalanıp silinir ve geri alınır | Her yerde "Adsız PDF" diye görünür, türü değişmez | geçti |
| K16 | Sabitlenen sayfa silinir, geri alınır | Çöpteyken Sabitlenenler boşalır, dönünce yine sabittir | geçti |
| K17 | Sabitlenen sayfa kopyalanır | Kopya sabit değildir, simgesi aynıdır | geçti |
| K18 | 12 sayfa sırayla açılır | Kaldığın yer son açılan 8 sayfayı, en yenisi başta gösterir | geçti |
| K19 | Eski bir sayfa yalnız açılıp bakılır | Kaldığın yer başına gelir ama değişme tarihi değişmez | geçti |
| K20 | Sayfa başka klasöre taşınır, sonra yeni klasörü silinir ve kalıcı yok edilir | Sayfa da klasörle gider, eski klasör boş kalır | geçti |
| K21 | 10 klasör açılır | İlk sekizi ayrı renktedir, dokuzuncuda renkler başa döner | geçti |
| K22 | Ayarlardan "Hep aynı renk: Pembe" seçilip 3 klasör açılır | Üçü de pembedir, eski klasörler değişmez | geçti |
| K23 | Ayarlardan "Rastgele" seçilip 40 klasör açılır | En az 5 ayrı renk çıkar, hepsi uygulamanın renklerindendir | geçti |
| K24 | Alt klasör "Kendi rengi" iken mavi klasörün içine 3 klasör açılır | Alt klasörler sırayla kendi renklerini alır | geçti |
| K25 | Alt klasörü olan klasörün rengi değiştirilir, biri elle boyanmıştır | Elle boyanan kalır, diğerleri yeni rengi alır | geçti |
| K26 | Rengi üstünden gelen klasör başka renkli klasöre taşınıp çöpe atılır, geri alınır | Yeni üst klasörünün rengindedir | geçti |
| K27 | Kitaplıkta "ISI" aranır | Yalnız Isı ve sıcaklık bulunur | geçti |
| K28 | Kitaplıkta "isi" aranır | Yalnız Isı ve sıcaklık bulunur | geçti |
| K29 | Kitaplıkta "İSTANBUL" aranır | Yalnız istanbul turu bulunur | geçti |
| K30 | Kitaplıkta "ıstanbul" aranır | Yalnız istanbul turu bulunur | geçti |
| K31 | Kitaplıkta "şeker" aranır | Yalnız Şeker hesabı bulunur | geçti |
| K32 | Kitaplıkta "SEKER" aranır | Yalnız Şeker hesabı bulunur | geçti |
| K33 | Kitaplıkta "tur plan" aranır | Yalnız istanbul turu bulunur | geçti |
| K34 | Kitaplıkta "plan   tur" aranır | Yalnız istanbul turu bulunur | geçti |
| K35 | Kitaplıkta "%" aranır | Yalnız %50 indirim bulunur | geçti |
| K36 | Kitaplıkta "_" aranır | Sonuç çıkmaz | geçti |
| K37 | Kitaplıkta "d'ü" aranır | Yalnız Mehmed'ün notu bulunur | geçti |
| K38 | Kitaplıkta "🙂" aranır | Yalnız gülen 🙂 yüz bulunur | geçti |
| K39 | Kitaplıkta "zzz" aranır | Sonuç çıkmaz | geçti |
| K40 | Kitaplıkta "   " aranır | Sonuç çıkmaz | geçti |
| K41 | Aranan kelime bir sayfanın adında, diğerinin yazısında geçer | Adında geçen önce gelir | geçti |
| K42 | Başka çalışma alanındaki not aranır | Bu alanda çıkmaz, o alana geçince çıkar | geçti |
| K43 | Sayfanın yazısı değiştirilip hemen aranır | Yeni kelime bulunur, eskisi bulunmaz | geçti |
| K44 | Ada göre sıralanır: Çilek, Dut, Cam, İncir, Izgara, Zar | Türk alfabesine göre Cam, Çilek, Dut, Izgara, İncir, Zar olur | geçti |
| K45 | Sıralama ve görünüm değiştirilip uygulama kapatılıp açılır | Seçimler hatırlanır | geçti |
| K46 | Klasör, içindekilerle başka çalışma alanına taşınır ve alan silinir | Alan geri alınınca klasör ve içi yerindedir | geçti |
| K47 | Açık olan çalışma alanı silinir | Başka bir alana geçilir, sayfa eklenince oraya gider | geçti |
| K48 | İki alanda da çöpe sayfa atılıp birinin çöpü boşaltılır | Diğer alanın çöpü durur | geçti |
| K49 | 15 çalışma alanı açılır, 14ü silinmeye çalışılır, sonuncusu da | Bir alan her zaman kalır | geçti |
| KR01 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 1) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR02 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 2) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR03 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 3) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR04 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 4) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR05 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 5) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR06 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 6) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR07 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 7) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR08 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 8) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR09 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 9) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR10 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 10) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR11 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 11) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR12 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 12) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR13 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 13) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR14 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 14) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR15 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 15) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR16 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 16) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR17 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 17) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR18 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 18) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR19 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 19) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| KR20 | Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, kilitle, alan değiştir (dizi 20) | Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan okunan ile ekrandaki aynıdır | geçti |
| K50 | 60 klasör ve 200 sayfa varken Kitaplık açılıp en alta kaydırılır | Takılmadan kayar, son sayfa menünün altında kalmaz | geçti |
| K51 | Klasörün içindeyken + ile not eklenir | O klasör hazır seçilidir, not oraya gider | geçti |
| K52 | Bir klasör ile bir sayfa birlikte seçilip silinir, Geri al denir | İkisi de tek dokunuşla döner | geçti |

## Nereye eklensin, taşıma ve Kitaplık menüsü (27)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| B01 | Ana sayfada + ve Not a basılır, hiç klasöre girmeden Buraya ekle denir | Not en üste, hiçbir klasöre girmeden eklenir | geçti |
| B02 | Kitaplık’ta Fizik › Elektrik açıkken + ve Not a basılır | Seçim Elektrik’te başlar, tek dokunuşla oraya eklenir | geçti |
| B03 | Kitaplık’ta Fizik açık bırakılıp ana sayfadan + ile not eklenir | Ana sayfadan hep en üstte başlar | geçti |
| B04 | Üç kat inilir, geri tuşuna dört kez basılır | Her basış bir kat çıkar, sonra Ekle menüsüne döner, sonra kapanır | geçti |
| B05 | Üç kat inilip yoldaki Fizik adına, sonra Kişisel’e dokunulur | Ara katlar atlanıp doğrudan oraya dönülür | geçti |
| B06 | Boş klasöre girilir, orada Yeni klasör açılır, içine not eklenir | Yeni klasörün içine girilir, not oraya gider | geçti |
| B07 | Yeni klasör penceresi açılıp vazgeçilir | Aynı klasörde kalınır, klasör eklenmez | geçti |
| B08 | Pencere Elektrik’teyken Elektrik, sonra Fizik silinir | Hâlâ duran en yakın üst klasöre çıkılır, not kaybolmaz | geçti |
| B09 | Ses için klasöre girilip seçilir, ses penceresinden geri dönülür | Aynı klasöre dönülür, baştan seçmek gerekmez | geçti |
| B10 | 12 kat iç içe, uzun adlı klasörlerin en altına inilir | Yolun sonu görünür, hiçbir yazı taşmaz, not en alta eklenir | geçti |
| B11 | %200 yazı ve 320 birim genişlikte 30 klasör arasından sonuncusu seçilir | Liste kayar, düğme hep görünür, taşma olmaz | geçti |
| B12 | Kilitli klasöre girilir | İçindekiler görünmez, Yeni klasör çalışmaz, ama içine eklenebilir | geçti |
| B13 | Buraya ekle düğmesine iki kez hızla basılır | Tek not açılır | geçti |
| B14 | Yeni klasör simgesi ile renkli klasör simgelerinin boyuna bakılır | Ekleme ve taşıma penceresinde hepsi aynı boydadır | geçti |
| B15 | Kitaplık ada göre sıralıyken yer seçilir | Klasörler burada da ada göre gelir | geçti |
| B20 | Fizik’teki not Kimya’ya taşınır | Pencere Fizik’te açılır, orada düğme çalışmaz; Kimya’ya taşınır | geçti |
| B21 | Fizik klasörü taşınırken kendi satırına dokunulur | Satır soluktur, içine girilmez; Kimya’nın içine taşınır | geçti |
| B22 | Taşıma penceresinde iki kat inilip geri tuşuna basılır, sonra dışarı dokunulur | Geri bir kat çıkar; dışarı dokununca pencere kapanır, bir şey taşınmaz | geçti |
| B23 | İki çalışma alanı varken not diğer alanın klasörüne taşınır | Yol Alanlar’dan başlar, orada düğme çalışmaz; not diğer alana geçer | geçti |
| B24 | Not taşınırken diğer alanda Yeni klasör açılır | Klasör o alanda oluşur, not oraya gider, açık alan değişmez | geçti |
| B25 | Tek çalışma alanı varken taşıma penceresi açılır | Yolda Alanlar görünmez, geri tuşu en üstte pencereyi kapatır | geçti |
| B26 | Pencere açıkken hedef klasör silinir, sonra Buraya taşı denir | Bir üst klasöre taşınır, çöpteki klasöre gitmez | geçti |
| B27 | Farklı klasörlerdeki notlar birlikte seçilip taşınmak istenir | Pencere hepsinin ortak üst klasöründe açılır | geçti |
| B30 | Menü açılır, sırayla her sıralama ve görünüm seçilir | Her dokunuş işini yapıp menüyü kapatır, tik seçilende durur | geçti |
| B31 | Menü telefonda, dikey ve yatay tablette açılır | Küçük kalır, düğmenin hemen altında sağa yaslıdır, ekrandan taşmaz | geçti |
| B32 | %200 yazıyla küçük telefonda menünün en altındaki Kutular seçilir | Menü kayar, hiçbir yazı kesilmez | geçti |
| B33 | Menüden Seç, sonra yeniden menüden Klasör ekle denir | Seçim başlar; klasör açık klasörün içine eklenir | geçti |

## Notlar (48)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| N01 | Yapılacaklar listesinde satır yazılıp Enter a basılır, 3 kez | Her yeni satır işaretsiz kutucukla başlar | geçti |
| N02 | Boş yapılacak satırında bir kez daha Enter a basılır | Kutucuk kalkar, düz yazıya geçilir | geçti |
| N03 | Numaralı listenin ortasına satır eklenir, sonra biri silinir | Numaralar 1 den başlayıp atlamadan gider | geçti |
| N04 | Başlığın ortasında Enter a basılır | Yazı ikiye bölünür, hiçbir harf kaybolmaz | geçti |
| N05 | Bir kelime kalın, vurgulu ve renkli yapılıp yazı düz yazıdan maddeye çevrilir | Biçimler kelimenin üstünde kalır | geçti |
| N06 | Yazının tamamı seçilip silinir, geri alınır | Bütün satırlar biçimleriyle döner | geçti |
| N07 | Aç kapa başlığının içine 3 satır yazılıp kapatılır, not paylaşılır | Kapalı olsa da içindekiler yazıda çıkar | geçti |
| N08 | 20 satır 8 sütun tablo doldurulur, ortadaki satır ve sütun silinir | Kalan hücreler yerinde, sıra bozulmaz | geçti |
| N09 | Belge yazısı 300 ayrı yerinden yarım kesilip açılır | Her seferinde açılır, okunan harfler gösterilir | geçti |
| N10 | Kayıttaki belgede tanınmayan bir parça türü bulunur | Not yine açılır, tanınan yazılar durur | geçti |
| N11 | Adı "Fizik: 1/2 \"özet\"?" olan not PDF olarak paylaşılır | Dosya adı telefonun kabul ettiği biçimde olur | geçti |
| N12 | Adı "..gizli" olan not PDF olarak paylaşılır | Dosya adı telefonun kabul ettiği biçimde olur | geçti |
| N13 | Adı "   " olan not PDF olarak paylaşılır | Dosya adı telefonun kabul ettiği biçimde olur | geçti |
| N14 | Adı "😀😀😀😀…" olan not PDF olarak paylaşılır | Dosya adı telefonun kabul ettiği biçimde olur | geçti |
| N15 | Adı "Satır\nsonu\tve sekme" olan not PDF olarak paylaşılır | Dosya adı telefonun kabul ettiği biçimde olur | geçti |
| N16 | 400 satırlık, tablolu, Türkçe harfli not PDF yapılır | PDF oluşur, sayfalara bölünür | geçti |
| NR01 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 1) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR02 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 2) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR03 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 3) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR04 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 4) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR05 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 5) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR06 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 6) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR07 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 7) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR08 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 8) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR09 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 9) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR10 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 10) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR11 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 11) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR12 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 12) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR13 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 13) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR14 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 14) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR15 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 15) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR16 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 16) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR17 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 17) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR18 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 18) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR19 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 19) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR20 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 20) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR21 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 21) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR22 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 22) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR23 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 23) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR24 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 24) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| NR25 | Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, formül, geri al, yinele (dizi 25) | Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır | geçti |
| N17 | Not yazılırken uygulama aniden arka plana atılıp kapatılır | Son yazılan harfler de kayıttadır | geçti |
| N18 | 500 satırlık not açılıp en alta inilir, satır eklenir, kapatılıp açılır | Takılmaz, eklenen satır sonda durur | geçti |
| N19 | Başlığa 300 harf ve satır sonu yapıştırılır | Kaydolur, listede ve yolda taşma olmaz | geçti |
| N20 | Not açıkken başka yerden (Kitaplık) çöpe atılmış gibi silinip dönülür | Yazılanlar kaybolmaz, çöpten geri alınınca durur | geçti |
| N21 | Geri al düğmesine yazılanlar bitene kadar, sonra 10 kez daha basılır | Not boşalır, hata çıkmaz, yinele ile yazı döner | geçti |
| N22 | Yalnız ayraç ya da boş tablo eklenip nottan çıkılır | Not silinmez, listede "Adsız not" olarak durur | geçti |
| N23 | Başlık yazılıp Enter a basılır | İmleç notun içine geçer, başlığa satır eklenmez | geçti |

## Sürüm geçmişi (25)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| S01 | v1.0.0’dan kalma 50 eski hali olan nota güncellemeden sonra bakılır | En yeni 20’si görünür | geçti |
| S02 | 50 eski hali olan notun yazısı güncellemeden sonra değiştirilir | Fazla eskiler silinir, en yeniler ve yazmadan önceki hal durur | geçti |
| S03 | Üç notun 50, 35 ve 5 eski hali varken uygulama açılışta temizlik yapar | 20, 20 ve 5 kalır; hiç açılmayan notlar da yer kaplamaz | geçti |
| S04 | Not 30 kez açılıp değiştirilip kapatılır | En çok 20 hal saklanır, hepsi farklı ve en yeniden eskiye sıralıdır | geçti |
| S05 | On dakika dolmadan üç kez girilip değiştirilip çıkılır | Her çıkıştaki hal ayrı ayrı durur | geçti |
| S06 | On dakikalık kayıt alındıktan hemen sonra bir harf daha yazılıp çıkılır | Kayıttaki hal ile çıkıştaki hal ayrı durur, kaybolan olmaz | geçti |
| S07 | Çıkışta saklanan nota bir saat sonra girilip harf harf yazılır | Yarım yazılar araya girmez, yalnız bir saat önceki hal görünür | geçti |
| S08 | Değişiklik geri alınıp eski haliyle çıkılır, bu beş kez yapılır | Aynı hal üst üste saklanmaz | geçti |
| S09 | Yalnız notun adı değiştirilip çıkılır | Eski adıyla olan hal geçmişte durur, dönünce adı da döner | geçti |
| S10 | Eski hale dönülür, sonra yeni haline, sonra yine eskiye dönülür | Hiçbiri kaybolmaz | geçti |
| S11 | Bir notun geçmişi temizlenir, yanında iki not daha vardır | Not aynen durur, diğerlerinin geçmişine dokunulmaz | geçti |
| S12 | Geçmiş temizlendikten sonra nota yazmaya devam edilir | Geçmiş yeniden birikmeye başlar | geçti |
| S13 | Boş geçmiş temizlenir, olmayan bir eski hal silinir, ona dönülmek istenir | Hata çıkmaz, not değişmez, boşuna yeni kayıt oluşmaz | geçti |
| S14 | Kaydı 1 MB olan not beş kez değiştirilip çıkılır | Bütün halleri eksiksiz geri gelir | geçti |
| S17 | 20 eski hal doluyken listenin en altındaki en eski hale dönülür | Yer açmak için o hal silinmez, not gerçekten ona döner | geçti |
| S15 | Çizim ve resim sayfaları için çıkışta saklama istenir | Geçmiş yalnız notlarda tutulur | geçti |
| S16 | Not kalıcı silinir | Çıkışta saklanan halleri de silinir | geçti |
| S20 | Nota girilip hiç dokunmadan çıkılır, bu üç kez yapılır | Geçmişe hiçbir şey eklenmez | geçti |
| S21 | Nota yazılıp hemen çıkılır, yeniden girilip biraz daha yazılır | İlk çıkıştaki hal geçmişte görünür, dokununca açılır ve ona dönülür | geçti |
| S22 | Yeni not açılıp boş bırakılır, sonra yalnız adı yazılıp çıkılır | Boş not iz bırakmaz; adı olan not durur, geçmişi boş görünür | geçti |
| S23 | Geçmişi temizle denir, önce Vazgeç, sonra Temizle seçilir | Vazgeçince hepsi durur; temizleyince liste boşalır, not aynen kalır | geçti |
| S24 | Bir eski hale basılı tutulur, Sil denir | Yalnız o hal gider, diğerleri ve not durur | geçti |
| S25 | Bir eski hal açıkken geçmiş başka yerden temizlenir, Bu hale dön denir | Not bozulmaz; “artık yok” denip boş listeye dönülür | geçti |
| S26 | Bu hale dön düğmesine iki kez hızla basılır | Bir kez döner, nota gelinir, not açık kalır | geçti |
| S27 | 20 eski hal varken %200 yazıyla küçük telefonda listeye bakılır | Taşma olmaz, en alttaki hale kadar inilir | geçti |

## Çizim (52)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| Ç01 | 120 çizgi çizilip 130 kez geri alınır, 130 kez yinelenir | En çok 100 adım geri gider, yinelenince hepsi döner | geçti |
| Ç02 | Geri alınıp yeni çizgi çizilir, sonra Yinele ye basılır | Eski çizgi dönmez, yeni çizgi durur | geçti |
| Ç03 | Alan silgisiyle uzun çizginin 3 ayrı yeri silinir | 4 parça kalır, geri alınca tek çizgi olur | geçti |
| Ç04 | Silgi sayfanın bir ucundan diğerine çok hızlı geçirilir | Aradaki 40 çizginin hepsi silinir, atlanan olmaz | geçti |
| Ç05 | Seçim kesilir, başka kâğıda yapıştırılır, iki kez geri alınır | Çizgi ilk yerine döner, iki yerde birden durmaz | geçti |
| Ç06 | Seçim kâğıdın çok dışına sürüklenip bırakılır | Çizgi kaybolmaz, geri alınca yerine gelir | geçti |
| Ç07 | Kopyalanan sayfadaki çizgi silinir | Asıl sayfadaki aynı çizgi durur | geçti |
| Ç08 | Seçim varken geri alınır, sonra Sil denir | Seçim bırakılmıştır, yanlış bir şey silinmez | geçti |
| Ç09 | Boş yere kement çizilir, sonra Kopyala ve Yapıştır denir | Hiçbir şey eklenmez, hata çıkmaz | geçti |
| Ç10 | 25 sayfa eklenir, son sayfa en başa taşınır, hepsi tek tek silinir | Sıra doğru kalır, sonunda bir boş sayfa durur | geçti |
| Ç11 | 12 kâğıt deseninin her biri 3 aralık ve bütün renklerle denenir | Hepsi kapanıp açılınca aynı döner | geçti |
| Ç12 | Seçim 0 a yakın küçültülür, sonra 1000 kat büyütülür | Çizgi bozulmaz, kayıttan okunur | geçti |
| Ç13 | 20.000 noktalı tek çizgi çizilir (elini hiç kaldırmadan) | Kaydedilir, okunur, silgi yarım saniyeden kısa sürer | geçti |
| Ç14 | Araç ayarı kaydı bozulur (yazılar yerine saçma değerler) | Araçlar baştaki ayarlarla açılır | geçti |
| Ç15 | Kayıt sırasında bir çizim kâğıdının verisi yarıda kesilmiş bulunur | Diğer kâğıtlar eksiksiz açılır | geçti |
| ÇR01 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 1) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR02 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 2) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR03 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 3) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR04 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 4) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR05 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 5) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR06 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 6) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR07 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 7) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR08 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 8) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR09 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 9) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR10 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 10) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR11 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 11) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR12 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 12) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR13 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 13) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR14 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 14) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR15 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 15) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR16 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 16) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR17 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 17) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR18 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 18) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR19 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 19) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| ÇR20 | Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi 20) | Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; kaydedilip okunan aynıdır | geçti |
| Ç16 | Dolma kalem seçilip çizilir, çizim kapatılıp açılır | Çizgi aynı kalemle, aynı yerde döner | geçti |
| Ç17 | Tükenmez seçilip çizilir, çizim kapatılıp açılır | Çizgi aynı kalemle, aynı yerde döner | geçti |
| Ç18 | Kurşun kalem seçilip çizilir, çizim kapatılıp açılır | Çizgi aynı kalemle, aynı yerde döner | geçti |
| Ç19 | Keçeli seçilip çizilir, çizim kapatılıp açılır | Çizgi aynı kalemle, aynı yerde döner | geçti |
| Ç20 | Fırça seçilip çizilir, çizim kapatılıp açılır | Çizgi aynı kalemle, aynı yerde döner | geçti |
| Ç21 | Uçlu fosforlu seçilip çizilir, çizim kapatılıp açılır | Çizgi aynı kalemle, aynı yerde döner | geçti |
| Ç22 | Yuvarlak fosforlu seçilip çizilir, çizim kapatılıp açılır | Çizgi aynı kalemle, aynı yerde döner | geçti |
| Ç23 | Şekil aracıyla daire çizilir | Sürüklenen alan kadar tek bir şekil oluşur, geri alınca gider | geçti |
| Ç24 | Şekil aracıyla dikdörtgen çizilir | Sürüklenen alan kadar tek bir şekil oluşur, geri alınca gider | geçti |
| Ç25 | Şekil aracıyla üçgen çizilir | Sürüklenen alan kadar tek bir şekil oluşur, geri alınca gider | geçti |
| Ç26 | Şekil aracıyla ok çizilir | Sürüklenen alan kadar tek bir şekil oluşur, geri alınca gider | geçti |
| Ç27 | Şekil aracıyla düz çizgi çizilir | Sürüklenen alan kadar tek bir şekil oluşur, geri alınca gider | geçti |
| Ç28 | Çizerken telefon çalar, uygulama arka plana gider | O ana kadarki çizim kaydolur, dönünce çizmeye devam edilir | geçti |
| Ç29 | 15 çizgi ard arda, hiç beklemeden çizilip hemen geri çıkılır | Hepsi kaydolur | geçti |
| Ç30 | Hep silinip boşaltılan çizimden çıkılır | Boş çizim listede kalmaz, hata çıkmaz | geçti |
| Ç31 | Üç parmakla dokunulur, biri kaldırılır, diğerleri sürüklenir | Çizgi oluşmaz, sayfa kayıp gitmez | geçti |
| Ç32 | Kalemle çizilirken avuç içi ekrana değer ve kalkar | Yalnız kalemin çizgisi kalır, bölünmez | geçti |

## Görev, takvim, hatırlatma (50)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| G01 | 31.12.2026 23:59 iken 1.1.2027 gününün işine bakılır | "Yarın" yazar | geçti |
| G02 | 1.1.2027 00:01 iken 31.12.2026 gününün işine bakılır | "Dün" yazar | geçti |
| G03 | 28.2.2028 12:00 iken 29.2.2028 gününün işine bakılır | "Yarın" yazar | geçti |
| G04 | 28.2.2028 12:00 iken 1.3.2028 gününün işine bakılır | "1 Mart, Çarşamba" yazar | geçti |
| G05 | 28.2.2027 12:00 iken 1.3.2027 gününün işine bakılır | "Yarın" yazar | geçti |
| G06 | 20.12.2026 00:00 iken 15.1.2027 gününün işine bakılır | "15 Ocak, Cuma" yazar | geçti |
| G07 | 20.12.2026 00:00 iken 15.6.2027 gününün işine bakılır | "15 Haziran 2027" yazar | geçti |
| G08 | 29.3.2026 01:00 iken 30.3.2026 gününün işine bakılır | "Yarın" yazar | geçti |
| G09 | 25.10.2026 23:00 iken 25.10.2026 gününün işine bakılır | "Bugün" yazar | geçti |
| G10 | Takvimde 2.2027 açılır | 4 hafta görünür, ilk gün Pazartesidir, ayın son günü içindedir | geçti |
| G11 | Takvimde 2.2028 açılır | 5 hafta görünür, ilk gün Pazartesidir, ayın son günü içindedir | geçti |
| G12 | Takvimde 8.2026 açılır | 6 hafta görünür, ilk gün Pazartesidir, ayın son günü içindedir | geçti |
| G13 | Takvimde 12.2026 açılır | 5 hafta görünür, ilk gün Pazartesidir, ayın son günü içindedir | geçti |
| G14 | Takvimde 1.2027 açılır | 5 hafta görünür, ilk gün Pazartesidir, ayın son günü içindedir | geçti |
| G15 | Takvimde 5.2027 açılır | 6 hafta görünür, ilk gün Pazartesidir, ayın son günü içindedir | geçti |
| G16 | Aynı güne, aynı saate 3 görev konur | Üçü için de ayrı hatırlatma kurulur | geçti |
| G17 | Yarın 00:00 ve 23:59 için görev konur | İkisi de doğru güne, doğru dakikaya kurulur | geçti |
| G18 | Yarınki görevin günü düne alınır | Hatırlatması kalkar, görev gecikmiş olarak durur | geçti |
| G19 | Görev bitirilir, sonra yanlışlıkla bitirildiği için geri açılır | Hatırlatma kalkar, geri açılınca yeniden kurulur | geçti |
| G20 | Saatli görev silinir, Geri al denir | Hatırlatma aynı saate yeniden kurulur | geçti |
| G21 | Saatli görevin saati kaldırılır | Hatırlatma kalkar, görev kalır | geçti |
| G22 | Görevin yalnız adı değiştirilir | Bildirimde yeni ad çıkar, ikinci bildirim oluşmaz | geçti |
| G23 | Uygulama kapatılıp açılır | Kurulu hatırlatmalar iki katına çıkmaz, eksilmez | geçti |
| G24 | Bitmiş 3, bitmemiş 2 görev varken "Bitenleri temizle" denir | Yalnız bitenler gider, bitmiş etkinlik ve diğer işler kalır | geçti |
| G25 | 300 saatli görev varken en yakın 150si bitirilir | Sıradakiler kurulur, telefonda en çok 200 hatırlatma olur | geçti |
| G26 | Çok uzun adlı ve emojili etkinlik konur | Bildirim adı ve saati bozulmadan çıkar | geçti |
| GR01 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 1) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR02 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 2) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR03 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 3) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR04 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 4) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR05 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 5) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR06 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 6) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR07 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 7) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR08 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 8) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR09 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 9) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR10 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 10) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR11 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 11) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR12 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 12) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR13 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 13) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR14 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 14) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| GR15 | Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri aç, sil, geri al (dizi 15) | Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir görev kaybolmaz, dosyadan okunan aynıdır | geçti |
| G27 | Görev adı boş ya da yalnız boşluk bırakılıp Ekle ye basılır | Kaydedilmez, pencere açık kalır | geçti |
| G28 | Görev yazılırken geri tuşuna basılır | Pencere kapanır, yarım görev kaydedilmez | geçti |
| G29 | Ekle düğmesine çok hızlı iki kez basılır | Bir görev eklenir | geçti |
| G30 | 6 renkten her biriyle görev eklenir | Her görev seçilen renkle kaydedilir | geçti |
| G31 | Takvimde 14 ay ileri gidilir, ay adına dokunulur | Yıl doğru yazar, dokununca bu aya ve bugüne döner | geçti |
| G32 | 3 gün önceki bitmemiş görev varken uygulama açılır | Görevlerde kırmızı tarihle en üstte durur, bitirilince Biten e geçer | geçti |
| G33 | Aynı güne 12 iş eklenip Takvimde o güne bakılır | Hepsi listelenir, sonuncusu kaydırınca menünün üstünde görünür | geçti |
| G34 | Yazı boyu %200 iken görev penceresi açılıp 200 harflik ad yazılır | Taşma olmaz, Ekle düğmesine ulaşılır | geçti |
| G35 | Bildirim izni kapalıyken saatli görev eklenip Ayarlar a basılır | Görev kayıtlıdır, telefonun ayarı açılır | geçti |

## Ses, resim, PDF (12)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| M01 | 3 saatlik kayda 400 not ve 200 işaret konur | Hepsi zaman sırasıyla kaydolur ve okunur | geçti |
| M02 | Üç ayrı kayıt yarım kalmışken telefon kapanır, uygulama açılır | Üçü de dinlenir hale gelir, notları yanlarındadır | geçti |
| M03 | Yarım kalan kaydın sayfası çöpteyken uygulama açılır, sayfa geri alınır | Ses sayfada durur, ikinci bir "Kurtarılan kayıt" oluşmaz | geçti |
| M04 | Ses kaydı sürerken not sayfası açılıp yazı yazılır, kayda dönülür | Kayıt hiç durmaz, ikisi de kaydolur | geçti |
| M05 | Kayıt sürerken ikinci bir ses kaydı başlatılmak istenir | İki kayıt birden olmaz, ilk kayıt bozulmaz | geçti |
| M06 | 100 resimlik sayfada resimler karışık taşınır, açıklanır, silinir | Hiçbir resim iki kez görünmez, sıra bozulmaz | geçti |
| M07 | Galeriden 12 resim birden seçilir, geri çıkılıp girilir | Tek sayfa olur, 12si de görünür, dosyaları uygulamanın içine kopyalanır | geçti |
| M08 | Galeri açılır, hiçbir resim seçilmeden geri dönülür | Boş sayfa oluşmaz, hata yazısı çıkmaz | geçti |
| M09 | Galeri izni tamamen kapatılmışken Resim seçilir | Ne yapılacağı söylenir, uygulama donmaz | geçti |
| M10 | 600 sayfalık ders kitabı PDF olarak eklenir | Bir saniyeden kısa sürede açılacak hale gelir, sayfalar tamdır | geçti |
| M11 | Aynı PDF iki kez eklenir, biri kalıcı silinir | Diğeri açılmaya devam eder | geçti |
| M12 | PDF açılıp üstüne çizilir, bütün çizilenler geri alınır | PDF sayfası durur, listeden kaybolmaz | geçti |

## Kilit ve yedek (26)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| L01 | 4 kez yanlış, 1 kez doğru, yine 4 kez yanlış girilir | Doğru girince sayaç sıfırlanır, bekletme olmaz | geçti |
| L02 | 4 yanlıştan sonra uygulama kapatılıp açılır, bir yanlış daha girilir | Kapatıp açmak sayacı sıfırlamaz, 30 saniye bekletir | geçti |
| L03 | Şifre 1234 iken "" denenir | Kabul edilmez | geçti |
| L04 | Şifre 1234 iken "12" denenir | Kabul edilmez | geçti |
| L05 | Şifre 1234 iken "12345" denenir | Kabul edilmez | geçti |
| L06 | Şifre 1234 iken " 1234" denenir | Kabul edilmez | geçti |
| L07 | Şifre 1234 iken "1234 " denenir | Kabul edilmez | geçti |
| LR01 | Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma (dizi 1) | Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, kilit kendiliğinden kalkmaz | geçti |
| LR02 | Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma (dizi 2) | Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, kilit kendiliğinden kalkmaz | geçti |
| LR03 | Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma (dizi 3) | Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, kilit kendiliğinden kalkmaz | geçti |
| LR04 | Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma (dizi 4) | Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, kilit kendiliğinden kalkmaz | geçti |
| LR05 | Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma (dizi 5) | Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, kilit kendiliğinden kalkmaz | geçti |
| LR06 | Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma (dizi 6) | Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, kilit kendiliğinden kalkmaz | geçti |
| LR07 | Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma (dizi 7) | Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, kilit kendiliğinden kalkmaz | geçti |
| LR08 | Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma (dizi 8) | Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, kilit kendiliğinden kalkmaz | geçti |
| LR09 | Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma (dizi 9) | Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, kilit kendiliğinden kalkmaz | geçti |
| LR10 | Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma (dizi 10) | Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, kilit kendiliğinden kalkmaz | geçti |
| L08 | Sabitlenmiş kilitli nota ana sayfadan dokunulur | Yazısı kartta görünmez, önce şifre sorulur | geçti |
| L09 | Başka bir nottaki bağlantıyla kilitli nota gidilir | Bağlantı kilidi aşmaz, şifre sorulur | geçti |
| L10 | Kilitli not silinir, çöp kutusuna bakılır, geri alınır | Çöpte yazısı görünmez, dönünce hâlâ kilitlidir | geçti |
| L11 | Hepsi seçilip silinmek istenir, seçimde bir kilitli not vardır | Şifre sorulur; vazgeçilirse hiçbiri silinmez | geçti |
| Y01 | Not, çizim, görev, çöp, kilitli not ve silinmiş alan içeren yedek boş telefona yüklenir | Kaydın her satırı birebir aynıdır | geçti |
| Y02 | Yedek ard arda iki kez yüklenir, arada yeni not eklenir | İkincisinden sonra yalnız yedektekiler kalır, sayfa çoğalmaz | geçti |
| Y03 | Kilitli notlu yedek, hiç şifresi olmayan telefona yüklenip nota dokunulur | Kapıda kalınmaz: yeni şifre koydurur, sonra not açılır | geçti |
| Y04 | Hatırlatması olan telefona başka görevli yedek yüklenir | Eski görevin bildirimi kalkar, yedektekininki kurulur | geçti |
| Y05 | Yedeğin veri dosyası 20 ayrı yerinden kesik gelir | Ya hata söylenir ve şimdiki notlar durur ya da eksiksiz açılır | geçti |

## Tablet (12)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| T01 | Not yazılırken tablet 10 kez döndürülür, her seferinde bir harf eklenir | Hiçbir harf kaybolmaz, tek not açık kalır | geçti |
| T02 | Çizim yaparken tablet döndürülür, çizmeye devam edilir | Önceki çizgi durur, yeni çizgi doğru yere düşer | geçti |
| T03 | Sayfa açıkken listede bulunduğu klasör silinir | Sayfa kapanır ya da söylenir, silinmiş sayfaya yazılmaz, hata çıkmaz | geçti |
| T04 | Yan yana iki sayfa açıkken ekran telefon genişliğine daraltılır, sonra genişletilir | İki sayfa da açık kalır, yazılanlar durur | geçti |
| T05 | Listeden 4 sayfa art arda, beklemeden dokunulur | Yalnız son dokunulan açık kalır | geçti |
| T06 | Sayfa açıkken çalışma alanı değiştirilir | Yeni alanın listesi gelir, eski alanın sayfasına yazılan kaybolmaz | geçti |
| T07 | 960x600 ekranda (küçük, büyük tablet, katlanan telefon) her sekme gezilir, not ve çizim açılır | Taşma olmaz, + düğmesi ve menü görünür | geçti |
| T08 | 1180x820 ekranda (küçük, büyük tablet, katlanan telefon) her sekme gezilir, not ve çizim açılır | Taşma olmaz, + düğmesi ve menü görünür | geçti |
| T09 | 1366x1024 ekranda (küçük, büyük tablet, katlanan telefon) her sekme gezilir, not ve çizim açılır | Taşma olmaz, + düğmesi ve menü görünür | geçti |
| T10 | 2000x1200 ekranda (küçük, büyük tablet, katlanan telefon) her sekme gezilir, not ve çizim açılır | Taşma olmaz, + düğmesi ve menü görünür | geçti |
| T11 | 673x841 ekranda (küçük, büyük tablet, katlanan telefon) her sekme gezilir, not ve çizim açılır | Taşma olmaz, + düğmesi ve menü görünür | geçti |
| T12 | 884x1104 ekranda (küçük, büyük tablet, katlanan telefon) her sekme gezilir, not ve çizim açılır | Taşma olmaz, + düğmesi ve menü görünür | geçti |

## Ayarlar, büyük yazı, ekran okuyucu (13)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| A01 | Ayar kaydı bütünüyle bozulur: tema "mor", yazı "dev", görünüm "x", süre "sonsuz" | Uygulama baştaki ayarlarla açılır | geçti |
| A02 | Ana sayfadaki bütün bölümler kapatılır | Ana sayfa boş ama çalışır, Özelleştir ile geri açılır | geçti |
| A03 | Otomatik yedek satırının yazısına, sonra düğmesine basılır | İkisi de aynı işi yapar: kapanır, açılır | geçti |
| A04 | Aç kapa düğmesine 9 kez hızlı hızlı basılır | Son hali doğrudur, kayıtla ekran aynıdır | geçti |
| A05 | Ayarların en içine girilip geri tuşuyla tek tek çıkılır | Her basışta bir önceki sayfa gelir, sonunda ana sayfa | geçti |
| A06 | Not açıkken yazı boyutu Büyük, Küçük ve Orta yapılmış olarak girilir | Notun yazısı her birinde farklı boydadır, not değişmez | geçti |
| A07 | Not açıkken tema değişir | Not açık kalır, yazılan kaybolmaz | geçti |
| A08 | Şimdi yedekle ye çift basılır | Uygulama donmaz, sonuç bir kez söylenir | geçti |
| A09 | Telefonun yazı boyu %85, ekranı 411x914 iken dört sekme, + menüsü, Ayarlar ve bir not gezilir | Taşma olmaz, düğmelere basılabilir | geçti |
| A10 | Telefonun yazı boyu %115, ekranı 360x640 iken dört sekme, + menüsü, Ayarlar ve bir not gezilir | Taşma olmaz, düğmelere basılabilir | geçti |
| A11 | Telefonun yazı boyu %150, ekranı 360x740 iken dört sekme, + menüsü, Ayarlar ve bir not gezilir | Taşma olmaz, düğmelere basılabilir | geçti |
| A12 | Telefonun yazı boyu %200, ekranı 411x914 iken dört sekme, + menüsü, Ayarlar ve bir not gezilir | Taşma olmaz, düğmelere basılabilir | geçti |
| A13 | Telefonun yazı boyu %200, ekranı 280x653 iken dört sekme, + menüsü, Ayarlar ve bir not gezilir | Taşma olmaz, düğmelere basılabilir | geçti |

## Aç kapa, bilgi kutusu, tablo, + menüsü (34)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| AK01 | Boş aç kapa listesinin içindeki soluk yazıya dokunulur, yazılır | İçine satır açılır, imleç oraya geçer, soluk yazı kalkar | geçti |
| AK02 | Dolu listenin okuna basılıp kapatılır, not kapatılıp yeniden açılır, ok ile açılır | Kapalıyken içi görünmez, kapalı kalır; açılınca her şey yerindedir | geçti |
| AK03 | Aç kapanın içine üç satır yazılır, sonra boş satırda Enter a basılır | Üç satır içeride kalır, dördüncü dışarı açılır | geçti |
| AK04 | Aç kapanın içine bir aç kapa daha konur, onun içine yazılır | İç içe durur; kaydedilip okununca aynı kalır | geçti |
| AK05 | Kapalı aç kapada arama yapılır, not PDF ve yazı olarak paylaşılır | Kapalı listenin içi de bulunur ve paylaşılan yazıda çıkar | geçti |
| AK06 | Dolu aç kapa düz yazıya, maddeye ve başlığa çevrilir, geri alınır | İçindeki satırlar hiçbir adımda kaybolmaz | geçti |
| BK01 | Bilgi kutusuna iki satır yazılır, sondaki boş satırda Enter a basılır | İki satır da kutuda kalır, imleç kutunun altına iner | geçti |
| BK02 | Kutunun ortasında Enter a basılır, sonra geri alınır | Yazı kutunun içinde bölünür; geri alınca eskisi gelir | geçti |
| BK03 | Boş kutuda Enter a basılır | Kutu düz satıra döner | geçti |
| BK04 | Her renkte bilgi kutusu kaydedilip okunur | Rengi ve yazısı aynı kalır | geçti |
| TB01 | Dolu tablonun ortasına satır ve sütun eklenir | Yazılar yerini korur, yeniler boş gelir | geçti |
| TB02 | İki sütun birden seçilip silinir, sonra geri alınır | Yalnız o ikisi gider; bir basışta hepsi geri gelir | geçti |
| TB03 | Satır ve sütun çoğaltılır | Kopya hemen yanına, yazısı ve rengiyle gelir | geçti |
| TB04 | Dört hücrelik alan seçilip temizlenir | Yazılar gider, hücre renkleri ve diğer hücreler durur | geçti |
| TB05 | Baştan başa renkli sütunun altına satır, yanına sütun eklenir | Yeni sütun o renkte gelir, karışık renkli yerde renksiz gelir | geçti |
| TB06 | Bütün satırlar seçilip silinir | Tablo kalkar, yerine yazılacak boş satır gelir, geri alınabilir | geçti |
| TB07 | Tablo aşağı, yukarı taşınır, çoğaltılır | Sıra doğru değişir, en üstte yukarı, en altta aşağı taşıma yoktur | geçti |
| TB08 | Tabloda imleç dururken üstündeki satır silinir, tablo taşınır | İmleç aynı hücrede kalır | geçti |
| TB09 | Başlık satırı ve sütunu açılıp kapatılır, genişlik değişir, kaydedilir | Seçimler kayıtta durur, hücrelere dokunulmaz | geçti |
| TB10 | v1.0.1 de yapılmış tablo (yeni özellikleri olmayan) açılıp düzenlenir | Yazıları durur, başlıksız görünür, satır eklenir | geçti |
| TB11 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 1) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB12 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 2) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB13 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 3) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB14 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 4) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB15 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 5) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB16 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 6) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB17 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 7) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB18 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 8) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB19 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 9) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB20 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 10) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB21 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 11) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| TB22 | Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, taşı, geri al (dizi 12) | Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk haline döner | geçti |
| AM01 | + menüsündeki 11 temel satırın her birine telefonda sırayla basılır | Her biri kendi parçasını ekler, yazılan durur, klavye geri gelir | geçti |
| AM02 | + menüsündeki 11 temel satırın her birine tablette sırayla basılır | Her biri kendi parçasını ekler, yazılan durur, klavye geri gelir | geçti |

## Not içindeki çizimler ve yeni aç kapa (40)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| NC01 | v1.0.5 ile eklenmiş, boyu yazılmamış çizimli not açılıp kaydedilir | Çizim orta boyda görünür, kayıttaki notun tek harfi değişmez | geçti |
| NC02 | Çizim parçasının alanları bozuktur: boy yerine yazı, sonsuz ya da eksi sayı, açıklama yerine sayı, yandaki çizim yerine yazı | Not açılır, çizim görünür, boy 0,2 ile 1 arasında kalır | geçti |
| NC03 | Yan yana iki çizimden ilki kaldırılır, geri alınır, yinelenir, yine geri alınır | Diğeri kendi boyu ve açıklamasıyla kalır; geri alınca ikisi de aynen döner | geçti |
| NC04 | Yan yana iki çizimden ikincisi kaldırılır, geri alınır, yinelenir, yine geri alınır | Diğeri kendi boyu ve açıklamasıyla kalır; geri alınca ikisi de aynen döner | geçti |
| NC05 | Notta karışık 150 çizim işi: ekle, yanına ekle, boy ve açıklama değiştir, çoğalt, kaldır, geri al, yinele (dizi 1) | Not her adımda kaydedilip aynen açılır, satırda en çok iki çizim olur; hepsi geri alınınca ilk haline döner | geçti |
| NC06 | Notta karışık 150 çizim işi: ekle, yanına ekle, boy ve açıklama değiştir, çoğalt, kaldır, geri al, yinele (dizi 2) | Not her adımda kaydedilip aynen açılır, satırda en çok iki çizim olur; hepsi geri alınınca ilk haline döner | geçti |
| NC07 | Notta karışık 150 çizim işi: ekle, yanına ekle, boy ve açıklama değiştir, çoğalt, kaldır, geri al, yinele (dizi 3) | Not her adımda kaydedilip aynen açılır, satırda en çok iki çizim olur; hepsi geri alınınca ilk haline döner | geçti |
| NC08 | Notta karışık 150 çizim işi: ekle, yanına ekle, boy ve açıklama değiştir, çoğalt, kaldır, geri al, yinele (dizi 4) | Not her adımda kaydedilip aynen açılır, satırda en çok iki çizim olur; hepsi geri alınınca ilk haline döner | geçti |
| NC09 | Notta karışık 150 çizim işi: ekle, yanına ekle, boy ve açıklama değiştir, çoğalt, kaldır, geri al, yinele (dizi 5) | Not her adımda kaydedilip aynen açılır, satırda en çok iki çizim olur; hepsi geri alınınca ilk haline döner | geçti |
| NC10 | Notta karışık 150 çizim işi: ekle, yanına ekle, boy ve açıklama değiştir, çoğalt, kaldır, geri al, yinele (dizi 6) | Not her adımda kaydedilip aynen açılır, satırda en çok iki çizim olur; hepsi geri alınınca ilk haline döner | geçti |
| NC11 | Açıklamadaki bir kelime aranır, not yazı olarak paylaşılır | Not bulunur; yan yana iki çizim iki satır olarak yazılır | geçti |
| NC12 | Yan yana çizimi olan not kopyalanır, kopyadaki ikinci çizim değişir; sonra çizimin kendisi çoğaltılıp değiştirilir | Her kopyanın çizgileri ayrıdır, özgün çizimler hiç değişmez | geçti |
| NC13 | Notta yan yana duran çizimler bir aydır değişmemiştir; günlük temizlik çalışır, sonra ikincisi nottan kaldırılıp temizlik yine çalışır | Nottayken ikisi de durur; kaldırılan yalnız geçmişte de kalmayınca silinir | geçti |
| NC14 | Tek, yan yana, çok kâğıtlı, çok uzun, çok yassı ve kaydı kaybolmuş çizimler olan not PDF yapılır, A4, mektup ve küçük kâğıda basılır | PDF hep oluşur; bütün kâğıtlar içindedir, sığmayan küçülür | geçti |
| NC15 | Aç kapanın içine yeni çizim eklenir ama hiçbir şey çizilmeden dönülür | Boş çizim aç kapanın içinden de kalkar, diğerleri durur | geçti |
| NC16 | Alt yarısı boş bir çizim notta görünür; menüden Küçük, Tam, Orta seçilir | Kâğıdın tamamı görünür (en ile boy A4 oranında); eni yazının yüzde 45, 100 ve 70’i olur, seçim kaydedilir | geçti |
| NC17 | Üç kâğıtlı çizim notta yana kaydırılır, not aşağı yukarı kaydırılır, kutuya dokunulur | Yana kaydırınca kâğıt değişir, not kaymaz; dikey kaydırınca not kayar. Kutu ekrandan çıkıp dönünce aynı kâğıtta kalır, dokununca tam ekran açılır | geçti |
| NC18 | Yanına çizim ekle’ye basılır, hiçbir şey çizilmeden dönülür; sonra yeniden basılıp çizilir | Boş kalan yanına konmaz; çizilince ikisi eşit enle yan yana durur | geçti |
| NC19 | Yan yana duran çizimlerden sağdakine basılı tutulup kaldırılır | Menüde Boyut ve Yanına ekle yoktur; soldaki kendi boyuna döner, Geri al ikisini de getirir | geçti |
| NC20 | Sağdaki çizime açıklama yazılır, açıklamaya dokunulup değiştirilir, sonra bütünüyle silinir | Açıklama kutunun altında ortada görünür; boşken yer kaplamaz | geçti |
| NC21 | Açıklamalı çizim çoğaltılır, kopyaya çizilir | Kopya hemen altına, aynı boy ve açıklamayla gelir; özgün değişmez | geçti |
| NC22 | Çizimin ikinci kâğıdına kaydırılıp Resim olarak paylaş’a basılır | Paylaşılan resim ikinci kâğıttır, adı açıklamadan gelir | geçti |
| NC23 | Kaydı kaybolmuş, içi silinmiş ve sonunda boş kâğıt kalan çizimler olan not açılır | Kayıp olan “Boş çizim” der; içi silinen boş kâğıdıyla durur; sondaki boş kâğıt sayılmaz | geçti |
| NC24 | İlk kâğıdı boş bırakılmış, 40 kâğıtlı çizim notta görünür, ekran okuyucuyla kâğıt değiştirilir | Dolu olan ilk kâğıt gelir, noktalar taşmaz; okuyucu kaçıncı kâğıtta olduğunu söyler | geçti |
| NC25 | Çizime tam ekranda yeni kâğıtlar eklenip nota dönülür, sonra kâğıtlar silinir | Noktalar hemen yenilenir; olmayan kâğıtta kalınmaz | geçti |
| NC26 | Yan yana çizimi olan notun eski haline sürüm geçmişinden bakılır | İkisi de görünür ama açılmaz, menüsü çıkmaz | geçti |
| NC27 | İçinde 40 çizim olan not baştan sona hızlı kaydırılır | Hata çıkmaz, geri dönünce ilk çizim aynı yerdedir (not zıplamaz) | geçti |
| NC32 | Telefonda yer kalmamışken çizim çoğaltılmak istenir, yer açılınca yeniden denenir | “Kaydedilemedi” denir, notta ve kayıtta yarım kopya kalmaz; yer açılınca çoğalır | geçti |
| NC28 | العربية dilinde 390 birimlik ekranda yan yana iki çizim ve menü açılır | Yazı yönüne göre sıralanır, taşma olmaz, menü o dildedir | geçti |
| NC29 | اردو dilinde 800 birimlik ekranda yan yana iki çizim ve menü açılır | Yazı yönüne göre sıralanır, taşma olmaz, menü o dildedir | geçti |
| NC30 | Deutsch dilinde 1280 birimlik ekranda yan yana iki çizim ve menü açılır | Yazı yönüne göre sıralanır, taşma olmaz, menü o dildedir | geçti |
| NC31 | Menü açıkken çizim başka yerden silinir, sonra menüden boy ve açıklama seçilir | Hata çıkmaz, başka bir parça değişmez | geçti |
| YA01 | + menüsünden aç kapa eklenir; altında satırları olan bir maddeden ve zaten açık duran bir aç kapadan yapılır | Yenisi kapalı gelir; altı dolu olan açık kalır, var olan değişmez | geçti |
| YA02 | Kapalı ve içi dolu listenin başlığında Enter’a sonda, ortada ve en başta basılır | Sonda boş, ortada kalan yazıyla yeni kapalı liste altına gelir; başta boş liste üstüne gelir, başlık içindekilerden ayrılmaz | geçti |
| YA03 | Kapalı, içi dolu listenin altındaki satırın başında silme tuşuna basılır (yazılı, boş, altında satırları olan; iç içe iki kapalı liste) | Yazı gizli satıra değil görünen başlığa eklenir, imleç görünür yerde kalır, içindekiler değişmez | geçti |
| YA04 | Silme tuşuna açık listenin, tablonun, çizimin altında; satırın ortasında; listenin içinde ve madde satırında basılır | Bunlarda silme eskisi gibi çalışır | geçti |
| YA05 | İçine dokunulup hiçbir şey yazılmamış liste ile yazı, resim ya da alt liste olanlar yan yana | Yalnız boş satır varsa ok gri kalır, bir şey varsa beyazdır | geçti |
| YA06 | Notta + menüsünden aç kapa eklenir, ad yazılır, Enter’a iki kez basılır, oka dokunulup içine yazılır, yazı silinir | Kapalı ve gri “Aç kapa” ile gelir; Enter altına yenisini açar, boşken düz satıra döner; ok aşağı döner, yazınca beyazlaşır, silinince yine grileşir | geçti |
| YA07 | Kapalı ve dolu listenin altındaki satırın başında bağlı klavyenin silme tuşuna basılır | Satır başlığa eklenir, gizli satır değişmez | geçti |
| YA08 | Kapalı ve dolu listenin altındaki satırın başında ekran klavyesinin silme tuşuna basılır | Satır başlığa eklenir, gizli satır değişmez | geçti |

## Çizim araçları (14)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| AR01 | Kaligrafi kalemiyle yatay ve dikey çizgi çizilir | Ucu eğik kalem gibi: iki yönde kalınlık farklıdır, çizgi kopmaz | geçti |
| AR02 | Kaligrafi çizgisi bütün hat türleriyle kaydedilip okunur | Aynı kalem, aynı hat, aynı yer döner | geçti |
| AR03 | Kurşun kalemin koyuluğu %30 yapılır, çizilir, sonra tükenmeze dönülür | Kurşun kalem açık renk yazar, tükenmez tam koyu kalır | geçti |
| AR04 | v1.0.1 de kaydedilmiş kalem ayarıyla (koyuluğu olmayan) açılır | Kalem aynı kalır; koyuluk ilk haline gelir, 100 e takılmaz | geçti |
| AR05 | Altı ayrı renkle çizilir, çizim kapatılıp başka çizim açılır | Son renkler ilk sayfada en yeniden eskiye durur, en çok yedi tanedir | geçti |
| AR06 | Kalem kutusunda renkler yana kaydırılır, son sayfadan renk seçilir, çizilir | Çizgi seçilen renkte olur; renk "son kullanılanlar" sayfasına geçer | geçti |
| AR07 | Damlalıkla kâğıttaki mavi çizginin üstüne basılıp parmak kaldırılır | Kalemin rengi o mavi olur, kâğıda çizgi eklenmez | geçti |
| AR08 | Damlalıkla uygulamanın kendi rengi alınır (her kâğıt renginde) | Sıradan bir renk değil, o mürekkep seçilir; kâğıt rengi değişince okunur kalır | geçti |
| AR09 | Metne uyan fosforlu, üç satırlık yazı kutusunun ikinci satırından geçer | Boyu tam o satırın boyu olur; kutunun dışında boyu değişmez | geçti |
| AR10 | Metne uyan fosforlu PDF sayfasında satırın üstüne, satır arasına ve resmin üstüne konur | Satırın boyunu bulur; boş yerde ve resimde bulmaz, normal kalır | geçti |
| AR11 | Araç şeridi düzenlenir: lazer ve cetvel gizlenir, uygulama kapanıp açılır | Gizlenenler şeritte yoktur, kalem gizlenemez, seçim kalır | geçti |
| AR12 | Şerit sırası karışık, eksik, tekrarlı ve bilinmeyen adlarla okunur | Her araç bir kez çıkar, bilinmeyen atlanır, eksik kendi yerine girer | geçti |
| AR13 | Şerit düzenleme penceresinde silgi en üste sürüklenir, lazer kapatılır | Şerit hemen o sıraya geçer, lazer kalkar | geçti |
| AR14 | Her kalem, her hat ve her renkle dolu bir sayfa resme çevrilir | Çizim boş çıkmaz, hiçbiri hata vermez | geçti |

## Altı kalemin kendi izi (20)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| KL01 | Dolma kalemle parmakla aşağı ve yukarı çizilir | Aşağı inen çizgi kalın, yukarı çıkan ince; uçları incelir, rengi hep koyu | geçti |
| KL02 | Fırçayla yavaş başlanıp hızla çekilir | Baş sivri ve koyudur; hızlandıkça çizgi incelir ve rengi solar | geçti |
| KL03 | Tükenmezle yavaş, hızlı, aşağı, yukarı çizilir | Çizgi hep aynı kalınlıkta ve aynı koyulukta kalır | geçti |
| KL04 | İki keçeli çizgi kesiştirilir; biri çok yavaş, biri hızlı çizilir | Kesişen yer koyulaşır, tek geçiş biraz saydamdır; yavaş çizgi daha dolgun | geçti |
| KL05 | Kurşun kalemle çizilir, sonra ekran kalemiyle bastırarak çizilir | Çizgi pütürlüdür, düz boya değildir; bastırınca koyulaşır, pek kalınlaşmaz | geçti |
| KL06 | Kurşunla aynı yer bir ileri bir geri taranır | Üst üste geçilen yer koyulaşır | geçti |
| KL07 | Ekran kalemi yazarken eğilir (45°), sonra gölge yapmak için yatırılır (75°) | Yazarken bir şey değişmez; yatınca kurşun genişler ve açılır | geçti |
| KL08 | Yeni kalemlerle çizilen kaydedilip okunur; v1.0.4 ten kalan çizgi de okunur | Yenisi kendi iziyle, eskisi çizildiği günkü gibi görünür | geçti |
| KL09 | Fırça çizgisinin ortası silinir, kalan parça döndürülüp büyütülür | İki parça kalır, kesilen uç sivrilmez, kalem kendi izini korur | geçti |
| KL10 | Her kalemle nokta, virgül ve çok kısa çizgi konur | Hiçbiri kaybolmaz: "i"nin noktası ve "ç"nin çengeli görünür | geçti |
| KL11 | "Çizgileri düzleştir" açıkken fırça ve dolma kalemle çizilir | Çizgi dümdüz olur ama incelip kalınlaşması kaybolmaz | geçti |
| KL12 | 3000 rastgele çizgi: her kalem, her hat, hızlı, yavaş, üst üste, geri dönen | Hepsi çizilir; hiçbiri sınırından taşmaz, boş ya da bozuk çıkmaz | geçti |
| KL13 | Kurşunla çizilmiş koyu kâğıt beyaza çevrilir, küçük resmi ve PDF resmi alınır | Doku her renkte ve her boyda çıkar, çizgi kâğıtta görünür kalır | geçti |
| KL14 | Kâğıt dokusu hazır değilken kurşun çizgisi boyanır | Çizgi yine görünür, düz renkle; doku gelince kendiliğinden yenilenir | geçti |
| KL15 | Tek kaldırışta çok uzun yazılır (6000 nokta) | Kalemin ucu parmağın gerisinde kalmaz: iz bir karede hazırlanır | geçti |
| KL16 | Altı kalem sırayla seçilir, her biriyle parmakla çizilir, çizim kapanıp açılır | Her çizgi kendi kaleminin iziyle durur; kapanıp açılınca aynısı görünür | geçti |
| KL17 | Dolma kalemle parmakla aşağı, sonra yukarı çizilir | İnen çizgi çıkandan belirgin kalın olur | geçti |
| KL18 | Ekran kalemiyle fırça: hafif değilir, bastırılır, kaldırılır | Kalınlık gerçek basınçtan gelir; uçlara ayrıca dokunulmaz | geçti |
| KL19 | Kurşun ekran kalemiyle yatık değdirilip çizilir, sonra dik tutulur | Yatık çizgi geniş ve açık; dik çizgi panelde seçilen kalınlıkta | geçti |
| KL20 | Fırçayla çizilir, geri alınır, yinelenir, rengi "Stili değiştir" ile değişir | Çizgi aynı izle geri gelir, yalnız rengi ve kalınlığı değişir | geçti |

## Seçimsiz açılış, Gezinme ve yeni çizim şeridi (19)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| GZ01 | Üstünde çizgi olan çizim açılır ve parmakla kaydırılır | Hiçbir araç seçili değildir; sayfa kayar, çizgi çıkmaz | geçti |
| GZ02 | Hiç çizilmemiş çizim açılır | Kalem elde gelir, parmak hemen çizer | geçti |
| GZ03 | Seçimsiz açılan çizimde Kalem düğmesine dokunulur | Yalnız o yanar, kutusu açılmaz; ikinci dokunuşta kutusu açılır | geçti |
| GZ04 | Seçimsiz açılan çizimde Fosforlu düğmesine dokunulur | Yalnız o yanar, kutusu açılmaz; ikinci dokunuşta kutusu açılır | geçti |
| GZ05 | Seçimsiz açılan çizimde Silgi düğmesine dokunulur | Yalnız o yanar, kutusu açılmaz; ikinci dokunuşta kutusu açılır | geçti |
| GZ06 | Kalemle çizilir, Gezinme açılır; parmak ve ekran kalemi sürüklenir | Hiçbiri çizmez, ikisi de sayfayı kaydırır; düğme yanar, durum yazar | geçti |
| GZ07 | Gezinme açıkken iki parmakla büyütülür, sonra Kalem seçilir | Sayfa büyür; Kalem seçilince Gezinme söner ve parmak çizer | geçti |
| GZ08 | Gezinme bir daha dokunularak kapatılır | Hiçbir araç seçili kalmaz; parmak kaydırır, ekran kalemi yine yazar | geçti |
| GZ09 | En son Silgi kullanılıp çıkılmış; çizim açılır, ekran kalemi değer | Silgi seçili görünmediği için silmez: kalem yazar | geçti |
| GZ10 | Gezinme açıkken sayfa kilitlenir, çizilir, kilit açılır | Kilit Gezinme’yi kapatır, sabit sayfaya çizilir; açılınca seçimsiz kalınır | geçti |
| GZ11 | Kilitli sayfada Gezinme’ye dokunulur | Kilit kalkar, sayfa kayar, hiçbir şey çizilmez | geçti |
| GZ12 | Kalem seçiliyken kilitlenip açılır | Kalem elde kalır, parmak çizmeyi sürdürür | geçti |
| GZ13 | Bir şey seçiliyken Gezinme açılır, sonra "Geri al" denir | Seçim bırakılır; geri al çalışır ve Gezinme açık kalır | geçti |
| GZ14 | Gezinme açık bırakılıp çıkılır, çizim yeniden açılır | Yine seçimsiz açılır, son çizgi yerindedir | geçti |
| GZ15 | Şerit baştan sona kaydırılır | Sıra: Ekle, Gezinme, araçlar, en sonda düzenleme; ilk açılışta Gezinme ve Kalem görünür | geçti |
| GZ16 | Koyu temada beyaz kâğıda, açık temada koyu kâğıda çizilir; siyah beyaz mürekkep seçilir | Simgenin altındaki renk çizgisi şeridin renginden hep ayırt edilir | geçti |
| GZ17 | Çizim yatay tablet ekranında açılır, araçların kutusu açılır | Bütün araçlar kaydırmadan görünür; kutu düğmesinin yanında açılır | geçti |
| GZ18 | Çizim dikey tablet ekranında açılır, araçların kutusu açılır | Bütün araçlar kaydırmadan görünür; kutu düğmesinin yanında açılır | geçti |
| GZ19 | Kalem ayarı yazılmış eski sürümden gelinir, şeritte bazı araçlar gizlidir | Gizli araçlar gizli kalır, Gezinme hep görünür | geçti |

## PDF okuma hali, akıcı kaydırma, sayfa tutamağı ve sayfa kilidi (62)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| OK01 | telefon: 1 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK02 | telefon: 2 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK03 | telefon: 40 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK04 | telefon: 300 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK05 | telefon: 300 sayfalık PDF’in numaralı tutamağı en alta çekilir | Son sayfaya kadar gidilir, numara 300 olur; geri çekince başa dönülür | geçti |
| OK06 | telefon: sayfa kilitlenir; bir parmakla, sonra iki parmakla sürüklenir | Bir parmak çizer; sayfa ne kayar ne büyür, tutamak görünmez | geçti |
| OK07 | telefon: 1 parmakla hızla itilip bırakılır | Sayfa bırakıldıktan sonra da akar, yavaşlayıp durur | geçti |
| OK08 | telefon: 2 parmakla hızla itilip bırakılır | Sayfa bırakıldıktan sonra da akar, yavaşlayıp durur | geçti |
| OK09 | dar katlanan telefon: 1 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK10 | dar katlanan telefon: 2 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK11 | dar katlanan telefon: 40 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK12 | dar katlanan telefon: 300 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK13 | dar katlanan telefon: 300 sayfalık PDF’in numaralı tutamağı en alta çekilir | Son sayfaya kadar gidilir, numara 300 olur; geri çekince başa dönülür | geçti |
| OK14 | dar katlanan telefon: sayfa kilitlenir; bir parmakla, sonra iki parmakla sürüklenir | Bir parmak çizer; sayfa ne kayar ne büyür, tutamak görünmez | geçti |
| OK15 | dar katlanan telefon: 1 parmakla hızla itilip bırakılır | Sayfa bırakıldıktan sonra da akar, yavaşlayıp durur | geçti |
| OK16 | dar katlanan telefon: 2 parmakla hızla itilip bırakılır | Sayfa bırakıldıktan sonra da akar, yavaşlayıp durur | geçti |
| OK17 | dikey tablet: 1 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK18 | dikey tablet: 2 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK19 | dikey tablet: 40 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK20 | dikey tablet: 300 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK21 | dikey tablet: 300 sayfalık PDF’in numaralı tutamağı en alta çekilir | Son sayfaya kadar gidilir, numara 300 olur; geri çekince başa dönülür | geçti |
| OK22 | dikey tablet: sayfa kilitlenir; bir parmakla, sonra iki parmakla sürüklenir | Bir parmak çizer; sayfa ne kayar ne büyür, tutamak görünmez | geçti |
| OK23 | dikey tablet: 1 parmakla hızla itilip bırakılır | Sayfa bırakıldıktan sonra da akar, yavaşlayıp durur | geçti |
| OK24 | dikey tablet: 2 parmakla hızla itilip bırakılır | Sayfa bırakıldıktan sonra da akar, yavaşlayıp durur | geçti |
| OK25 | yatay tablet: 1 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK26 | yatay tablet: 2 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK27 | yatay tablet: 40 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK28 | yatay tablet: 300 sayfalık PDF açılır, parmakla kaydırılır | Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir | geçti |
| OK29 | yatay tablet: 300 sayfalık PDF’in numaralı tutamağı en alta çekilir | Son sayfaya kadar gidilir, numara 300 olur; geri çekince başa dönülür | geçti |
| OK30 | yatay tablet: sayfa kilitlenir; bir parmakla, sonra iki parmakla sürüklenir | Bir parmak çizer; sayfa ne kayar ne büyür, tutamak görünmez | geçti |
| OK31 | yatay tablet: 1 parmakla hızla itilip bırakılır | Sayfa bırakıldıktan sonra da akar, yavaşlayıp durur | geçti |
| OK32 | yatay tablet: 2 parmakla hızla itilip bırakılır | Sayfa bırakıldıktan sonra da akar, yavaşlayıp durur | geçti |
| OK33 | Yalnızca bir sayfası olan PDF kaydırılır | Sayfa numaralı tutamak hiç çıkmaz | geçti |
| OK34 | Okuma halinde ekran kalemiyle çizilir, ardından parmakla kaydırılır | Kalem hemen çizer, parmak yine kaydırır | geçti |
| OK35 | PDF’te Kalem seçilir, çizilir; Gezinme düğmesine dokunulur, kaydırılır | Açılınca hiçbir şey seçili değildir; araçla çizer, Gezinme ile yine kaydırır | geçti |
| OK36 | PDF’te Fosforlu seçilir, çizilir; Gezinme düğmesine dokunulur, kaydırılır | Açılınca hiçbir şey seçili değildir; araçla çizer, Gezinme ile yine kaydırır | geçti |
| OK37 | PDF’te kaleme iki kez, ayar kutusu açıkken bir daha dokunulur | İlk dokunuş kalemi verir, ikincisi ayarlarını açar, üçüncüsü kapatır; kalem elde kalır | geçti |
| OK38 | Sayfa kilitliyken Gezinme düğmesine dokunulur | Kilit açılır, parmak yeniden kaydırır | geçti |
| OK39 | PDF okunurken menüden "Parmakla çiz" kapatılıp yeniden açılır | Kapalıyken okuma sürer; açılınca parmak çizer | geçti |
| OK40 | Koyu temada beyaz sayfalı PDF açılır, sonra koyu kâğıtlı çizim açılır | Şeritteki kalem ve seçilen renkler kâğıda göredir: beyaz kâğıtta siyah, koyu kâğıtta beyaz | geçti |
| OK41 | Okuma halinde "Geri al" ile son çizgi alınır | Çizgi gider, okuma hali bozulmaz | geçti |
| OK42 | Tutamağa dokunulmadan 2 saniye beklenir, sonra yerine dokunulur | Tutamak gizlenir ve altındaki kâğıda dokunmaya engel olmaz | geçti |
| OK43 | Tutamak basılı tutulup 5 saniye kıpırdatılmaz | Bırakılana kadar gizlenmez; bırakınca bir süre sonra gider | geçti |
| OK44 | Sayfa akarken parmakla dokunulur | Akış o anda durur | geçti |
| OK45 | Sayfa akarken kilit düğmesine basılır | Akış durur, sayfa olduğu yerde kalır | geçti |
| OK46 | Yavaşça kaydırılıp durulur, sonra bırakılır | Sayfa bırakıldığı yerde kalır, kendiliğinden kaymaz | geçti |
| OK47 | İki parmak açılarak büyütülür ve bırakılır | Sayfa büyür, bırakınca kaçmaz | geçti |
| OK48 | Üç kat büyütülüp kilitlenir, parmakla çizilir, kilit açılır | Büyüklük ve yer hiç değişmez, çizgi parmağın altındadır | geçti |
| OK49 | Kilitliyken kalemle yazılır, avuç ekrana değer | Kalemin çizgisi kalır; avuç çizmez, sayfa oynamaz | geçti |
| OK50 | Kilitliyken parmakla çizerken ikinci parmak da değer | Süren çizgi bozulmaz, sayfa oynamaz | geçti |
| OK51 | "Parmakla çiz" kapatılır, sayfa kilitlenir | Parmak ne çizer ne kaydırır, kalem çizer | geçti |
| OK52 | Kilitliyken sayfadan çıkılır, PDF yeniden açılır | Kilitsiz ve okuma halinde açılır; çizilenler durur | geçti |
| OK53 | v1.0.3’te kilitli bırakılmış PDF bu sürümde açılır | Kilitsiz ve okuma halinde açılır; çizgileri durur, kaydırılır, çizilir | geçti |
| OK54 | Kilitliyken telefon yan çevrilir, geri çevrilir | Aynı sayfa önde kalır, kilit açılmaz, çizilebilir | geçti |
| OK55 | Okurken telefon yan çevrilir | Okunan yer kaybolmaz, tutamak ekranda kalır | geçti |
| OK56 | 300. sayfaya çizilir, çıkılır, yeniden açılır | Çizgi yine 300. sayfadadır | geçti |
| OK57 | 1200 sayfalık PDF, en büyük yazı boyuyla hızla sona çekilir | Dört haneli numara tutamağa sığar, taşma olmaz | geçti |
| OK58 | Arapça arayüzde PDF kaydırılır | Tutamak yine sağda, kitabın kenarındadır; sürüklenebilir | geçti |
| OK59 | Boş çizim sayfası açılır ve parmakla çizilir | Çizimlerde okuma hali yoktur, parmak hemen çizer | geçti |
| OK60 | Çizimde sayfa kilitlenir, en alta bakılır, kilit açılır | Kilitliyken "Sayfa ekle" görünmez; açılınca kalem elde kalır | geçti |
| OK61 | Kilitliyken silgi seçilir ve çizginin üstünden geçilir | Çizgi silinir, sayfa yerinde kalır | geçti |
| OK62 | Yatay sayfalı ve çok küçük sayfalı PDF’ler açılıp kaydırılır | İkisi de sığar, hata olmaz | geçti |

## Silme onayı ve başlık (31)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| SO01 | Listede bir not seçilip Sil e basılır; önce Vazgeç, sonra geri tuşu, sonra Sil denir | Türü ve adıyla sorar; vazgeçince sayfa ve seçim durur, Sil deyince çöpe gider ve geri alınır | geçti |
| SO02 | Listede bir çizim seçilip Sil e basılır; önce Vazgeç, sonra geri tuşu, sonra Sil denir | Türü ve adıyla sorar; vazgeçince sayfa ve seçim durur, Sil deyince çöpe gider ve geri alınır | geçti |
| SO03 | Listede bir pdf seçilip Sil e basılır; önce Vazgeç, sonra geri tuşu, sonra Sil denir | Türü ve adıyla sorar; vazgeçince sayfa ve seçim durur, Sil deyince çöpe gider ve geri alınır | geçti |
| SO04 | Listede bir resim seçilip Sil e basılır; önce Vazgeç, sonra geri tuşu, sonra Sil denir | Türü ve adıyla sorar; vazgeçince sayfa ve seçim durur, Sil deyince çöpe gider ve geri alınır | geçti |
| SO05 | Listede bir ses seçilip Sil e basılır; önce Vazgeç, sonra geri tuşu, sonra Sil denir | Türü ve adıyla sorar; vazgeçince sayfa ve seçim durur, Sil deyince çöpe gider ve geri alınır | geçti |
| SO06 | İçinde alt klasörüyle 3 sayfa olan klasör silinmek istenir, sonra boş klasör | Kaç sayfanın birlikte gideceği yazar; boş klasörde sayı yazmaz | geçti |
| SO07 | Bir klasör, iki sayfa birlikte seçilip silinir | Öğe sayısı ve içindekilerle toplam sayfa doğru yazar; hepsi gider, Geri al hepsini getirir | geçti |
| SO08 | Adı çok uzun ve emojili bir not silinmek istenir (dar ekran, büyük yazı) | Ad kısalır, düğmeler görünür kalır, taşma olmaz | geçti |
| SO09 | Görev açılıp Sil e basılır, vazgeçilir, sonra silinir | Çöpe gitmediği açıkça yazar; vazgeçince durur, silince Geri al getirir | geçti |
| SO10 | Etkinlik açılıp Sil e basılır, vazgeçilir, sonra silinir | Çöpe gitmediği açıkça yazar; vazgeçince durur, silince Geri al getirir | geçti |
| SO11 | Açık notun menüsünden Sil e basılır, vazgeçilir, yazmaya devam edilir, sonra silinir | Vazgeçince not açık kalır, yazılan kaybolmaz; silince not kapanır | geçti |
| SO12 | Sil düğmesine art arda dört kez çok hızlı basılır | Soru bir kez açılır, bir öğe silinir | geçti |
| SA01 | Ana sayfa (koyu tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA02 | Kitaplık (koyu tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA03 | Görevler (koyu tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA04 | Ayarlar (koyu tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA05 | Dil (koyu tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA06 | Hakkında (koyu tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA07 | Lisanslar (koyu tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA08 | Resim sayfası (koyu tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA09 | Ses sayfası (koyu tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA10 | Ana sayfa (acik tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA11 | Kitaplık (acik tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA12 | Görevler (acik tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA13 | Ayarlar (acik tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA14 | Dil (acik tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA15 | Hakkında (acik tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA16 | Lisanslar (acik tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA17 | Resim sayfası (acik tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SA18 | Ses sayfası (acik tema) açılıp yavaş yavaş aşağı kaydırılır | Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez | geçti |
| SO13 | Silme sorusu 16 dilin hepsinde açılır (dar ekran, büyük yazı) | Soru, açıklama ve iki düğme sığar | geçti |

## Buzlu cam (8)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| BC1 | koyu temada + menüsü açılır, "Nereye" penceresine geçilir, kapatılır | İlk kareden son kareye kadar cam hep buzludur | geçti |
| BC2 | koyu temada sol üst menü açılır, kapatılır; klasöre uzun basılıp seçim açılır, silme sorusu gelir, vazgeçilir | Her karede cam buzludur | geçti |
| BC3 | koyu temada çizimde kalem kutusu, ekleme kutusu, kâğıt ve üç nokta menüsü açılıp kapatılır | Her karede cam buzludur | geçti |
| BC7 | acik temada + menüsü açılır, "Nereye" penceresine geçilir, kapatılır | İlk kareden son kareye kadar cam hep buzludur | geçti |
| BC8 | acik temada sol üst menü açılır, kapatılır; klasöre uzun basılıp seçim açılır, silme sorusu gelir, vazgeçilir | Her karede cam buzludur | geçti |
| BC9 | acik temada çizimde kalem kutusu, ekleme kutusu, kâğıt ve üç nokta menüsü açılıp kapatılır | Her karede cam buzludur | geçti |
| BC4 | koyu temada keskin çizgili bir sayfanın üstünde menü, alt pencere ve yan menü açılıp kapatılır; her karenin resmine bakılır | Menü göründüğü sürece arkasındaki çizgiler hep bulanıktır | geçti |
| BC10 | acik temada keskin çizgili bir sayfanın üstünde menü, alt pencere ve yan menü açılıp kapatılır; her karenin resmine bakılır | Menü göründüğü sürece arkasındaki çizgiler hep bulanıktır | geçti |

## Diller (39)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| DL01 | English dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL02 | Español dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL03 | Português (Brasil) dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL04 | Deutsch dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL05 | Français dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL06 | Italiano dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL07 | Bahasa Indonesia dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL08 | Bahasa Melayu dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL09 | Tiếng Việt dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL10 | Polski dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL11 | Nederlands dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL12 | Română dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL13 | Čeština dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL14 | Svenska dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL15 | Magyar dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL16 | Русский dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL17 | 中文（简体） dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL18 | 日本語 dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL19 | 한국어 dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL20 | हिन्दी dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL21 | العربية dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL22 | বাংলা dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL23 | اردو dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL24 | ไทย dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL25 | Filipino dilindeki bütün yazılar İngilizcesiyle karşılaştırılır | Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul biçimleri dilin kuralına uyar | geçti |
| DL26 | Uygulama, dili bizde olan ve olmayan telefonlarda ilk kez açılır (Almanca, Brezilya Portekizcesi, Japonca, Arapça, Yunanca, Kürtçe) | Dili olan kendi dilinde, olmayan İngilizce açılır | geçti |
| DL27 | Telefonun dili İspanyolcayken uygulama kurulup açılır | Bütün ana ekran ve hazır çalışma alanının adı İspanyolcadır; ayara dokunulmamıştır | geçti |
| DL28 | Ayarlar’dan Dil açılır, Almanca seçilir, sonra uygulama kapanıp açılır, telefonun dili Fransızca yapılır | Ekran yerinde Almanca olur; elle seçilen dil sonra da Almanca kalır | geçti |
| DL29 | Dil ayarı "Telefonun dili" iken uygulama açık dururken telefonun dili İtalyancaya çevrilir | Açık ekran kapanmadan İtalyancaya döner | geçti |
| DL30 | Bir not yazılırken dil değişir, yazmaya devam edilir | Yazılan durur, imleç yerinde kalır, ipuçları yeni dildedir | geçti |
| DL31 | Uygulama Almanca telefonda kurulur, hazır çalışma alanının adı değiştirilir, sonra dil Fransızca yapılır | Alan Almanca adla gelir; adlar kullanıcının sayılır, dil değişince değişmez | geçti |
| DL32 | Her dilde bugünün tarihi, ay başlığı ve haftanın günleri yazılır | Yedi gün de farklı ve o dilde; tarihte gün ve yıl okunur, Türkçe ad kalmaz | geçti |
| DL33 | Sayılı yazılar 0, 1, 2, 5, 12, 22 ve 105 için her dilde yazılır | Her sayıda o dilin doğru biçimi seçilir, içinde / ya da {0} kalmaz | geçti |
| DL34 | Saatli görev varken dil değişir | Kurulu hatırlatma yeni dilde yeniden kurulur, iki kez çalmaz | geçti |
| DL35 | Dil değişince Android tarafına bildirim yazıları gönderilir | Yedi yazının hepsi yeni dilde gider | geçti |
| DL36 | Haftalık kâğıt Türkçe ve İngilizce çizilir | Kâğıttaki gün adları seçili dilde çıkar, yani iki resim farklıdır | geçti |
| DL37 | Daha yeni bir sürümde seçilmiş, bu sürümde olmayan bir dil kayıtta durur | Telefonun dili kullanılır, seçim silinmez | geçti |
| DL38 | Başka dilde yazılmış notlar aranır: "ısı", "ISI", "Übung", "ÉTÉ" | Büyük küçük harf ve işaret fark etmeden bulunur | geçti |
| DL39 | Dil listesindeki adlara bakılır | Her dil kendi adıyla ve bir kez yazar | geçti |

## Örnek notlar (37)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| OR01 | Uygulama ilk kez kurulup açılır | Kişisel alanda "Örnekler" klasörü ve beş sayfa, takvimde yarın için bir etkinlik vardır; hoş geldin notu sabittir | geçti |
| OR02 | Örnek notlar silinir, çöp boşaltılır, uygulama beş kez kapanıp açılır | Örnekler bir daha gelmez | geçti |
| OR03 | Eski sürümden kalma, notları olan bir kayıtla yeni sürüm açılır | Örnek konmaz, eski notlara dokunulmaz | geçti |
| OR04 | İlk açılışta örneklerin bir dosyası okunamaz (assets/ornek/tr.txt) | Uygulama örneksiz açılır, yarım örnek kalmaz, sonraki açılışta yeniden denenmez; Ayarlar’dan eklenebilir | geçti |
| OR05 | İlk açılışta örneklerin bir dosyası okunamaz (assets/ornek/el_yazisi.json) | Uygulama örneksiz açılır, yarım örnek kalmaz, sonraki açılışta yeniden denenmez; Ayarlar’dan eklenebilir | geçti |
| OR06 | İlk açılışta örneklerin bir dosyası okunamaz (assets/ornek/gezi.jpg) | Uygulama örneksiz açılır, yarım örnek kalmaz, sonraki açılışta yeniden denenmez; Ayarlar’dan eklenebilir | geçti |
| OR07 | Ayarlar’dan örnekler üç kez eklenir | Klasörler "Örnekler", "Örnekler 2", "Örnekler 3" olur, eskiler değişmez | geçti |
| OR08 | İlk açılış Türkçe dilinde yapılır | Örnekler bu dilde gelir; bağlantılar doğru sayfaya gider, yazılarda işaret artığı kalmaz | geçti |
| OR09 | İlk açılış English dilinde yapılır | Örnekler bu dilde gelir; bağlantılar doğru sayfaya gider, yazılarda işaret artığı kalmaz | geçti |
| OR10 | İlk açılış Español dilinde yapılır | Örnekler bu dilde gelir; bağlantılar doğru sayfaya gider, yazılarda işaret artığı kalmaz | geçti |
| OR11 | İlk açılış Português (Brasil) dilinde yapılır | Örnekler bu dilde gelir; bağlantılar doğru sayfaya gider, yazılarda işaret artığı kalmaz | geçti |
| OR12 | İlk açılış Deutsch dilinde yapılır | Örnekler bu dilde gelir; bağlantılar doğru sayfaya gider, yazılarda işaret artığı kalmaz | geçti |
| OR13 | İlk açılış Français dilinde yapılır | Örnekler bu dilde gelir; bağlantılar doğru sayfaya gider, yazılarda işaret artığı kalmaz | geçti |
| OR14 | İlk açılış Italiano dilinde yapılır | Örnekler bu dilde gelir; bağlantılar doğru sayfaya gider, yazılarda işaret artığı kalmaz | geçti |
| OR15 | İlk açılış Bahasa Indonesia dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR16 | İlk açılış Bahasa Melayu dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR17 | İlk açılış Tiếng Việt dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR18 | İlk açılış Polski dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR19 | İlk açılış Nederlands dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR20 | İlk açılış Română dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR21 | İlk açılış Čeština dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR22 | İlk açılış Svenska dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR23 | İlk açılış Magyar dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR24 | İlk açılış Русский dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR25 | İlk açılış 中文（简体） dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR26 | İlk açılış 日本語 dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR27 | İlk açılış 한국어 dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR28 | İlk açılış हिन्दी dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR29 | İlk açılış العربية dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR30 | İlk açılış বাংলা dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR31 | İlk açılış اردو dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR32 | İlk açılış ไทย dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR33 | İlk açılış Filipino dilinde yapılır | Bu dilde örnek olmadığı için İngilizce örnekler gelir; bağlantılar doğru sayfaya gider | geçti |
| OR41 | Örnek notların hepsi PDF yapılır, çizim sayfası okunur | Dört PDF de oluşur; çizimde el yazısı, şekil ve renk vardır | geçti |
| OR42 | Örneklerdeki resim, örnekler dururken ve silindikten sonra dosya temizliği çalışır | Dururken resim silinmez; çöp boşaltılınca yer açılır | geçti |
| OR43 | Ayarlar’da "Örnek notları ekle" satırına art arda iki kez dokunulur | Örnekler bir kez eklenir, eklendiği söylenir | geçti |
| OR44 | Hoş geldin notundaki kutucuk işaretlenir, not kapatılır | Kutucuk kayıtta da işaretlidir, notun geri kalanı değişmez | geçti |

## Yazdırma (14)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| YZ01 | Yazılı bir notun ⋯ menüsünden Yazdır’a basılır | Yazdırma ekranı notun adıyla açılır, A4 bir PDF hazırdır | geçti |
| YZ02 | Yazdırma ekranında kâğıt mektup boyu, sonra yatay A4, sonra yine A4 yapılır | Her seferinde o kâğıda göre yeni dizilmiş PDF verilir; aynı kâğıt yeniden üretilmez | geçti |
| YZ03 | Hiç yazılmamış, adsız bir not yazdırılmak istenir | "Yazdırılacak bir şey yok" denir, ekran açılmaz | geçti |
| YZ04 | Yazdırma hizmeti olmayan telefonda Yazdır’a basılır | Bunu söyler ve PDF olarak paylaşmayı önerir | geçti |
| YZ05 | Android yazdırma ekranını açarken hata verir | Uygulama kapanmaz, "Yazdırma ekranı açılamadı" der, not yerindedir | geçti |
| YZ06 | Çok uzun paragraf, madde, alıntı, bilgi kutusu ve tablo hücresi olan not yazdırılır (A4, mektup, yatay A5 ve küçük A6 kâğıt) | Hiçbiri sayfaya sığmadığı için hata vermez, hepsi sayfalara bölünür | geçti |
| YZ07 | Arapça, Hintçe, Japonca ve emoji karışık, sayfalarca süren not PDF yapılır | Hata vermez; yabancı yazı satır satır sayfalara bölünür | geçti |
| YZ08 | Kareli koyu kâğıttaki çizimin menüsünden Yazdır’a basılır, desen kapatılır | Desen sorulur; seçim hatırlanır, yazdırma ekranı açılır | geçti |
| YZ09 | Koyu kâğıda beyaz ve sarı kalemle çizilmiş sayfa kâğıda basılacak hale getirilir | Zemin beyaz olur, çizgiler beyaz kâğıtta görünür; PDF sayfası ise olduğu gibi kalır | geçti |
| YZ10 | Dik, yatay ve çok uzun çizim sayfaları A4, mektup ve yatay kâğıda yerleştirilir | Hiçbiri kâğıttan taşmaz, oranı bozulmaz, ortada durur | geçti |
| YZ11 | İki not arka arkaya yazdırılır, birincisinin ekranı kapanmıştır | İkinci ekranda ikinci not vardır; eski dosyalar birikmez | geçti |
| YZ13 | Amerika’da kullanılan telefonda not yazdırılır | Kâğıt A4 değil, orada kullanılan mektup boyuyla başlar | geçti |
| YZ12 | Menü Arapça uygulamada açılır | Yazdır satırı Arapçadır ve menü ekranın sol köşesindedir | geçti |
| YZ14 | Koyu kâğıttaki çizim desensiz yazdırılır | Kâğıdın boş yeri bembeyazdır; ekrandaki kırık beyaz basılmaz | geçti |

## Hakkında ve gizlilik (4)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| HK01 | Ayarlar’dan NoteClub hakkında açılır, Gizlilik ve Lisanslar’a girilip geri dönülür | Ad, geliştirici, site ve sürüm doğrudur; site düz yazıdır, dokununca bir şey açılmaz | geçti |
| HK02 | Hakkında sayfası %200 yazıyla 320 genişlikte telefonda, tablette ve açık temada açılır | Taşma olmaz; sığmayan site adın altına iner, kesilmez | geçti |
| HK03 | Hakkında ve Gizlilik 26 dilde, küçük telefonda tek tek açılır | Hiçbirinde taşma ya da Türkçe kalan yazı yok | geçti |
| HK04 | Gizlilik sayfasındaki sözler Android izin listesiyle karşılaştırılır | İnternet, konum ve kişiler izni gerçekten istenmiyor; reklam ya da takip paketi yok | geçti |

## Sağdan sola yazılan diller (9)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| YO01 | Uygulama Arapça açılır, alt menüde sekmeler arasında gezilir | Menü düğmesi sağda, ilk sekme en sağdadır; yazılar sağa yaslanır | geçti |
| YO02 | Arapça uygulamada nota önce o dilde, sonra İngilizce bir satır yazılır | O dildeki satır sağdan, İngilizce satır soldan başlar; geri düğmesi sağdadır | geçti |
| YO03 | Arapça uygulamada çizim açılır, soldan sağa bir çizgi çekilir | Kâğıt ve araçlar aynalanmaz: çizgi parmağın geçtiği yerde durur | geçti |
| YO04 | Uygulama Urduca açılır, alt menüde sekmeler arasında gezilir | Menü düğmesi sağda, ilk sekme en sağdadır; yazılar sağa yaslanır | geçti |
| YO05 | Urduca uygulamada nota önce o dilde, sonra İngilizce bir satır yazılır | O dildeki satır sağdan, İngilizce satır soldan başlar; geri düğmesi sağdadır | geçti |
| YO06 | Urduca uygulamada çizim açılır, soldan sağa bir çizgi çekilir | Kâğıt ve araçlar aynalanmaz: çizgi parmağın geçtiği yerde durur | geçti |
| YO07 | Arapça uygulamada sol menü ekranın kenarından parmakla açılır, dışına dokunularak kapatılır | Menü sağ kenardan gelir, sağa yapışıktır; kapanınca ana ekran durur | geçti |
| YO08 | Uygulama açıkken dil Türkçeden Arapçaya, sonra yeniden Türkçeye çevrilir | Ekranın yönü her seferinde yerinde döner, hata çıkmaz | geçti |
| YO09 | Tablette Arapça açılır | Yan menü sağdadır, içerik solunda kalır | geçti |

## Daha yeni sürümlerle uyum (9)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| IU01 | Daha yeni bir sürümde yazılmış, bilinmeyen parçası olan not açılır, altına yazılır, kapatılır | Parçanın yerinde kısa bir açıklama durur; kayıtta parça, içi ve bilinmeyen biçimler aynen kalır | geçti |
| IU02 | Bilinmeyen parçası olan not düz yazı ve PDF olarak paylaşılır | Çökmez; tanınan satırların hepsi çıkar | geçti |
| IU03 | Daha yeni sürümün bilinmeyen sayfa türüne listeden dokunulur | Sayfa açılmaz, kısa bir açıklama çıkar, içeriği değişmez | geçti |
| IU04 | Bilinmeyen türdeki sayfa kopyalanır, klasöre taşınır, çöpe atılıp geri getirilir, uygulama kapanıp açılır | Türü ve içeriği her adımda aynı kalır | geçti |
| IU05 | Yeni sürümün resim sayfasında burada bir açıklama yazılır, bir resim silinir | Kalan resmin ve sayfanın bilinmeyen bilgileri durur, silineninki gider | geçti |
| IU06 | Yeni sürümün ses sayfasına burada not ve işaret eklenir | Sayfanın ve eski notun bilinmeyen bilgileri durur | geçti |
| IU07 | Yeni sürümün kâğıt deseni ve sayfa bilgisi olan çizimine burada bir çizgi eklenir | Desen burada düz görünür ama kayıtta adı ve diğer bilgiler durur | geçti |
| IU08 | Bilinmeyen desenli kâğıda burada başka desen seçilir | Yeni seçim geçerli olur, eski ad geri gelmez | geçti |
| IU09 | Kayıt bozuksa ya da bilinen bir bilgi burada kaldırıldıysa kaydedilir | Yeni kayıt olduğu gibi yazılır, kaldırılan bilgi geri gelmez | geçti |

## Rastgele dokunan parmak (40)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| PR01 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 1) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR31 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 31) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR02 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 2) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR03 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 3) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR32 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 32) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR33 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 33) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR04 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 4) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR05 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 5) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR34 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 34) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR06 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 6) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR35 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 35) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR07 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 7) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR36 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 36) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR08 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 8) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR37 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 37) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR09 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 9) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR38 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 38) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR10 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 10) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR39 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 39) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR40 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 40) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR21 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 21) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR22 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 22) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR23 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 23) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR11 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 11) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR24 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 24) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR12 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 12) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR25 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 25) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR26 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 26) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR13 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 13) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR27 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 27) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR14 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 14) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR28 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 28) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR15 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 15) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR29 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 29) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR16 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 16) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR30 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 30) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR17 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 17) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR18 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 18) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR19 | Telefonda rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri (dizi 19) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |
| PR20 | Tablette rastgele 60 dokunuş, uzun basma, yazma, kaydırma, geri, döndürme (dizi 20) | Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz | geçti |

## Günlük hayattan uzun denemeler (12)

| No | Yapılan | Beklenen | Sonuç |
|---|---|---|---|
| H01 | Yeni kullanıcı: klasör açar, içine not yazar, sabitler, uygulamayı kapatıp açar | Klasör, not ve sabitleme durur; nota ana sayfadan tek dokunuşla girilir | geçti |
| H02 | Öğrenci haftası: 5 ödev ekler, 2sini bitirir, birini yarına erteler, uygulamayı kapatıp açar | Sayılar ve gruplar aynı kalır, ertelenen Yaklaşan da görünür | geçti |
| H03 | Yanlışlıkla: klasör silinir, Geri al kaçırılır, çöp kutusundan geri getirilir, içindeki not açılır | Not yazısıyla birlikte klasöründedir | geçti |
| H04 | İki çalışma alanı arasında gidip gelinir, aynı adlı klasör ve notlar açılır, arama yapılır | Alanların içerikleri birbirine hiç karışmaz | geçti |
| H05 | Gece kullanımı: açık temaya geçilir, büyük yazı seçilir, uygulama kapatılıp açılır | Seçimler durur, not büyük yazıyla açılır | geçti |
| H06 | Günlük kilitlenir, telefon arkadaşa verilir: arama, ana sayfa, Kitaplık ve Çöp gezilir | Günlüğün yazısı hiçbir yerde görünmez, dokununca şifre sorar | geçti |
| H07 | Sınav günü takvimde seçilir, etkinlik eklenir, saati değiştirilir, bildirimine dokunulur | Tek bildirim kurulur, dokununca Takvim o günde açılır | geçti |
| H08 | Notta liste, tablo ve başlık yapılır, geçmişten eski haline dönülür, vazgeçilip yeni haline dönülür | İki hal de eksiksiz durur | geçti |
| H09 | Acele: not yazılırken geri tuşuna 6 kez üst üste basılır | Not kaydolur, uygulama ana sayfadan çıkar, hata olmaz | geçti |
| H10 | Sabırsız: + düğmesine, sonra Not a ve yere çift çift basılır | Tek not açılır | geçti |
| H11 | Listede bir nota çok hızlı iki kez dokunulur, sonra bir kez geri basılır | Not bir kez açılır, geri basınca listeye dönülür | geçti |
| H12 | Telefonda yer biter: not yazılır, görev eklenir, klasör açılır; sonra yer açılır | Her birinde söylenir, uygulama kapanmaz, yazılan ekranda durur ve yer açılınca kaydolur | geçti |

<!-- /liste -->
