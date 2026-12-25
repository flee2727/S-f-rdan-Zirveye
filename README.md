# Sıfırdan Zirveye

Küçük bir spor salonundan şehir ölçeğinde bir iş imparatorluğuna uzanan, üçüncü şahıs, gerçek 3D, çevrimdışı ve Türkçe bir iş/yaşam simülasyonu.

- Motor: **Godot 4.3** (`gl_compatibility` / OpenGL uyumluluk oluşturucusu)
- Hedef: **Android öncelikli**, mimari iOS'a taşınabilir (Godot tek kod tabanıyla iOS dışa aktarımı destekler)
- Dil: tüm arayüz ve içerik **Türkçe**
- Çevrimdışı: ağ erişimi yok, kayıt cihazda JSON olarak tutulur

Bu depo Aşama 1–6'yı ve Aşama 7'nin ilk dilimini çalışır durumda içerir: oynanabilir salon prototipi, bakım/personel/işletme açma, araç alım satımı ve sürüş, şehir bölgeleri + inşaat + emlak + NPC trafiği, ayrıca görsel kalite yükseltmesi (ACES tonlama, sis, glow, prosedürel dokular, gün içi ışık) ile bağlılık sistemleri (seviye/XP, günlük hedef, müşteri serisi). Yol haritası: `docs/ROADMAP.md`.

## Aşama 7'de eklenenler (bu sürüm)

| Sistem | Ne yapar |
| --- | --- |
| Ortam sesi | `Ambient` autoload: sokak uğultusu + rüzgâr katmanı kodla üretilir, gündüz/gece ses düzeyi saate göre değişir, Ayarlar → Ortam sesi, kayıtta saklanır |
| Derleme betiği | `tools/build_android.sh`: debug ve (isteğe bağlı) release APK üretir, imza ve hizalama doğrulamasını kendisi yapar |
| Release APK | 45,7 MB, demo anahtarla imzalı, `arm64-v8a` + `armeabi-v7a`; anahtar depoda tutulmaz |
| Ayarlar düzeni | Panel kaydırılabilir, tüm düğmeler görünür |
| Oynanış duman testi | `tools/playthrough_probe.tscn`: gerçek sahne, 2 oyun günü hızlandırılmış oynanış, 12 kontrol (müşteri, gelir, görev, kayıt/geri yükleme) |

## Aşama 6'da eklenenler

| Sistem | Ne yapar |
| --- | --- |
| İskelet karakterler | `HumanoidRig` (`Skeleton3D`, 11 kemik): oyuncu, müşteri ve yayalar kemik hiyerarşisiyle yürür/antrenman yapar (vertex skinning yok, parçalar kemiklere bağlı) |
| Ses efektleri | `Sfx` autoload: tıklama, satın alma, seviye, kapı, adım, hata sesleri kodla sentezlenir; Ayarlar → Ses efektleri, kayıtta saklanır |
| Mesh birleştirme | `MeshMerger`: statik geometri malzemeye göre birleşir, sahne mesh sayısı 912 → 516–533 |
| Performans ölçümü | HUD FPS + çizim çağrısı + nesne sayısı; Ayarlar → Performans testi (6 sn, p50/p95, `user://benchmark.json`) |
| Yedekleme | `Backup`: sürümlü yerel yedekler (son 5) + HTTP uç noktasına bulut yükleme/indirme; Ayarlar → Yedek al / Buluta yükle |
| iOS hazırlığı | iOS dışa aktarma ön ayarı, `tools/platform_check` (21 kontrol), Linux'ta Xcode projesi üretimi doğrulandı; `.ipa` için macOS gerekir → `docs/ios.md` |

## Aşama 5'te eklenenler

