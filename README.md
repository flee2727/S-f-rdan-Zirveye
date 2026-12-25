# Sıfırdan Zirveye

Küçük bir spor salonundan şehir ölçeğinde bir iş imparatorluğuna uzanan, üçüncü şahıs, gerçek 3D, çevrimdışı ve Türkçe bir iş/yaşam simülasyonu.

- Motor: **Godot 4.3** (`gl_compatibility` / OpenGL uyumluluk oluşturucusu)
- Hedef: **Android öncelikli**, mimari iOS'a taşınabilir (Godot tek kod tabanıyla iOS dışa aktarımı destekler)
- Dil: tüm arayüz ve içerik **Türkçe**
- Çevrimdışı: ağ erişimi yok, kayıt cihazda JSON olarak tutulur

Bu depo, Aşama 1 (oynanabilir prototip), Aşama 2 (bakım, personel, işletme açma) ve Aşama 3'ün ilk dilimi (araç alım satımı ve sürüş) çalışan çekirdeğini içerir. Aşama 4 (inşaat, emlak, şehir bölgeleri) tasarlanmış ancak **henüz uygulanmamıştır**; ayrıntılar `docs/ROADMAP.md` içinde.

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

## Neden Godot 4.3?

| Ölçüt | Değerlendirme |
| --- | --- |
| Gerçek 3D | Godot'nun 3D sahne/çarpışma/fizik sistemi hazır; mobilde `gl_compatibility` oluşturucusu düşük donanımda çalışır |
| Android dışa aktarma | Tek komutla imzalı APK üretimi; bu depoda fiilen doğrulandı (bkz. `docs/test-report.md`) |
| Lisans/maliyet | MIT, ücretsiz, kullanım başına ödeme yok; ticari dağıtım serbest |
| Ekip/bakım | Sahne + GDScript, veri odaklı denge dosyası; yeni içerik eklemek kod yazmadan mümkün |
| iOS yolu | Aynı proje iOS dışa aktarma şablonuyla derlenebilir; platforma özel kod yok |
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

Bu ortamda üretilen APK: `dist/sifirdan-zirveye.apk` (~48 MB, debug imzalı, `arm64-v8a` + `armeabi-v7a`, minSdk 21, targetSdk 34). Paket adı `com.sifirdanzirveye.game`.

Sürüm (release) derlemesi için `export_presets.cfg` içindeki `keystore/release*` alanlarını kendi anahtarınızla doldurun; **anahtar parolasını depoya koymayın**.

## Oynanış döngüsü

1. Salonun önünde doğarsın; joystick ile kapıdan içeri girersin (görev: **İlk Adım**).
2. Müşteriler sokaktan gelir, boş ekipmanı kullanır, süre bitince ödeme yapar (**İlk Müşteri**).
3. **Mağaza**'dan ekipman alırsın; ekranın ortasındaki hayalet modeli joystick ile gezdirip **Onayla** ile yerleştirirsin. Duvar, kapı koridoru, resepsiyon ve dolu alanlar kırmızı gösterilir (**Büyüme**).
4. **Salon** panelinde ekipman durumunu görür, ücretle onarırsın; antrenör ve temizlik görevlisi işe alırsın (**Bakım Zamanı**, **İlk Personel**).
5. **İşletmeler** panelinde itibar ve para koşullarını sağlayınca galeri, inşaat firması ve emlak ofisi açarsın; her gün pasif gelir işler (**Şehre Açıl**).
6. **Araçlar** panelinden araç alırsın; salonun önündeki park alanında belirir. Yaklaşıp **Bin** ile sürersin, **İn** ile inersin; aracı satarak %60–70'ini geri alırsın.
7. Oyun her 20 saniyede ve uygulama arka plana alındığında otomatik kaydeder; açılışta kayıt varsa devam eder.

## Ekonomi ve sistemler (Aşama 1–3)

- Para: başlangıç ₺2.500; müşteri ödemesi ekipman geliri × bakım durumu × personel bonusu.
- Bakım: her antrenman ekipmanı yıpratır (`WEAR_PER_USE = 1.6`). Durum < %35 geliri %30 düşürür, ≤ 5 puan arıza sayılır ve ekipman müşteri almaz. Onarım ücreti eksik puana göre hesaplanır.
- Personel: antrenör (+%15 gelir, yarı yıpranma), temizlik görevlisi (günde +8 puan onarım, müşteri başına +0.2 itibar). Günlük maaşlar gün başında düşülür; ödenemezse personel ayrılır.
- İşletmeler: galeri (₺4.000, ₺260/gün, 8 itibar), inşaat (₺12.000, ₺720/gün, 20 itibar), emlak (₺25.000, ₺1.500/gün, 35 itibar).
- Görev zinciri: 7 görev; her biri para ödülü verir ve sıradaki görevi açar.
- Gün döngüsü: 240 saniye = 1 gün, 08:00–20:00 arası açık; kapanışta yeni müşteri gelmez.
- Araçlar: şehir hatchback (₺4.500, 47 km/s), teslimat vanı (₺9.000, 38 km/s), spor coupe (₺22.000, 68 km/s). Satışta fiyatın %60–70'i geri döner. Araç konumu ve sahiplik kayda dahildir.

