# Yol haritası

Bu belge, uygulanmış olan Aşama 1–3 ile planlanan Aşama 4–5 arasındaki sınırı açıkça gösterir. **Planlanan maddeler henüz kodlanmadı ve test edilmedi.**

## Tamamlanan

### Aşama 1 — Oynanabilir prototip
- [x] Prosedürel 3D salon, sokak ve komşu binalar
- [x] Joystick ile hareket, dokunmatik üçüncü şahıs kamera, çarpışma
- [x] Müşteri geliş–antrenman–ödeme–ayrılma döngüsü
- [x] Ekipman satın alma ve dünyada yerleştirme (ızgara, yasak bölge, çakışma, iade)
- [x] Türkçe arayüz, HUD, görev paneli, ayarlar
- [x] 4 görevlik açılış zinciri
- [x] Çevrimdışı otomatik kayıt ve geri yükleme (yedekli, atomik)
- [x] Android APK dışa aktarma ve doğrulama

### Aşama 2 — Salon işletmesi derinliği
- [x] Ekipman bakım durumu, düşük durumda gelir kaybı, arıza
- [x] Onarım ekonomisi ve salon paneli
- [x] Personel: antrenör ve temizlik görevlisi, günlük maaş, bonuslar, otomatik onarım
- [x] İşletme açma: galeri, inşaat firması, emlak ofisi (itibar + para kapısı)
- [x] Günlük pasif gelir ve maaş giderleri
- [x] Görev zinciri 7 göreve çıkarıldı

### Aşama 3 — Araç alım satımı ve sürüş (ilk dilim tamamlandı)
Tamamlananlar:

- [x] `Balance.VEHICLES`: 3 araç (fiyat, satış oranı, azami hız, hızlanma, geri vites, dönüş hızı, gövde ölçüsü, renk)
- [x] `VehicleManager`: satın alma, satış, park alanı (3 nokta), `snapshot/restore`
- [x] `Vehicle` (`CharacterBody3D`, arcade fizik) + prosedürel model (gövde, kabin, cam, far, tekerlekler)
- [x] Oyuncu durumu: `driving`, araca binme/inme, çarpışma kapatma/açma, model gizleme
- [x] Kamera hedefi araca geçer, sürüşte aracın arkasına yumuşak hizalanır
- [x] HUD bağlamsal **Bin/İn** düğmesi + `E` kısayolu; `VehiclePanel` galeri
- [x] Joystick ile gaz/fren/direksiyon
- [x] Testler: yetersiz para, geçersiz tür, satın alma/satış, binme/inme, ilerleme, hız, dönüş, cepheden geçememe, kayıt/geri yükleme

