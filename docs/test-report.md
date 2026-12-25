# Test raporu

Son güncelleme: 2026-12-25 (Aşama 1–4 + 4.5 + 5 ilk dilim: görsel kalite, NPC trafiği, ilerleme/bağlılık sistemleri)

## Ortam

| Bileşen | Sürüm / not |
| --- | --- |
| İşletim sistemi | Debian 13 (headless konteyner) |
| Godot | 4.3.stable.official.77dcf97d8 |
| Görüntü | `gl_compatibility`; yazılım tabanlı OpenGL, `xvfb` ile ekran görüntüsü |
| Android SDK | build-tools 34.0.0, platform 34, JDK 17 |
| Donanım hızlandırma | Yok (`/dev/kvm` bulunmuyor) → Android emülatörü çalıştırılamadı |

## Otomatik testler

Komut:

```bash
godot --headless --path . res://tests/test_runner.tscn
```

Son sonuç: **`SUMMARY | checks=552 failures=0` → `RESULT | ALL_TESTS_PASSED`** (çıkış kodu 0).

Kapsam:

| Alan | Doğrulananlar |
| --- | --- |
| Denge/veri | Tüm ekipmanlarda fiyat, gelir, boyut, ad; 7 görev; başlangıç parası; inşa alanı |
| Yerelleştirme | Kodda kullanılan tüm `Loc.t` / `Loc.tf` anahtarları Türkçe sözlükte mevcut (eksik anahtar testi) |
| Yerleştirme | Izgara hizalama, 90° dönüşte boyut takası, kapı koridoru reddi, sınır dışı reddi, dolu alan reddi, boş alan kabulü |
| Dünya | Müşteri giriş/çıkış yolları, salon ölçüleri, oyuncu doğuş noktası |
| Sahne açılışı | Oyuncu, kamera, arayüz/joystick, başlangıç ekipmanı, başlangıç parası, ilk görev |
| Dokunmatik girdi | Joystick `_gui_input` ile değer üretimi ve oyuncuya bağlanması, bırakınca sıfırlanma; sağ yarıda kamera dönüşü, sol yarıda dönmeme |
| Hareket/çarpışma | Joystick ile ilerleme, salon duvarının durdurması, ön cephenin durdurması, salona giriş görevi |
| Müşteri döngüsü | Üretim, antrenman, ödeme, gelir artışı, hizmet sayacı, görev ilerlemesi |
| Satın alma | Yetersiz bakiyede ret, geçerli satın alma, para düşümü, bekleyen ekipman, yerleştirme modu |
| Yerleştirme akışı | Kapı koridorunda geçersiz + onay reddi, geçerli onay + ekipman eklenmesi, dolu alana ret, iptalde tam iade |
| Bakım | Düşük durumda gelir azalması, arızalı ekipmanın müşteri almaması ve gelir üretmemesi, onarım ücreti ve durum yenileme |
| Personel | İşe alma bedeli, çift işe alma reddi, gelir bonusu, yıpranma çarpanı, günlük maaş düşümü, maaş ödenemezse ayrılma, temizlikçi otomatik onarımı |
| İşletmeler | İtibar kapısı, açma bedeli, çift açma reddi, günlük pasif gelir |
| Görev zinciri | 7 görevin sırayla tamamlanması (`is_all_done`) |
| Kayıt/geri yükleme | Para, itibar, ekipman türleri ve konumları, ekipman durumu, personel, işletmeler, görev ilerlemesi, gün/saat, oyuncu konumu ve yönü |
| Araçlar | Yetersiz parada ret, geçersiz tür reddi, satın alma ve bedel, garaj kaydı, sahneye doğurma |
| Sürüş | Araca binme (çarpışma kapanır, kamera araca geçer), gazla ilerleme, hız kazanma, direksiyonla dönme, salon cephesinden geçememe, inme (çarpışma ve kamera geri döner), satış ve gelir |
| Otomatik kayıt | Dosya oluşturma, geçerli JSON, sürüm alanı, dünya verisi |
| Zaman | Gün ilerlemesi, gün başı sıfırlama, kapanış saatinde kapalı, sabah açık |
| Aşama 4 veri | 4 bölge ve sınır geçişleri, inşaat/mülk fiyat-süre-kira-limit alanları, vites eşikleri, yakıt maliyeti, mülk satış değeri |
| Şehir dünyası | `CityBuilder` düğümü, 2 trafik ışığı, ≥2 servis alanı, 4 girilebilir bina (rect/masa/merkez eşleşmesi), salonun bina sayılmaması, yaya ve trafik sistemi bağlantısı |
| Bina girişi | Galeri kapısından yürüyerek içeri girme, HUD'da bina adı, masa düğmesiyle 4 panelin (işletme/inşaat/emlak/araç) açılması |
| İnşaat | Proje başlatma, tek aktif proje kuralı, gün sayacı, bedel düşümü, gün geçişiyle tamamlanma, gelir çarpanı (+%5), kapasite bonusu (+2), garajın park kapasitesini artırması |
| Emlak | Alım ve bedel, geçersiz tür reddi, günlük kira geliri, portföy limiti, %80 satış geliri |
| Araç derinliği | Dolu depo/hasarsız teslim, vites göstergesi (N→ileri), motor ses düğümü ve frekansı, sürüşte yakıt tüketimi, yakıtsız aracın sürilemez olması, yakıt doldurma ücreti, hasar ve tamir ücreti, çarpışma hasarı |
| Trafik | Kırmızı ışıkta geçiş cezası, hız limiti cezası, limit altında ceza yok, ışık durum değişimi |
| Yayalar | Araç çarpmasının algılanması, ceza veya itibar kaybı, araçta hasar |
| Müşteri yoğunluğu | Kuyruk yerlerinin farklılığı, kapasite hesabı, kuyruk uzunluğu ve geliş sırası, kalabalık ayrışması, sabırsızlık → kayıp müşteri + itibar kaybı |
| Aşama 4 kaydı | İnşaat durumu, emlak portföyü ve araç yakıt/hasar değerlerinin yazılıp geri yüklenmesi |
| NPC trafiği | 5 araç üretimi, ışıklara bağlanma, şeritte ilerleme, kırmızı ışıkta yavaşlama, öndeki araç mesafesi, harita dışı geri dönüş |
| İnşaat görselleri | Başlangıçta kapalı garaj arsası, proje bitince garaj kapıları + ışıklar, salon genişletme kütlesi ve afişi, vitrin yenilemesi, sıfırlamada geri dönüş |
| İç mekân dekoru | Binaya özel dekorasyonun ≥20 mesh üretmesi |
| İlerleme (XP/seviye) | Seviye eşiği, XP ile seviye atlama, artan XP taşması |
| Günlük hedef | 3 gün için hedef türü rotasyonu (müşteri/gelir/ekipman), tamamlanma, ödül ödemesi, tekrar ödememe |
| Seri (streak) | Müşteriyle artış, bonus oranı, memnun olmayan müşteride sıfırlanma |
| İlerleme kaydı | `Progress.to_dict()`/`from_dict()` geri yüklemesi, HUD seviye bileşenleri, Türkçe hedef metni |
| Grafik kalitesi | Düşük/Orta/Yüksek ön ayarlarında gölge-sis-glow durumu, gölge mesafesi, döngü, etiket, kayıt geri yükleme, ayarlar düğmesi |
| Işık ayıklama | Uzak omni ışıkların kapatılması, yakın ışığın açık kalması, toplam/açık ışık sayısı tutarlılığı |
| Müzik | Prosedürel akış üretimi (süre < 3 sn, 352.800 bayt veri), döngü bayrağı, örnekleme hızı, aç/kapat, kayıt geri yükleme |