| Sistem | Ne yapar |
| --- | --- |
| Ortam | ACES tonlama, yükseklik/mesafe sisi, glow, doygunluk-kontrast ayarı, saat bazlı güneş rengi ve enerjisi |
| Dokular | Kodla üretilen asfalt, beton, karo ve dama dokuları (harici dosya yok); mesh önbelleği ile bellek tasarrufu |
| Cephe | Neon şerit, posterler, giriş saksıları, süpürgelik; komşu binalarda vitrin + tente; sokak lambaları |
| İlerleme | XP/seviye (ödüllü), günlük hedef (müşteri/gelir/ekipman), müşteri serisi bonusu, hepsi kayda dahil |
| Performans | `LightCuller` uzak ışıkları kapatır (26 → 7 ışık), mesh önbelleği, Ayarlar → Grafik kalitesi (Düşük/Orta/Yüksek) |
| Ses | Prosedürel ortam müziği (16 sn döngü, Am-F-C-G), Ayarlar → Müzik aç/kapat, kayıtta saklanır |
| Arayüz | Seviye + XP çubuğu, günlük hedef çubuğu, seri göstergesi, müşteri üstünde antrenman ilerleme çubuğu |
| Trafik | 5 NPC araç, iki şerit, kırmızı ışıkta bekleme, öndeki araç/oyuncu aracına göre yavaşlama |
| İç mekân | Tezgâh, raflar, halı, sandalye, bitki, saat/tablo, binaya özel eşyalar ve iki nokta aydınlatma |
| İnşaat | Proje bitince dünyada görünür değişim: garaj kapıları, salon genişletme kütlesi, yenilenen vitrin |

| Ekran | Dosya |
| --- | --- |
| Salon cephesi ve sokak | `docs/screenshots/spawn.png` |
| Salon içi | `docs/screenshots/interior.png` |
| Ekipman yerleştirme | `docs/screenshots/placement.png` |
| Mağaza | `docs/screenshots/shop.png` |
| Salon yönetimi (bakım + personel) | `docs/screenshots/salon.png` |
| İşletmeler | `docs/screenshots/businesses.png` |
| Araç galerisi | `docs/screenshots/vehicles.png` |
| Sürüş | `docs/screenshots/driving.png` |
| Ayarlar (kalite, ses, yedek, performans testi) | `docs/screenshots/settings.png` |
| Sokak görünümü | `docs/screenshots/street.png` |

## Neden Godot 4.3?

| Ölçüt | Değerlendirme |
| --- | --- |
| Gerçek 3D | Godot'nun 3D sahne/çarpışma/fizik sistemi hazır; mobilde `gl_compatibility` oluşturucusu düşük donanımda çalışır |
| Android dışa aktarma | Tek komutla imzalı APK üretimi; bu depoda fiilen doğrulandı (bkz. `docs/test-report.md`) |
| Lisans/maliyet | MIT, ücretsiz, kullanım başına ödeme yok; ticari dağıtım serbest |
| Ekip/bakım | Sahne + GDScript, veri odaklı denge dosyası; yeni içerik eklemek kod yazmadan mümkün |
| iOS yolu | iOS ön ayarı hazır, Xcode projesi üretimi doğrulandı (`docs/ios.md`); `.ipa` için macOS + Xcode + imzalama gerekir |
| Alternatifler | Unity (lisans/gelir eşiği ve kurulum ağırlığı), Unreal (mobil için ağır), Godot en hafif ve en şeffaf seçenek |

Doğrulanan ortam: Debian 13 (headless), Godot 4.3.stable, Android SDK 34 + build-tools 34.0.0, JDK 17, `xvfb` ile yazılım tabanlı görsel doğrulama. Ortamda `/dev/kvm` bulunmadığı için Android emülatörü çalıştırılamadı; APK gerçek cihazda test edilmedi.

## Hızlı başlangıç (masaüstü)

```bash
# Godot 4.3 ikili dosyası gerekir (https://godotengine.org/download/linux/)
godot --path . 
# veya doğrudan sahne:
godot --path . res://scenes/main.tscn
```

Klavye: `W A S D` / oklar hareket, `Shift` koş, fare sol tuşu + sürükle kamera, `E` araca bin/in, `Esc` panel kapatma.

Sürüş: araçtayken joystick ileri/geri gaz-fren, sağa/sola direksiyon; kamera aracın arkasına yumuşakça hizalanır. `E` veya ekrandaki **İn** düğmesiyle inilir.

