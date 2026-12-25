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

Eksik kalanlar (yapılmadı):

- [ ] Yakıt, hasar/tamir, vites, motor sesi
- [ ] Trafik kuralları, yaya çarpışma tepkisi, polis/ceza
- [ ] Araç garajı/atölye binası ve araç kaplaması seçimi

Kabul ölçütü (karşılandı): oyuncu salon önünden bir araca binip sokakta sürebilir, aracı satıp parasını alabilir; tüm bunlar kayıt sonrası korunur.

### Aşama 4 — İnşaat, emlak ve şehir (planlanıyor)
1. `WorldLayout` bölge sabitleri: sanayi, çarşı, konut, galeri sokağı; her bölge için giriş kapısı (`Area3D` + `Events.district_entered`).
2. `DistrictManager`: bölge yükleme/boşaltma (mobil bellek için yalnızca aktif bölge sahnesi).
3. `ConstructionSystem`: arsa satın alma, inşaat süresi, malzeme maliyeti, tamamlanınca işletme geliri.
4. `RealEstateSystem`: konut/ticari mülk alımı, kira geliri, değer artışı.
5. `Business` genişletmesi: işletme seviyeleri, çalışan atama, günlük rapor.
6. Testler: arsa alma, inşaat süresi, kira toplama, bölge geçişleri, kayıt uyumu.

### Aşama 5 — Cila (planlanıyor)
- İskelet animasyonlu karakterler, ses ve müzik, grafik ayarları (gölge/kalite), bulut dışı yedekleme, iOS dışa aktarma doğrulaması.

## Teknik borç ve riskler

| Konu | Durum | Not |
| --- | --- | --- |
| Gerçek cihaz testi | Açık | Ortamda KVM/Android cihaz yok |
| iOS dışa aktarma | Doğrulanmadı | macOS/Xcode gerekir |
| Kayıt geçişi | Yok | Şema değişirse `SAVE_VERSION` + `_migrate()` gerekir |
| Ses | Yok | `AudioStreamPlayer` düğümleri eklenmeli |
| Araç derinliği | Kısmi | Yakıt/hasar/trafik yok; arcade fizik |
| Şehir ölçeği | Tek blok | Bölge yükleme (DistrictManager) gerekli |
| Denge | Kaba | Sayılar `Balance` içinde; oynanış testiyle ayarlanmalı |
| Yerelleştirme | Yalnızca Türkçe | `Loc` sözlüğü çok dilli yapıya genişletilebilir |