### Headless uyarısı (bilinen, zararsız)

`--headless` çalıştırmalarında Godot'nun `dummy` oluşturucusu `Parameter "m" is null` (mesh_get_surface_count) uyarıları basar. Aynı sahne `xvfb` ile gerçek OpenGL bağlamında çalıştırıldığında bu uyarı **görülmez** (0 adet); test sonuçlarını etkilemez.

Not: Testler gerçek sahneyi (`scenes/main.tscn`) örneğe ekleyip gerçek fizik kareleriyle çalışır; mock kullanılmaz. Yalnızca müşteri simülasyonu hız için `auto_tick = false` ile elle kare kare sürülür (aynı `tick()` kodu).

## Görsel doğrulama

`xvfb-run` + `tools/screenshot_runner.tscn` ile 1280×720 PNG üretildi; her görünümde çıkış kodu 0 ve 0 betik hatası:

| Görünüm | Ne doğrulandı |
| --- | --- |
| `spawn` | Salon cephesi, tabela, sokak, komşu binalar, gölgeler |
| `interior` | Salon içi, ekipman, tavan, aydınlatma |
| `street` | Sokak, yol, karşı binalar |
| `placement` | Hayalet ekipman, geçerlilik rengi, yerleştirme çubuğu |
| `shop` | Mağaza paneli, fiyatlar, satın alma düğmeleri |
| `salon` | Bakım listesi, durum yüzdesi, onarım düğmesi, personel kartları |
| `businesses` | İşletme kartları, kilit/açık durumu, itibar ve maliyet koşulları |
| `vehicles` | Araç galerisi kartları, fiyat, satış değeri, maks. hız, satın alma düğmeleri |
| `driving` | Araç içi üçüncü şahıs sürüş kamerası, araç modeli, "İn (E)" düğmesi, satın alma bildirimi |
| `quests` | Görev paneli |