## Android APK derleme

Gereksinimler:

1. Godot 4.3 **dışa aktarma şablonları** (`~/.local/share/godot/export_templates/4.3.stable/`)
2. Android SDK (build-tools 34.0.0, platform 34) ve JDK 17
3. Bir debug keystore (`~/.android/debug.keystore`)

```bash
# 1) Debug keystore (yoksa)
keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android \
  -keystore ~/.android/debug.keystore -storepass android -dname "CN=Android Debug,O=Android,C=US" \
  -validity 9999 -deststoretype pkcs12

# 2) Dışa aktarma
godot --headless --path . --export-debug "Android" dist/sifirdan-zirveye.apk

# 3) Doğrulama
$ANDROID_HOME/build-tools/34.0.0/apksigner verify --verbose dist/sifirdan-zirveye.apk
$ANDROID_HOME/build-tools/34.0.0/aapt dump badging dist/sifirdan-zirveye.apk | head -5
```

Bu ortamda üretilen APK'lar:

| Dosya | Tür | Boyut | İmza |
| --- | --- | --- | --- |
| `dist/sifirdan-zirveye.apk` | debug | 48.322.386 bayt | `CN=Android Debug` |
| `dist/sifirdan-zirveye-release.apk` | release | 45.692.801 bayt | `CN=Sifirdan Zirveye Demo` (demo anahtar, depo dışında) |

Her ikisi de `arm64-v8a` + `armeabi-v7a`, minSdk 21, targetSdk 34, paket `com.sifirdanzirveye.game`, sürüm 0.1.0; `apksigner verify` ve `zipalign -c` kontrolleri geçer. Tek komutla yeniden üretim: `./tools/build_android.sh` (release için `--release` ve keystore ortam değişkenleri).

Sürüm (release) derlemesi için `export_presets.cfg` içindeki `keystore/release*` alanlarını kendi anahtarınızla doldurun; **anahtar parolasını depoya koymayın**.

### Telefona kurma

```bash
# USB hata ayıklama açıkken
adb install -r dist/sifirdan-zirveye.apk          # debug
adb install -r dist/sifirdan-zirveye-release.apk  # release (demo anahtar)
```

APK dosyasını telefona kopyalayıp dosya yöneticisinden de kurabilirsiniz; Android
"bilinmeyen kaynaklara izin ver" onayı ister. Gereksinim: Android 5.0 (API 21) ve üstü,
arm64 veya armv7 işlemci.

Yerel ağda paylaşmak için: `cd dist && python3 -m http.server 8080` → `http://<bilgisayar-ip>:8080/sifirdan-zirveye.apk`.

## Oynanış döngüsü

1. Salonun önünde doğarsın; joystick ile kapıdan içeri girersin (görev: **İlk Adım**).
2. Müşteriler sokaktan gelir, boş ekipmanı kullanır, süre bitince ödeme yapar (**İlk Müşteri**).
3. **Mağaza**'dan ekipman alırsın; ekranın ortasındaki hayalet modeli joystick ile gezdirip **Onayla** ile yerleştirirsin. Duvar, kapı koridoru, resepsiyon ve dolu alanlar kırmızı gösterilir (**Büyüme**).
4. **Salon** panelinde ekipman durumunu görür, ücretle onarırsın; antrenör ve temizlik görevlisi işe alırsın (**Bakım Zamanı**, **İlk Personel**).
5. **İşletmeler** panelinde itibar ve para koşullarını sağlayınca galeri, inşaat firması ve emlak ofisi açarsın; her gün pasif gelir işler (**Şehre Açıl**).
6. **Araçlar** panelinden ya da şehirdeki **atölye/garaj** binasındaki masadan araç alırsın; salonun önündeki park alanında belirir. Yaklaşıp **Bin** ile sürersin, **İn** ile inersin. Sürerken vites, hız, yakıt ve hasar göstergesi görünür; kırmızı ışıkta geçmek ve hız limitini aşmak ceza keser, yayaya çarpmak ceza ve hasar verir. Yakıt biterse araç durur; benzinlikte veya panelden doldurursun.
7. Şehir dört bölgeye ayrılmıştır (sanayi, merkez, çarşı, konut). Yol boyunca yürür ya da sürersin; **proje ofisi**, **atölye**, **galeri** ve **emlak ofisi** binalarına kapılarından girip masalarındaki **Masa: …** düğmesiyle ilgili paneli açarsın.
8. **İnşaat** panelinde salon genişletme (gelir +%5, kapasite +2), garaj (6 kapalı park yeri + tamir/yakıt servisi) ve vitrin yenileme (itibar) projelerini başlatırsın; projeler gün geçtikçe ilerler.
9. **Emlak** panelinde dükkân, daire, ofis ve depo alıp satarsın; her gün kira geliri işler.
10. Oyun her 20 saniyede ve uygulama arka plana alındığında otomatik kaydeder; açılışta kayıt varsa devam eder.

