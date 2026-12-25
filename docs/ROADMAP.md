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
- [x] Testler: 523 kontrol, 0 hata

### Aşama 4.5 — Görsel ve dünya derinliği (tamamlandı)

- [x] `TrafficVehicle`/`TrafficFlow`: iki şeritte 5 NPC araç, kırmızı ışıkta durma, öndeki araç/oyuncu aracına göre yavaşlama, harita dışı geri dönüş
- [x] `InteriorDecorator`: tezgâh, raflar, halı, sandalye, bitki, saat/tablo, tavan panelleri ve binaya özel eşyalar (inşaat: masa/miğfer, garaj: lastik/takım duvarı, galeri: spot/pedestal, emlak: kanepe/pano)
- [x] `ConstructionVisuals`: proje bitince dünyada görünür değişim (garaj kapıları + ışık, salon genişletme kütlesi + afiş, yenilenen vitrin)
- [x] Testler: NPC hareketi, kırmızı ışık, araç mesafesi, geri dönüş, inşaat görselleri, dekorasyon yoğunluğu

### Aşama 5 — Cila ve bağlılık (ilk dilim tamamlandı)

- [x] Ortam: ACES tonlama, sis (mesafe + yükseklik), glow, doygunluk/kontrast, saat bazlı güneş rengi-enerjisi ve dönüşü
- [x] Prosedürel dokular (`asphalt`, `concrete`, `tiles`, `checker`) ve mesh önbelleği (mobil bellek tasarrufu)
- [x] Cephe/şehir detayları: neon şerit, posterler, saksılar, süpürgelik, komşu bina vitrin+tente, sokak lambaları
- [x] `ProgressSystem`: XP/seviye (para + itibar ödülü), günlük hedef (müşteri/gelir/ekipman rotasyonu), müşteri serisi bonusu (en fazla %20), kayıt/geri yükleme
- [x] HUD: seviye + XP çubuğu, günlük hedef çubuğu, seri göstergesi; müşteri üstünde antrenman ilerleme çubuğu
- [x] Testler: seviye atlama, günlük hedef türleri/ödeme, seri artışı ve bozulması, kayıt geri yükleme, HUD bileşenleri
- [ ] Sonraki: iskelet animasyonlu karakterler, müzik/ortam sesi, grafik kalite ayarları (gölge mesafesi, glow), iOS dışa aktarma doğrulaması, bulut yedekleme

## Teknik borç ve riskler

| Konu | Durum | Not |
| --- | --- | --- |
| Gerçek cihaz testi | Açık | Ortamda KVM/Android cihaz yok |
| iOS dışa aktarma | Doğrulanmadı | macOS/Xcode gerekir |
| Kayıt geçişi | Yok | Şema değişirse `SAVE_VERSION` + `_migrate()` gerekir |
| Ses | Kısmi | Motor sesi prosedürel; müzik ve ortam sesi yok |
| Araç derinliği | Kısmi | Yakıt/hasar/trafik var; manuel vites ve süspansiyon yok |
| Şehir ölçeği | Tek cadde | 4 bölge tek şeritte; bölge yükleme (DistrictManager) ve NPC trafik yok |
| Denge | Kaba | Sayılar `Balance` içinde; oynanış testiyle ayarlanmalı |
| Yerelleştirme | Yalnızca Türkçe | `Loc` sözlüğü çok dilli yapıya genişletilebilir |