Eksik kalanlar (Aşama 4'te tamamlandı):

- [x] Yakıt, hasar/tamir, vites, motor sesi
- [x] Trafik kuralları, yaya çarpışma tepkisi, ceza
- [x] Araç atölyesi/garaj binası (garaj projesiyle 6 kapalı park yeri + servis)

Kabul ölçütü (karşılandı): oyuncu salon önünden bir araca binip sokakta sürebilir, aracı satıp parasını alabilir; tüm bunlar kayıt sonrası korunur.

### Aşama 4 — İnşaat, emlak ve şehir (tamamlandı)

- [x] `Balance.DISTRICTS`: sanayi, merkez, çarşı, konut; `district_at()`/`district_name()`
- [x] `CityBuilder`: yol, kaldırım, bölge tabelaları, 4 girilebilir bina (kapı boşluklu), benzinlik, sokak eşyaları, garaj servis alanı
- [x] Girilebilir binalar: `WorldLayout.BUILDINGS` (rect, kapı, masa), oyuncu kapıdan yürüyerek girer, masada **Masa: …** düğmesi paneli açar
- [x] `ConstructionSystem`: 3 proje, tek aktif proje, günlük ilerleme, gelir/kapasite/itibar etkileri, garaj park kapasitesi
- [x] `RealEstateSystem`: 4 mülk türü, günlük kira, %80 satış değeri, portföy limitleri
- [x] `TrafficSystem`: kırmızı ışık ve hız limiti cezaları, 6 sn soğuma
- [x] `Pedestrian`/`PedestrianManager`: kaldırımda yürüyen yayalar, araç çarpması → ceza + hasar + itibar
- [x] `Vehicle`: yakıt, tüketim, hasar, tamir, otomatik vites göstergesi, prosedürel motor sesi, çarpışma hasarı
- [x] Müşteri yoğunluğu: kapasite, kuyruk sırası, sabırsızlık/kayıp müşteri, kalabalık ayrışması, en yakın ekipman
- [x] Arayüz: inşaat ve emlak panelleri, sürüş göstergesi, bölge/bina etiketi, kuyruk sayacı
- [x] Kayıt şeması 2: inşaat, emlak, araç yakıt/hasar
- [x] Testler: 552 kontrol, 0 hata

### Aşama 4.5 — Görsel ve dünya derinliği (tamamlandı)

- [x] `TrafficVehicle`/`TrafficFlow`: iki şeritte 5 NPC araç, kırmızı ışıkta durma, öndeki araç/oyuncu aracına göre yavaşlama, harita dışı geri dönüş
- [x] `InteriorDecorator`: tezgâh, raflar, halı, sandalye, bitki, saat/tablo, tavan panelleri ve binaya özel eşyalar (inşaat: masa/miğfer, garaj: lastik/takım duvarı, galeri: spot/pedestal, emlak: kanepe/pano)
- [x] `ConstructionVisuals`: proje bitince dünyada görünür değişim (garaj kapıları + ışık, salon genişletme kütlesi + afiş, yenilenen vitrin)
- [x] Testler: NPC hareketi, kırmızı ışık, araç mesafesi, geri dönüş, inşaat görselleri, dekorasyon yoğunluğu

### Aşama 5 — Cila ve bağlılık (tamamlandı)

- [x] Ortam: ACES tonlama, sis (mesafe + yükseklik), glow, doygunluk/kontrast, saat bazlı güneş rengi-enerjisi ve dönüşü
- [x] Prosedürel dokular (`asphalt`, `concrete`, `tiles`, `checker`) ve mesh önbelleği (mobil bellek tasarrufu)
- [x] Cephe/şehir detayları: neon şerit, posterler, saksılar, süpürgelik, komşu bina vitrin+tente, sokak lambaları
- [x] `ProgressSystem`: XP/seviye (para + itibar ödülü), günlük hedef (müşteri/gelir/ekipman rotasyonu), müşteri serisi bonusu (en fazla %20), kayıt/geri yükleme
- [x] HUD: seviye + XP çubuğu, günlük hedef çubuğu, seri göstergesi; müşteri üstünde antrenman ilerleme çubuğu
- [x] Testler: seviye atlama, günlük hedef türleri/ödeme, seri artışı ve bozulması, kayıt geri yükleme, HUD bileşenleri
- [x] İç mekân aydınlatması (bina başına iki gölgesiz omni ışık) ve dokulu salon zemini
- [x] `Quality`: Düşük/Orta/Yüksek ön ayarları (gölge mesafesi 45/85/130 m, sis, glow), Ayarlar'da düğme, kayıtta saklanır
- [x] `LightCuller`: 26 m'den uzak omni/spot ışıkları kapatır (ölçüm: 26 → 7 açık ışık)
- [x] `Music`: 16 sn döngülü prosedürel akor pedi, Ayarlar'da aç/kapat, kayıtta saklanır
- [x] `tools/perf_probe` + `docs/performance.md`: düğüm/mesh/ışık sayısı ve kare süresi ölçümü
### Aşama 6 — Karakter, ses, performans ve yedekleme (tamamlandı, iOS kısmi)

- [x] `HumanoidRig` (`Skeleton3D` + `BoneAttachment3D`): 11 kemik (kalça, omurga, baş, 2 kemikli kol/bacak), `set_walk`/`set_idle`/`set_workout`; oyuncu, müşteri ve yayalar bu rig'i kullanıyor (vertex skinning yok, parçalar kemiklere bağlı — placeholder)
- [x] `Sfx` autoload: tıklama, satın alma, seviye, kapı, adım, hata sesleri kodla sentezleniyor (harici dosya yok), 8 eşzamanlı oynatıcı, Ayarlar'da "Ses efektleri" anahtarı, kayıtta saklanır
- [x] `MeshMerger`: statik geometriyi malzemeye göre `SurfaceTool` ile birleştirir; script'li düğümler, iskeletler ve `no_merge` etiketli düğümler korunur; dünya mesh sayısı 912 → 516–533
- [x] `Benchmark` autoload + Ayarlar → "Performans testi": 6 sn kare süresi örnekleme, p50/p95/ortalama FPS, `user://benchmark.json`; HUD FPS göstergesi çizim çağrısı ve nesne sayısını da yazar
- [x] `Backup` autoload: sürümlü yerel yedekler (son 5), HTTP uç noktasına yükleme/indirme, Ayarlar'da "Yedek al" ve "Buluta yükle"
- [x] Salon zemini dokulu karo + süpürgelik, iç aydınlatma güçlendirildi
- [x] iOS dışa aktarma ön ayarı (`preset.1`), `tools/platform_check` ile 21 kontrol, Xcode projesi üretimi Linux'ta doğrulandı; `.ipa` macOS gerektirdiği için üretilemedi → `docs/ios.md`
- [x] Testler: 617 kontrol, 0 hata; yedekleme gerçek yerel HTTP sunucusuna karşı doğrulandı (`BACKUP_OK`)
### Aşama 7 — Yayın hazırlığı ve cila (ilk dilim tamamlandı)

- [x] `Ambient` autoload: sokak uğultusu + rüzgâr, saate göre ses düzeyi, Ayarlar → Ortam sesi, kayıtta saklanır
- [x] `tools/build_android.sh`: debug/release APK derleme + imza/hizalama doğrulaması tek komutta
- [x] Release APK (45,7 MB, demo anahtar; anahtar depo dışında) ve debug APK (48,3 MB) birlikte üretildi
- [x] Ayarlar paneli kaydırılabilir yapıldı, tüm düğmeler erişilebilir
- [x] Testler: 627 kontrol, 0 hata
- [x] `tools/playthrough_probe`: gerçek sahnede 2 oyun günü uçtan uca oynanış (12 kontrol, 0 hata)
- [ ] Sonraki: gerçek cihazda FPS/dokunmatik doğrulama, macOS üzerinde `.ipa` üretimi, karakterlere vertex skinning + hazır animasyonlar, gündüz/gece kalabalık ses karışımı, mağaza içi satın alma (Play Billing)

### Aşama 8 — Yönetim modu (tamamlandı; Aşama 9'da kaplamaya dönüştü)

- [x] Yeni varsayılan sahne `scenes/management.tscn`: üst çubuk (gün/kasa/üye/itibar/hız/Günü Bitir), sol panelde 3D diyorama, sağda sekmeli paneller
- [x] `Gym` autoload: kurulu ekipman + slot verisi; 10 ekipman türü, bakım/yıpranma, onarım, satış
- [x] `Members` autoload: aday üretimi, kayıt (aidat peşin), kapasite, memnuniyet, yenileme/ayrılma
- [x] `Market` autoload: günlük ±%8 dalgalanan fiyat endeksi (%65–%155), depo, alım-satım kârı
- [x] `Sim` autoload: hız (1×/2×/4×), `Günü Bitir`, gün defteri (gelir/gider/net), 5 günde bir otomatik kayıt
- [x] 7 panel: Üyeler, Ekipman, Piyasa, Personel, İşletme, Finans, Görev
- [x] 6 adımlı yönetim görev zinciri (`mg_ilk_uye`, `mg_ilk_gun`, `mg_ekipman`, `mg_personel`, `mg_on_uye`, `mg_sehir`)
- [x] `Quests` çoklu zincir desteği (`chain_id`) + sıra beklemeden olay sayımı (`_advance`)
- [x] 3D salon diyoraması (`gym_diorama.gd`): kauçuk zemin, logo duvarı, canlı bilgi panosu, bakıma göre renk değiştiren ekipmanlar
- [x] Ekonomi ayarı: üye günlük harcaması aidat/30, kira 40 + slot başına 8 → küçük salon kâr edilebilir
- [x] Menü: yeni oyun (sıfırla, onaylı), ses, yardım ekranı; yürüyüş modu oyun içinden kaldırıldı
- [x] Testler: `test_runner` 657 + `management_probe` 49 + `balance_probe` 7 + `platform_check` 21 + `playthrough_probe` 12 = **746 kontrol, 0 hata** (Aşama 9 ile 837 kontrol)
- [ ] Sonraki: çalışan NPC'ler ve bakım olayları, araç alım-satımı, inşaat/emlak görselleştirmesi, şehir haritası, gerçek cihazda FPS doğrulaması

### Aşama 9 — Birleşik şehir + yönetim (tamamlandı, varsayılan mod)

- [x] Açılış sahnesi `scenes/main.tscn`: şehir, salon içi, müşteriler, personel NPC'leri ve HUD tek dünyada
- [x] Yönetim kaplaması: `Yönetim` düğmesi / `Tab` ile 7 sekme sahnenin üzerinde açılır, HUD + joystick gizlenir, oyuncu girdisi kilitlenir
- [x] Ekipman verisi tek kaynağa taşındı: `Gym.installed` (`type`/`pos`/`rot`/`condition`), `EquipmentManager` bu listeyi izler
- [x] `Gym.install(type, pos, rot)` + `auto_position` + `rect_free`: konum verilmezse çakışmasız yer bulunur, slot dolunca reddedilir
- [x] Bakım durumu dünyada görünür: %60 altı ekipmanda `Bakım %NN`, arızalıda `ARIZALI` etiketi
- [x] Personel NPC senkronu: işe alım/çıkarma sahnedeki NPC'yi anında ekler/kaldırır
- [x] Boş/bozuk kayıtta başlangıç ekipmanının yeniden verilmesi (oynanamaz durum koruması)
- [x] `tools/city_probe.tscn`: birleşik sahnede 58 kontrol (kurulum, satın alma, yerleştirme, satış, onarım, personel NPC, müşteri akışı, kaplama, kayıt/geri yükleme)
- [x] Testler: `test_runner` 690 + `city_probe` 58 + `management_probe` 49 + `balance_probe` 7 + `platform_check` 21 + `playthrough_probe` 12 = **837 kontrol, 0 hata**
- [ ] Sonraki: salon çalışanları için vardiya/bakım olayları, araç alım-satımının şehir içi galeriyle bütünleşmesi, inşaat ve emlak işletmelerinin dünyada görünür şubeye dönüşmesi, genişleyen şehir (bölge yükleme), gerçek cihazda FPS doğrulaması

### Aşama 12 — Salon kimliği, araç ticareti, müteahhitlik (tamamlandı)

- [x] Salon kimliği: `Gym.gym_name` + `rename_gym()`, `is_open` (kapalıyken müşteri/üye geliri yok), günlük temizlik düşüşü ve ücretli temizlik
- [x] `Ledger` autoload: kategori + etiket + gün ile işlem defteri; `GameState.earn/spend` imzaları kategori/label alır; gün sonu dökümü ve Finans paneli defterden beslenir
- [x] Araç ticareti (`VehicleTrade`): 14 Türkçe model, günlük ilan üretimi, ekspertiz, 3 denemeli pazarlık (ret/karşı teklif/kabul), galeriye alım, bakım, satış, gerçekleşen kâr
- [x] Müteahhitlik (`Contractor`): 4 arsa, 4 proje tipi, günlük inşaat ilerlemesi, teslim sonrası daire satışı ve günlük kira geliri
- [x] Dünyada şantiye: `ConstructionVisuals` iskelet + yükselen bina + aşama tabelası; tamamlanınca "BİNA TAMAMLANDI"
- [x] Dünya masaları yönetim kaplamasının doğru sekmesini açar (galeri→araç, inşaat→inşaat, emlak→işletme)
- [x] Yönetim kaplaması 10 sekme: `uyeler, ekipman, piyasa, personel, isletmeler, arac, insaat, kampanya, finans, gorevler`
- [x] `MG_QUESTS` zinciri 16 adıma çıktı (salon adı → salonu aç → ilk üye → ilk gün → ekipman → personel → ₺50.000 → oto galeri → ilk araç → ilk satış → müteahhitlik → arsa → ilk bina → ilk daire → on üye → emlak ofisi)
- [x] Testler: `test_runner` 738 + `trade_probe` 112 + `tycoon_probe` 87 + `city_probe` 65 + `management_probe` 57 + `platform_check` 21 + `playthrough_probe` 12 + `balance_probe` 7 = **1.099 kontrol, 0 hata**
- [ ] Sonraki: salon çalışanları için vardiya/bakım olayları, ikinci el araç pazarında müşteri talebi simülasyonu, inşaat projelerinde malzeme tedarik zinciri, şehirde bölge yükleme, gerçek cihazda FPS doğrulaması

## Teknik borç ve riskler

| Konu | Durum | Not |
| --- | --- | --- |
| Gerçek cihaz testi | Açık | Ortamda KVM/Android cihaz yok; oyun içi performans testi ve FPS göstergesi cihazda çalıştırılmak üzere hazır |
| iOS dışa aktarma | Kısmi | Ön ayar + Xcode projesi üretimi doğrulandı; `.ipa` için macOS/Xcode/imzalama gerekir (`docs/ios.md`) |
| Kayıt geçişi | Yok | Şema değişirse `SAVE_VERSION` + `_migrate()` gerekir |
| Ses | Kısmi | Motor sesi, müzik ve 6 UI/ortam efekti prosedürel; gerçek cihazda dinlenerek doğrulanmadı, sürekli ortam katmanı yok |
| Araç derinliği | Kısmi | Yakıt/hasar/trafik var; manuel vites ve süspansiyon yok |
| Şehir ölçeği | Tek cadde | 4 bölge tek şeritte; bölge yükleme (DistrictManager) yok |
| Denge | Kaba | Sayılar `Balance` içinde; oynanış testiyle ayarlanmalı |
| Yerelleştirme | Yalnızca Türkçe | `Loc` sözlüğü çok dilli yapıya genişletilebilir |