## Ekonomi ve sistemler (Aşama 1–4)

- Para: başlangıç ₺2.500; müşteri ödemesi ekipman geliri × bakım durumu × personel bonusu.
- Bakım: her antrenman ekipmanı yıpratır (`WEAR_PER_USE = 1.6`). Durum < %35 geliri %30 düşürür, ≤ 5 puan arıza sayılır ve ekipman müşteri almaz. Onarım ücreti eksik puana göre hesaplanır.
- Personel: antrenör (+%15 gelir, yarı yıpranma), temizlik görevlisi (günde +8 puan onarım, müşteri başına +0.2 itibar). Günlük maaşlar gün başında düşülür; ödenemezse personel ayrılır.
- İşletmeler: galeri (₺4.000, ₺260/gün, 8 itibar), inşaat (₺12.000, ₺720/gün, 20 itibar), emlak (₺25.000, ₺1.500/gün, 35 itibar).
- Görev zinciri: 7 görev; her biri para ödülü verir ve sıradaki görevi açar.
- Gün döngüsü: 240 saniye = 1 gün, 08:00–20:00 arası açık; kapanışta yeni müşteri gelmez.
- Araçlar: şehir hatchback (₺4.500, 47 km/s), teslimat vanı (₺9.000, 38 km/s), spor coupe (₺22.000, 68 km/s). Satışta fiyatın %60–70'i geri döner. Araç konumu, sahiplik, yakıt ve hasar kayda dahildir.
- Şehir ve bölgeler: sanayi (batı), merkez (salon), çarşı (doğu), konut (uzak doğu). Bölge adı HUD'da gösterilir; bina içindeyken bina adı yazar.
- Girilebilir binalar: proje ofisi (inşaat paneli), atölye/garaj (araç paneli + servis), galeri (işletme paneli), emlak ofisi (emlak paneli). Kapı boşlukları gerçek boşluktur; oyuncu içeri yürüyebilir.
- İnşaat: salon genişletme (₺8.000, 2 gün, gelir +%5, müşteri kapasitesi +2), garaj (₺14.000, 3 gün, +6 kapalı park yeri ve tamir/yakıt servisi), vitrin yenileme (₺5.000, 2 gün, +6 itibar). Aynı anda tek proje yürür; iptal edilirse ücretin yarısı iade edilir.
- Emlak: dükkân (₺12.000, ₺130/gün, en fazla 4), daire (₺30.000, ₺320/gün, 3), ofis (₺65.000, ₺700/gün, 2), depo (₺18.000, ₺180/gün, 3). Satışta alış fiyatının %80'i döner.
- Trafik: 2 trafik ışığı (kırmızıda geçiş cezası ₺250), hız limiti 50 km/s (2 saniye aşımda ₺150), yayaya çarpma ₺400 + araç hasarı + itibar kaybı. Cezalar 6 saniyelik soğuma ile sınırlanır.
- Araç derinliği: depo 100 birim, tüketim hıza bağlı (≈0.05 birim/saniye temel), yakıt ₺8/birim; hasar çarpışmalarda oluşur, %30 üzeri hasarda hız ve tork düşer, tamir ₺12/puan. Motor sesi prosedürel sinüs + gürültüdür (harici ses dosyası yok).
- Müşteri yoğunluğu: kapasite = 3 + ekipman kapasitesi + inşaat bonusu + itibar/25 (en fazla 12). Bekleme süresi sabırsızlıkla sınırlıdır; sabrı taşan müşteri itibar kaybettirir. Müşteriler birbirini iter (kalabalık ayrışması) ve en yakın boş ekipmana yönlendirilir.

