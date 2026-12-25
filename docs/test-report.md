# Test raporu

Son güncelleme: 2026-12-25 (Aşama 1 + Aşama 2 + Aşama 3 araç/sürüş)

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

Son sonuç: **`SUMMARY | checks=272 failures=0` → `RESULT | ALL_TESTS_PASSED`** (çıkış kodu 0).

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
| Dosya | `dist/sifirdan-zirveye.apk`, 48.191.156 bayt |
| İmza | `apksigner verify` → v1 (JAR), v2 ve v3 şemaları geçerli; imzalayan: `CN=Android Debug` |
| Hizalama | `zipalign -c -v 4` → başarılı |
| Paket | `com.sifirdanzirveye.game`, versionCode 1, versionName 0.1.0 |
| SDK | minSdk 21, targetSdk 34, compileSdk 34 |
| Yerel kod | `arm64-v8a`, `armeabi-v7a` |
| Etiket | `Sıfırdan Zirveye` |
| İçerik | APK içinde 34 `.gdc` (kaynak 34 `.gd` ile birebir), `project.binary`, sahne remap dosyaları; ayrıca aynı preset ile üretilen `.pck` Linux Godot 4.3'te `--main-pack` ile çalıştırıldı: 0 betik hatası |

Not: `--headless` çalıştırmalarında motorun "dummy" render katmanı `Parameter "m" is null` uyarıları üretir (`servers/rendering/dummy/storage/mesh_storage.h`). Bu, gerçek renderer ile yapılan `xvfb` çalıştırmalarında görülmez (0 hata) ve proje kaynaklı değildir.

**Yapılamayan:** APK'nın gerçek Android cihaz veya emülatörde çalıştırılması. Ortamda `/dev/kvm` yok; KVM'siz emülatör pratik değil. Bu nedenle dokunmatik girdi, ekran oranı ve mobil GPU davranışı cihazda doğrulanmadı. Bunun yerine aynı kod yolu `InputEventScreenTouch/Drag` olaylarıyla masaüstünde test edildi.

## Performans notları

- Hedef: orta segment Android (OpenGL ES 3.0). MSAA kapalı, tek yönlü ışık, 2048 gölge haritası, doku yok.
- Sahne: ~1 salon (duvar/zemin/tavan), sokak, 3 komşu blok, prosedürel ekipman ve müşteriler.
- Ekipman başına 6–14 mesh; müşteri başına ~8 mesh; aynı anda en fazla 8 müşteri.
- APK 48 MB (debug şablonu her iki mimariyi içerir). Release + tek mimari (`arm64-v8a`) ile belirgin küçülür.
- Masaüstünde yazılım OpenGL ile ölçüm anlamlı değil; gerçek FPS ölçümü cihaz gerektirir.

## Bilinen açıklar

- Aşama 3–4 oynanışı yok (araç, sürüş, inşaat, emlak, şehir bölgeleri).
- Ses yok; animasyonlar prosedürel ve basit.
- İşletme açma panelden yapılıyor; şehirde binaya gidip açma henüz yok.
- Kayıt şeması sürüm 1; ileri uyumluluk geçişi yazılmadı (şema değişmediği sürece gerekmez).
