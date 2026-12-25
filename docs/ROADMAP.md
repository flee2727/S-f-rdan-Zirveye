# Yol haritası

Bu belge, uygulanmış olan Aşama 1–2 ile planlanan Aşama 3–5 arasındaki sınırı açıkça gösterir. **Planlanan maddeler henüz kodlanmadı ve test edilmedi.**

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

## Planlanan

### Aşama 3 — Araç alım satımı ve sürüş
Amaç: oyuncunun şehirde araçla dolaşması, araç alıp satması.

1. `Balance.VEHICLES`: ad, fiyat, hız, hızlanma, yakıt tüketimi, koltuk, ikinci el değer kaybı.
2. `VehicleSystem` autoload: sahip olunan araçlar, satın alma/satma, kayıt anahtarı `vehicles`.
3. `Vehicle` sahnesi: `VehicleBody3D` (veya mobil için basitleştirilmiş `CharacterBody3D` + tekerlek görselleri), far/ses yer tutucuları.
4. `Player` durum makinesi: `ON_FOOT` / `DRIVING`. Etkileşim (`E` veya dokunma) ile araca binme.
5. Kamera: `camera_rig.target` alanı araca geçer; mesafe/açı araç boyutuna göre ayarlanır.
6. Mobil kontroller: gaz/fren düğmeleri, direksiyon için yatay joystick; kamera aynı sağ yarı dokunma.
7. Testler: binme/inme, hızlanma, çarpışma, yakıt, satış fiyatı, kayıt/geri yükleme.

Kabul ölçütü: oyuncu salon önünden bir araca binip sokakta sürebilir, aracı satıp parasını alabilir; tüm bunlar kayıt sonrası korunur.

### Aşama 4 — İnşaat, emlak ve şehir
1. `WorldLayout` bölge sabitleri: sanayi, çarşı, konut, galeri sokağı; her bölge için giriş kapısı (`Area3D` + `Events.district_entered`).
2. `DistrictManager`: bölge yükleme/boşaltma (mobil bellek için yalnızca aktif bölge sahnesi).
3. `ConstructionSystem`: arsa satın alma, inşaat süresi, malzeme maliyeti, tamamlanınca işletme geliri.
4. `RealEstateSystem`: konut/ticari mülk alımı, kira geliri, değer artışı.
5. `Business` genişletmesi: işletme seviyeleri, çalışan atama, günlük rapor.
6. Testler: arsa alma, inşaat süresi, kira toplama, bölge geçişleri, kayıt uyumu.

### Aşama 5 — Cila
- İskelet animasyonlu karakterler, ses ve müzik, grafik ayarları (gölge/kalite), bulut dışı yedekleme, iOS dışa aktarma doğrulaması.

## Teknik borç ve riskler

| Konu | Durum | Not |
| --- | --- | --- |
| Gerçek cihaz testi | Açık | Ortamda KVM/Android cihaz yok |
| iOS dışa aktarma | Doğrulanmadı | macOS/Xcode gerekir |
| Kayıt geçişi | Yok | Şema değişirse `SAVE_VERSION` + `_migrate()` gerekir |
| Ses | Yok | `AudioStreamPlayer` düğümleri eklenmeli |
| Denge | Kaba | Sayılar `Balance` içinde; oynanış testiyle ayarlanmalı |
| Yerelleştirme | Yalnızca Türkçe | `Loc` sözlüğü çok dilli yapıya genişletilebilir |