Tüm sayısal değerler `scripts/core/balance.gd` içindedir; dengeyi kod değiştirmeden ayarlayabilirsiniz.

## Mimari

```
scenes/            main.tscn (tek giriş sahnesi)
scripts/
  autoload/        Events, Loc, GameState, SaveManager, Quests, Clock, Staff, Business,
                   Construction, RealEstate
  core/            Balance (ekonomi verisi), WorldLayout (dünya ölçüleri, yollar, binalar)
  gameplay/        equipment, equipment_manager, placement_controller, placement_validator,
                   customer, customer_manager, vehicle, vehicle_manager, traffic_system,
                   pedestrian, pedestrian_manager, service_zone
  player/          player, camera_rig
  world/           world_builder (salon, sokak, cephe), city_builder (şehir, binalar, tabelalar),
                   traffic_light, interior_decorator (bina içleri), construction_visuals (inşaat görselleri)
  ui/              ui_theme, hud, virtual_joystick, shop_panel, salon_panel, business_panel,
                   vehicle_panel, construction_panel, real_estate_panel, quest_panel,
                   settings_panel, placement_bar, ui_root
tools/             screenshot_runner (görsel doğrulama), perf_probe (performans), backup_probe (yedekleme), platform_check (Android/iOS hazırlık), playthrough_probe (uçtan uca oynanış), build_android.sh (APK derleme + doğrulama)
tests/             test_runner (otomatik test paketi)
```

Ayrıntılı modül sorumlulukları ve genişletme rehberi: `docs/architecture.md`. Ölçülen performans değerleri: `docs/performance.md`.

## Testler

```bash
godot --headless --path . res://tests/test_runner.tscn
```

Sonuç: **627 kontrol, 0 hata** (Aşama 1–7). Ayrıntılar ve kapsam: `docs/test-report.md`.

Görsel doğrulama (yazılım tabanlı OpenGL, `xvfb`):

```bash
xvfb-run -a godot --path . res://tools/screenshot_runner.tscn -- --out=/tmp/spawn.png --view=spawn
# view: spawn | interior | street | placement | placement_clear | shop | salon | businesses | vehicles | driving | quests
```

## Geçici (placeholder) varlıklar

- Tüm 3D modeller kodla üretilir (kutular, silindirler, materyaller). Dışarıdan hazır model/kaplama kullanılmaz.
- Ses: motor, müzik ve 6 arayüz/ortam efekti kodla sentezlenir (harici ses dosyası yok); sürekli ortam katmanı ve gerçek cihazda dinleme doğrulaması yoktur.
- Karakter animasyonu basit prosedürel salınımdır; iskelet animasyonu yoktur.
- Simge ve açılış görselleri proje içinde üretilmiştir (`assets/`).

## Bilinen sınırlamalar