Tüm sayısal değerler `scripts/core/balance.gd` içindedir; dengeyi kod değiştirmeden ayarlayabilirsiniz.

## Mimari

```
scenes/            main.tscn (tek giriş sahnesi)
scripts/
  autoload/        Events, Loc, GameState, SaveManager, Quests, Clock, Staff, Business
  core/            Balance (ekonomi verisi), WorldLayout (dünya ölçüleri/yollar)
  gameplay/        equipment, equipment_manager, placement_controller, placement_validator,
                   customer, customer_manager, vehicle, vehicle_manager
  player/          player, camera_rig
  world/           world_builder (prosedürel salon, sokak, binalar, tabela)
  ui/              ui_theme, hud, virtual_joystick, shop_panel, salon_panel, business_panel,
                   vehicle_panel, quest_panel, settings_panel, placement_bar, ui_root
tools/             screenshot_runner (görsel doğrulama aracı)
tests/             test_runner (otomatik test paketi)
```

Ayrıntılı modül sorumlulukları ve genişletme rehberi: `docs/architecture.md`.

## Testler

```bash
godot --headless --path . res://tests/test_runner.tscn
```

Sonuç: **272 kontrol, 0 hata** (Aşama 1–3). Ayrıntılar ve kapsam: `docs/test-report.md`.

Görsel doğrulama (yazılım tabanlı OpenGL, `xvfb`):

```bash
xvfb-run -a godot --path . res://tools/screenshot_runner.tscn -- --out=/tmp/spawn.png --view=spawn
# view: spawn | interior | street | placement | placement_clear | shop | salon | businesses | vehicles | driving | quests
```

## Geçici (placeholder) varlıklar

- Tüm 3D modeller kodla üretilir (kutular, silindirler, materyaller). Dışarıdan hazır model/kaplama kullanılmaz.
- Ses ve müzik yoktur.
- Karakter animasyonu basit prosedürel salınımdır; iskelet animasyonu yoktur.
- Simge ve açılış görselleri proje içinde üretilmiştir (`assets/`).

## Bilinen sınırlamalar

- Android cihaz/emülatörde çalıştırma doğrulanmadı (ortamda KVM yok); APK imza/manifest hizalaması ve paket içeriği doğrulandı, paket PCK'sı masaüstü Godot ile hatasız açıldı.
- Şehirde ayrı bölgeler (çarşı, sanayi, konut) ve bina içlerine girme henüz yok; sokak tek bir blok.
- İnşaat ve emlak oynanışı yok; bu işletmeler şu an yalnızca pasif gelir üretir.
- Araç fiziği arcade'dir: vites, yakıt, hasar, trafik kuralları ve yayalar için çarpışma tepkisi yoktur.
- İşletme açma panelden yapılır; gelecekte şehirde ilgili binaya gidilerek yapılacak.
- Kayıt sürümü 1'dir; ileride alan eklenirse `SaveManager.SAVE_VERSION` ve geçiş kodu gerekir.
- Düşük/uç cihazlarda gölge ve çizim yükü ayarlanabilir; şu an tek yönlü ışık, 2048 gölge haritası, MSAA kapalı.
- Araç sürüşü masaüstünde klavye/joystick ile test edildi; mobil dokunmatik sürüş cihazda denenmedi.

## Depo ve arşiv

Kaynak kod bu çalışma alanındaki git deposunda (`/workspace/project`, dal `master`) tam geçmişiyle kayıtlıdır. Uzak depo **henüz bağlı değil**: bu oturumdaki GitHub kimliği yeni depo oluşturma yetkisine sahip değil (`POST /user/repos` → 403 `Resource not accessible by integration`). Depoyu yayınlamak için:

```bash
cd /workspace/project
gh repo create sifirdan-zirveye --private --source . --remote origin --push
# ya da elle:
git remote add origin https://github.com/<kullanici>/sifirdan-zirveye.git
git push -u origin master
```

Taşınabilir arşivler (uzak depo açılmadan da kullanılabilir):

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

Aşama 4 (inşaat, emlak, şehir bölgeleri) için tasarım notları ve modül arayüzleri: `docs/ROADMAP.md`.