## APK doğrulaması

Üretim: `godot --headless --path . --export-debug "Android" dist/sifirdan-zirveye.apk`

| Kontrol | Sonuç |
| --- | --- |
| Dosya | `dist/sifirdan-zirveye.apk`, 48.262.584 bayt (2026-12-25 17:40, Aşama 4 koduyla yeniden derlendi) |
| İmza | `apksigner verify` → v1 (JAR), v2 ve v3 şemaları geçerli; imzalayan: `CN=Android Debug` |
| Hizalama | `zipalign -c -v 4` → başarılı |
| Paket | `com.sifirdanzirveye.game`, versionCode 1, versionName 0.1.0 |
| SDK | minSdk 21, targetSdk 34, compileSdk 34 |
| Yerel kod | `arm64-v8a`, `armeabi-v7a` |
| Etiket | `Sıfırdan Zirveye` |
| İçerik | APK içinde 44 `.gdc` (kaynak 44 `.gd` ile birebir; `city_builder`, `construction_system`, `real_estate_system`, `traffic_system`, `pedestrian_manager`, `service_zone`, `construction_panel`, `real_estate_panel` dahil doğrulandı), `project.binary`, sahne remap dosyaları |

Not: `--headless` çalıştırmalarında motorun "dummy" render katmanı `Parameter "m" is null` uyarıları üretir (`servers/rendering/dummy/storage/mesh_storage.h`). Bu, gerçek renderer ile yapılan `xvfb` çalıştırmalarında görülmez (0 hata) ve proje kaynaklı değildir.

**Yapılamayan:** APK'nın gerçek Android cihaz veya emülatörde çalıştırılması. Ortamda `/dev/kvm` yok; KVM'siz emülatör pratik değil. Bu nedenle dokunmatik girdi, ekran oranı ve mobil GPU davranışı cihazda doğrulanmadı. Bunun yerine aynı kod yolu `InputEventScreenTouch/Drag` olaylarıyla masaüstünde test edildi.

## Performans notları

- Hedef: orta segment Android (OpenGL ES 3.0). MSAA kapalı, tek yönlü ışık, 2048 gölge haritası, doku yok.
- Sahne: ~1 salon (duvar/zemin/tavan), sokak, 3 komşu blok, prosedürel ekipman ve müşteriler.
- Ekipman başına 6–14 mesh; müşteri başına ~8 mesh; aynı anda en fazla 8 müşteri.
- APK 48 MB (debug şablonu her iki mimariyi içerir). Release + tek mimari (`arm64-v8a`) ile belirgin küçülür.
- Masaüstünde yazılım OpenGL ile ölçüm anlamlı değil; gerçek FPS ölçümü cihaz gerektirir.

## Bilinen açıklar

- Trafik akışı (NPC araçlar) yok; yalnızca ışıklar ve yayalar var.
- Bina içleri tek oda + masa; iç dekorasyon ve ayrı sahne geçişi yok.
- İnşaat projeleri anında görsel değişiklik üretmiyor (ekonomi/kapasite parametrelerine yansıyor).
- Ses kısmi: motor sesi prosedürel; müzik/ortam sesi yok. Animasyonlar prosedürel.
- Araç vitesi otomatik; manuel vites, süspansiyon ve görsel hasar modeli yok.
- Kayıt şeması sürüm 2; sürüm 1 kayıtları eksik alanlarda varsayılanla okunur (otomatik geçiş testi yok).
- Gerçek Android cihazda çalıştırma ve FPS ölçümü yapılmadı (KVM yok).