- Android cihaz/emülatörde çalıştırma doğrulanmadı (ortamda KVM yok); APK imza/manifest hizalaması ve paket içeriği doğrulandı, paket PCK'sı masaüstü Godot ile hatasız açıldı.
- Şehir tek bir cadde şeridi üzerinde 4 bölgeye yayılır; NPC araç akışı (5 araç, iki şerit) ve yayalar vardır, ancak yol ağı tek cadde ve kavşak yoktur.
- Bina içleri tek oda + masa düzeyindedir; dekorasyon prosedürel olarak üretilir (tezgâh, raf, bitki, tablo), ayrı sahne geçişi yoktur (kapıdan yürüyerek girilir).
- İnşaat projeleri tamamlandığında dünyada görsel değişiklik üretir (garaj kapıları, salon genişletme kütlesi, yenilenen vitrin); inşa süreci boyunca iskele/şantiye animasyonu yoktur.
- Araç fiziği arcade'dir: vites otomatiktir (manuel vites yok), süspansiyon/drift modeli yoktur; hasar görsel deformasyon değil performans kaybıdır.
- Personel tek tek yönetilmez (antrenör/temizlik görevlisi ikili); bakım onarımı panelden yapılır, çalışan NPC animasyonu yoktur.
- Kayıt sürümü 2'dir; sürüm 1 kayıtları okunurken eksik alanlar varsayılanla doldurulur.
- Müzik prosedüreldir ve gerçek cihazda dinlenerek doğrulanmadı; yalnızca akışın geçerliliği ve oynatıcı durumu test edildi.
- Grafik kalitesi üç ön ayarla (Düşük/Orta/Yüksek) sınırlıdır: gölge mesafesi, sis ve glow değişir; gölge çözünürlüğü ve doku kalitesi ayrı ayarlanmaz. Gerçek cihazda FPS ölçülmedi (`docs/performance.md`).
- Mobil dokunmatik sürüş ve joystick fiziksel cihazda denenmedi; girişler otomasyon testleriyle doğrulandı.

## Kaynak kod ölçeği

Sayım: `git ls-files -co --exclude-standard` ile izlenen + izlenmeyen dosyalar, `wc -l` ile satır sayısı. Üretilen/dışa aktarılan dosyalar (`.godot/`, `dist/`, `.import`), ikili varlıklar (`assets/*.png`) ve üçüncü taraf bağımlılıklar (Godot motoru, Android SDK) hariç tutulur.

| Kapsam | Dosya | Satır |
| --- | --- | --- |
| `scripts/` (44 `.gd`) | 44 | 6.491 |
| `tests/` | 2 | 899 |
| `scenes/` | 1 | 6 |
| `tools/` | 2 | 93 |
| Kök (`project.godot`, `export_presets.cfg`) | 2 | 159 |
| **Toplam kaynak** | **51** | **7.648** |
| Belgeler (`README.md`, `docs/*.md`, kod değil) | 4 | 509 |

`af6a1f5` commit'inde (Aşama 1–3) kaynak 41 dosya / 5.142 satırdı; Aşama 4 ile +10 dosya, +2.506 satır eklendi. GitHub `main` dalı (`d390a11`) aynı ağacı içerir: 51 dosya / 7.648 satır.

## Depo ve arşiv

Kaynak kod iki yerde kalıcıdır:

| Konum | İçerik |
| --- | --- |
| GitHub: `https://github.com/flee2727/S-f-rdan-Zirveye` (`main`) | Tüm geçmiş (Aşama 1–4), 51 kaynak dosya / 7.648 satır |
| Çalışma kopyası: `/workspace/project` (`master`) | Aynı ağaç, `origin` bu depoya bağlı |

```bash
git clone https://github.com/flee2727/S-f-rdan-Zirveye.git
cd S-f-rdan-Zirveye
godot --headless --path . res://tests/test_runner.tscn      # 627 kontrol
godot --headless --path . res://tools/playthrough_probe.tscn  # 12 kontrol, 2 oyun günü
godot --path .                                            # oyunu aç
```

Taşınabilir arşivler (`dist/`, depoya işlenmez):

```bash
# tüm git geçmişi tek dosyada
git clone dist/sifirdan-zirveye.bundle sifirdan-zirveye
# veya sadece kaynak ağacı
tar -xzf dist/sifirdan-zirveye-source.tar.gz -C sifirdan-zirveye
```

## Lisanslar

- Proje kodu: MIT (`LICENSE`).
- Godot Engine: MIT (https://godotengine.org/license).
- Prosedürel olarak üretilen görseller/simgeler: CC0 (kamu malı).
- Üçüncü taraf varlık yoktur; hiçbir tescilli model, ses veya yazı tipi paketlenmemiştir.

## Yol haritası

Tamamlanan Aşama 1–4, planlanan Aşama 5 ve teknik borç listesi: `docs/ROADMAP.md`.
