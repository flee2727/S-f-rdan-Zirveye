# Sıfırdan Zirveye 2.0

Godot 4.3 ile geliştirilen, dikey ekranlı, Türkçe ve çevrimdışı işletme simülasyonu. Türkiye haritasından şehir seç, bir spor salonuyla başla ve şirketler grubunu büyüt. Ekonomik işlemlerde yalnızca kurgusal oyun parası kullanılır.

`scenes/mobile.tscn` ana sahnedir. Özet, Salon, Piyasa ve Holding ekranları 2B arayüzü oluşturur. Gün yalnızca oyuncu ilerlettiğinde kapanır. Kayıt sürümü 4, önceki kayıtları okuyabilir. V3 kayıt ilk açılışta şehir ve işletme verilerini koruyarak mobil arayüze taşınır.

```bash
godot --headless --path . --import
godot --path .
bash tools/run_tests.sh
GODOT_BIN=godot bash tools/build_android.sh
```

## Tarayıcıda çalıştırma

```bash
npm ci
npm run dev
```

ProjectAAL için GitHub'da `main` dalını ve deponun kök dizinini seç. Vite, kökteki `index.html` giriş sayfasını kullanır. `npm start` aynı geliştirme sunucusunu açar. `npm run build` çıktıyı `dist/web/` dizinine hazırlar.

Hazır oyun dosyaları `public/game/` içindedir. Tarayıcı WebAssembly ve WebGL 2 desteklemelidir. Önizleme için Godot kurulumu gerekmez. GDScript veya Godot sahnelerini değiştirdiğinde Godot 4.3 ve Web dışa aktarma şablonları ile `npm run export:web` komutunu çalıştır. Yerel Godot oyunu `npm run start:godot` ile açılır. `npm test` mobil testleri, `npm run test:all` bütün test paketlerini çalıştırır.

Android dışa aktarımı için Godot 4.3 şablonları, Android SDK ve JDK yollarını Godot editör ayarlarında tanımla. Debug imzası yerel Android debug anahtarını kullanır. Önceden yüklenmiş APK’ya güncelleme için aynı imza anahtarı gerekir.

Aşağıdaki Aşama 1–12 bölümleri önceki 3B sürümün geliştirme geçmişidir. O sahneler geriye dönük testler için depoda bulunur.

## Aşama 12 — Salon kimliği, araç ticareti, müteahhitlik ve işlem defteri

| Sistem | Ne yapar |
| --- | --- |
| Salon kimliği | `Gym.gym_name` / `rename_gym()`: salona ad verilir, ad kayda yazılır ve dünya tabelasında görünür; `is_open` ile salon kapatılıp açılır (kapalıyken müşteri gelmez, üye geliri işlemez), `cleanliness` her gün düşer, `Gym.clean()` para karşılığı temizler (`Balance.CLEAN_COST_PER_POINT`) |
| İşlem defteri (`Ledger`) | Her gelir/gider kategori + etiket + gün ile kaydedilir (`salon`, `arac`, `insaat`, `emlak`, `personel`, `pazarlama`, `isletme`, …). Gün sonu dökümü ve Finans panelindeki sektör kârı bu defterden üretilir; kayıtta saklanır (en fazla 240 kayıt) |
| Araç ticareti (`VehicleTrade`) | 14 model (`Balance.CAR_MODELS`, Türkçe adlar), yıl/kilometre/hasar ile ilan üretimi; **ekspertiz** gizli arızaları açar, **pazarlıkta** teklif → ret / karşı teklif / kabul akışı (3 deneme), galeriye alınan araç **bakım** ve **satış** ile kâr/zarar üretir; 4. seviyede ikinci el pazarı büyür |
| Müteahhitlik (`Contractor`) | Arsa alımı (Çeşme, Sanayi, Sahil, Merkez), proje seçimi (küçük apartman → rezidans), günlük inşaat ilerlemesi, teslim sonrası daireleri **satma** veya **kiraya verme** (günlük kira gün sonunda kasaya girer) |
| Dünyada şantiye | `ConstructionVisuals` şantiyeyi `WorldLayout.CONSTRUCTION_SITE` üzerinde kurar: iskelet + yükselen bina gövdesi + aşama tabelası ("ŞANTİYE · Küçük Apartman / Yapı · 6/12 gün") ve bitişte "BİNA TAMAMLANDI" |
| Dünya etkileşimi | Galeri masası → **Araç** sekmesi, inşaat masası → **İnşaat** sekmesi, emlak masası → **İşletme** sekmesi, resepsiyon → **Üyeler** sekmesi (hepsi tek yönetim kaplamasında) |
| Arayüz | Yönetim kaplaması 10 sekme: Üyeler, Ekipman, Piyasa, Personel, İşletme, **Araç**, **İnşaat**, Kampanya, Finans, Görev. Üyeler sekmesinde "Salonunu Yönet" kartı (ad, aç/kapat, temizlik); Finans sekmesinde "Sektör Kâr" ve "İşlem Geçmişi" kartları |
| Görev zinciri | `Balance.MG_QUESTS` yeniden yazıldı: salon adı → salonu aç → ilk üye → ilk gün → ekipman → personel → ₺50.000 kasa → oto galeri → ilk araç → ilk araç satışı → müteahhitlik → arsa → ilk bina → ilk daire → on üye → şehre açıl (emlak ofisi) |

| Ekran | Dosya |
| --- | --- |
| Oto galeri paneli (stok, envanter değeri, satış kârı) | `docs/screenshots/management_vehicles.png` |
| Müteahhitlik paneli (yatırım, şantiye aşaması, ilerleme) | `docs/screenshots/management_construction.png` |
| Dünyada şantiye (vinç, iskelet, yükselen gövde, aşama tabelası) | `docs/screenshots/world_construction_site.png` |

## Aşama 11 — İmparatorluk sıralaması (net değer ve unvan)

| Sistem | Ne yapar |
| --- | --- |
| Net değer | `Empire` autoload kasa + mülk + işletme + ekipman + inşaat + araç değerini toplar (`Empire.net_worth()`, kalem dökümü `breakdown()`) |
| Unvanlar | `Balance.RANKS`: Mahalle Salonu (0) → Semt Salonu (₺60.000) → Şehir Salonu (₺150.000) → Zincir Sahibi (₺400.000) → Müteahhit (₺900.000) → Zirve (₺2.000.000) |
| Bildirim | Unvan yükselince bildirim çıkar (`toast_rank_up`); ulaşılan en iyi unvan kayda yazılır (`empire` anahtarı) |
| Arayüz | Yönetim başlığında **Unvan** sütunu; **Finans** sekmesinin en üstünde "Kariyer ve Unvan" kartı (net değer kalemleri, sonraki unvan, kalan tutar, ilerleme çubuğu) |

## Aşama 10 — Müteahhit/işletme simülasyonu dönüşümü

| Sistem | Ne yapar |
| --- | --- |
| Şehir seçimi | `city_system.gd` (autoload) 10 şehir tanımlar (İstanbul, Ankara, İzmir, Bursa, Antalya, Konya, Adana, Gaziantep, Samsun, Trabzon) ve `rent_mult` / `demand_mult` / `wage_mult` / `start_money` çarpanlarını tüm ekonomiye uygular. Harita `city_select.gd` içindeki `TurkeyMap` sınıfında kodla çizilir (dokunmatik seçim, harici görsel yok) |
| Kampanyalar | `campaign_system.gd`: 4 pazarlama kampanyası para karşılığı başlatılır, gün geçtikçe etkisi azalır; aday akışı ve üye harcamasını çarpar, kayıtla birlikte saklanır |
| Çok lokasyonlu büyüme | Galeri, inşaat ve emlak işletmeleri büyük para eşikleriyle açılır; her biri günlük pasif gelir üretir (`business_system.gd`, `real_estate.gd`) |
| Panel düzeni | Yönetim kaplaması Aşama 10'da 8 sekmeydi; Aşama 12 ile **Araç** ve **İnşaat** eklenip 10 sekmeye çıktı (bkz. yukarıdaki Aşama 12 tablosu). Sağ taraf `GridContainer` ile 1152 piksel genişliğe sığacak biçimde yerleştirildi; dünya modunda `İnşaat`/`Emlak`/`Galeri` düğmeleri yönetim kaplamasını ilgili sekmeyle açar |
| Kayıt | Şehir, kampanya ve emlak durumu aynı JSON kaydına yazılır (`save_version` 3); dünya moduna geçişte kayıt korunur |


## Aşama 9 — Birleşik şehir + yönetim (varsayılan)

| Sistem | Ne yapar |
| --- | --- |
| Tek sahne | `scenes/main.tscn` açılış sahnesi; şehir, salon içi, personel NPC'leri, müşteriler ve arayüz aynı dünyada |
| Yönetim kaplaması | `Yönetim` düğmesi / `Tab` tuşu 7 sekmeli paneli (Üyeler, Ekipman, Piyasa, Personel, İşletme, Finans, Görev) sahnenin üzerine açar; `Kapat` veya `Esc` ile döner, kaplama açıkken oyuncu girdisi kilitlenir |
| Tek veri kaynağı | Ekipman artık yalnız `Gym.installed` içinde tutulur (`type`, `pos`, `rot`, `condition`); 3B `EquipmentManager` bu listeyi izler, her değişiklikte düğümleri yeniden kurar |
| Satın alma → yerleştirme | Piyasadan alınan ekipman depoya girer, "Kur" ile ya da dünyada serbestçe konumlandırılarak yerleştirilir; `Gym.install(type, pos, rot)` konum verilmezse çakışmasız yer bulur |
| Bakım görünürlüğü | Bakım durumu %60'ın altına düşen ekipmanın üstünde dünyada `Bakım %NN` / `ARIZALI` etiketi belirir |
| Personel NPC'leri | İşe alınan antrenör/temizlik görevlisi salonda gerçek NPC olarak durur, işten çıkarılınca sahneden kalkar |
| Otomatik kayıt | Aynı kayıt dosyası hem şehir hem yönetim durumunu taşır; boş/bozuk kayıtta başlangıç ekipmanı yeniden verilir |

| Ekran | Dosya |
| --- | --- |
| Şehirde yürüyüş (üçüncü şahıs) | `docs/screenshots/game_street.png` |
| Salon içi ve ekipmanlar | `docs/screenshots/game_gym.png` |
| Müşteriler, personel ve HUD | `docs/screenshots/game_customers.png` |
| Yönetim kaplaması (piyasa) | `docs/screenshots/game_management.png` |

## Aşama 8 — Yönetim modu (artık kaplama olarak)

| Sistem | Ne yapar |
| --- | --- |
| Yönetim sahnesi | `scenes/management.tscn` + `scripts/ui/management/`: üst çubuk (gün, kasa, üye, itibar, hız, **Günü Bitir**), sol panelde 3D diyorama, sağda 7 sekme |
| 3D diyorama | `gym_diorama.gd` salonu ve ekipmanları kodla üretir (harici varlık yok): kauçuk zemin + turuncu şeritler, logo duvarı, canlı bilgi panosu (gün / üye / memnuniyet), bakıma göre renk değiştiren ekipmanlar ve etiketleri |
| Üyeler | Adaylar günlük gelir; kayıt aidatı peşin alınır, kapasite ve memnuniyet sınırı vardır, memnuniyet düşerse üye ayrılır |
| Ekipman | 10 ekipman türü, 6 slot; piyasadan alınır, depodan salona kurulur, onarılır veya satılır |
| Piyasa | Fiyat endeksi her gün ±%8 dalgalanır (%65–%155), düşükken alıp yüksekken satma imkânı |
| Personel | 4 personel türü, günlük maaş; gelir, memnuniyet ve itibar etkisi |
| İşletme | Salon genişletme (slot + kapasite), galeri, inşaat ve emlak yatırımları, günlük pasif gelir |
| Finans | 14 günlük gelir/gider/net özeti, günlük net grafiği, son günün kalem dökümü |
| Görev zinciri | 6 adımlı yönetim zinciri (`mg_ilk_uye` → `mg_sehir`), her adım ödüllü; olaylar sıra beklemeden sayılır |
| Otomatik kayıt | Her gün sonunda ve her 5 günde bir `user://savegame.json` (+ `.bak`), açılışta otomatik geri yükleme |

Ekran görüntüleri:

| Ekran | Dosya |
| --- | --- |
| Yönetim modu (üyeler + 3D salon) | `docs/screenshots/management.png` |
| Ekipman piyasası | `docs/screenshots/management_market.png` |
| İşletme ve yatırımlar | `docs/screenshots/management_business.png` |
| Personel | `docs/screenshots/management_staff.png` |
| Görev zinciri | `docs/screenshots/management_quests.png` |


## Aşama 7'de eklenenler (bu sürüm)

| Sistem | Ne yapar |
| --- | --- |
| Ortam sesi | `Ambient` autoload: sokak uğultusu + rüzgâr katmanı kodla üretilir, gündüz/gece ses düzeyi saate göre değişir, Ayarlar → Ortam sesi, kayıtta saklanır |
| Derleme betiği | `tools/build_android.sh`: debug ve (isteğe bağlı) release APK üretir, imza ve hizalama doğrulamasını kendisi yapar |
| Release APK | 45,7 MB, demo anahtarla imzalı, `arm64-v8a` + `armeabi-v7a`; anahtar depoda tutulmaz |
| Ayarlar düzeni | Panel kaydırılabilir, tüm düğmeler görünür |
| Oynanış duman testi | `tools/playthrough_probe.tscn`: gerçek sahne, 2 oyun günü hızlandırılmış oynanış, 12 kontrol (müşteri, gelir, görev, kayıt/geri yükleme) |
| Şehir testi | `tools/city_probe.tscn`: birleşik sahnede 58 kontrol (ekipman satın alma/yerleştirme, satış, personel NPC, müşteri akışı, kaplama, kayıt) |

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
# Temiz klonda ilk komut: sınıf önbelleğini üretir (yoksa `class_name` sabitleri çözülemez)
godot --headless --path . --import
godot --path .                                  # açılış: şehir seçimi
godot --path . res://scenes/management.tscn     # doğrudan yönetim paneli (test/kısayol)
godot --path . res://scenes/main.tscn           # doğrudan 3B şehir modu
```

Oyun tamamen fare/dokunmatik ile oynanır: haritada şehir seçimi, sekmeler, `+`/`-` düğmeleri, **Günü Bitir**; klavye kısayolları (`Tab`, `Esc`) isteğe bağlıdır.

Üçüncü şahıs modunda (yalnızca geliştirici): `W A S D` / oklar hareket, `Shift` koş, fare sol tuşu + sürükle kamera, `E` araca bin/in, `Esc` panel kapatma.

Sürüş: araçtayken joystick ileri/geri gaz-fren, sağa/sola direksiyon; kamera aracın arkasına yumuşakça hizalanır. `E` veya ekrandaki **İn** düğmesiyle inilir.

Test paketlerinin tamamı tek komutla (ilk çalıştırmada `--import` gerekirse kendisi yapar):

```bash
GODOT_BIN=godot ./tools/run_tests.sh          # 9 paket: 1.099 kontrol + performans ölçümü
```

## Android APK derleme

Gereksinimler:

1. Godot 4.3 **dışa aktarma şablonları** (`~/.local/share/godot/export_templates/4.3.stable/`)
2. Android SDK (build-tools 34.0.0, platform 34) ve JDK (17 veya üstü)
3. Bir debug keystore (`~/.android/debug.keystore`)

Sıfırdan ortam kurulumu (bu depodaki hazır arşivlerle):

```bash
# 1) JDK + unzip
sudo apt-get update && sudo apt-get install -y --no-install-recommends openjdk-21-jdk-headless unzip

# 2) Dışa aktarma şablonları (depoda /workspace/tools/templates.tpz varsa)
TPL="$HOME/.local/share/godot/export_templates/4.3.stable"
mkdir -p "$TPL" && unzip -q -o /workspace/tools/templates.tpz -d "$TPL" && mv "$TPL/templates/"* "$TPL/" && rmdir "$TPL/templates"

# 3) SDK yollarını Godot editör ayarlarına yaz
#    ~/.config/godot/editor_settings-4.3.tres içinde:
#    export/android/android_sdk_path = "/workspace/tools/android-sdk"
#    export/android/java_sdk_path   = "/usr/lib/jvm/java-21-openjdk-amd64"

# 4) Debug keystore ($HOME/.android/debug.keystore — export_presets.cfg bu yolu bekler)
keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android \
  -keystore "$HOME/.android/debug.keystore" -storepass android \
  -dname "CN=Android Debug,O=Android,C=US" -validity 9999 -deststoretype pkcs12
```

`export_presets.cfg` içindeki `keystore/debug` **mutlak yol** taşır; başka bir makinede derlerken bu satırı
kendi keystore yolunuzla değiştirin.

```bash
# 1) Dışa aktarma
godot --headless --path . --export-debug "Android" dist/sifirdan-zirveye.apk

# 2) Doğrulama
$ANDROID_HOME/build-tools/34.0.0/apksigner verify --verbose dist/sifirdan-zirveye.apk
$ANDROID_HOME/build-tools/34.0.0/aapt dump badging dist/sifirdan-zirveye.apk | head -5
```

Bu ortamda üretilen APK'lar:

| Dosya | Tür | Boyut | İmza |
| --- | --- | --- | --- |
| `dist/sifirdan-zirveye.apk` | debug | 48.449.228 bayt | `CN=Android Debug` (yeniden üretilen debug anahtarı) |
| `dist/sifirdan-zirveye-release.apk` | release | 45.819.643 bayt | `CN=Sifirdan Zirveye Demo` (demo anahtar, depo dışında) |

Release APK sha256: `1a0f0f84f426ac19cd3f1fa69306cc0c3bc34baadc43350a3e9a7a338c0db30b`.
Debug APK sha256: `0f620d6baf040f61d6d331b3540a9f6b84548941ee5e2f55bd6e259d7ad32528`.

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

Bu oturumda yayınlanan indirme bağlantısı (sunucu kapanınca erişilemez; kalıcı kaynak GitHub'dır):

- `https://work-2-qdakpitlapvgdrnt.prod-runtime.all-hands.dev/sifirdan-zirveye-release.apk`
- `https://work-2-qdakpitlapvgdrnt.prod-runtime.all-hands.dev/sifirdan-zirveye.apk` (debug)

## Oynanış döngüsü (birleşik şehir modu, varsayılan)

0. **Şehir seç**: Türkiye haritasından bir şehir seç: 10 şehir var (İstanbul ₺12.000, Ankara ₺11.000, İzmir, Bursa, Antalya, Konya, Adana, Gaziantep, Samsun, Trabzon). Kirası yüksek şehirde talep de yüksektir. `Devam Et` varsa kayıttan sürer.
1. **Gün 1, 08:00**: seçtiğin şehrin başlangıç sermayesiyle açılır, salonda bench ve dambıl rafı kuruludur. Ekranın sol altındaki joystick ile yürü, parmağını boş alanda sürükleyerek kamerayı döndür.
2. Salonun kapısından içeri gir: müşteriler sokaktan gelir, boş ekipmana yürür, üstlerindeki çubuk dolunca ödeme yapar ve ayrılır. Kasa ve itibar artar.
3. İlk görev **İlk Müşteri**'dir (bir müşterinin antrenmanı bitirmesi, ödül ₺300); görev paneli sağ üstte.
4. **Yönetim** düğmesi (veya `Tab`) 8 sekmeli paneli açar: Üyeler, Ekipman, Piyasa, Personel, İşletme, Kampanya, Finans, Görev. `Kapat` ile oyuna dön.
5. **Piyasa** → *Al*: ekipman depoya girer. **Ekipman** → *Kur*: ekipman salonda çakışmasız bir yere yerleşir ve dünyada görünür. İstersen `Ekipman → Yerleştir` ile serbest konumlandırma moduna geç.
6. Bakımı %60'ın altına düşen ekipmanın üstünde `Bakım %NN`, arızalıda `ARIZALI` yazar; **Ekipman** sekmesinden onar ya da temizlik görevlisi işe al.
7. **Personel** → antrenör/temizlikçi işe al: salonda gerçek NPC olarak görünür, gelir/memnuniyet bonusu verir, günlük maaş ister.
8. **Kampanya** sekmesinden indirim haftası, sosyal medya reklamı, ücretsiz deneme günleri veya büyük açılış kampanyası başlat: bedeli peşin düşer, aday akışı ve üye harcaması artar, gün geçtikçe etkisi azalır.
9. **İşletme** sekmesinden galeri/inşaat/emlak yatırımlarını aç, inşaat projelerini başlat ve emlak portföyü topla; hepsi günlük pasif gelir yazar.
10. Oyun her 30 saniyede ve her gün kapanışında `user://savegame.json` dosyasına otomatik kaydeder; uygulamayı kapatıp açtığında kaldığın yerden devam eder (çevrimdışı, ağ yok).

## Oynanış döngüsü (yönetim modu)

1. **Gün 1**: kasa ₺2.500, 2 ekipman kurulu (bench, dambıl rafı), 3 aday üye bekliyor. İlk görev: **İlk Üye** (bir adayı kaydet).
2. **Üyeler** sekmesinden adayları kaydet: aidat peşin kasaya girer, üye kapasiteyi doldurur. Aday kartında plan (aylık / 3 aylık / yıllık) ve aidat yazar.
3. **Piyasa** sekmesinden ekipman al (fiyatlar her gün ±%8 dalgalanır, ucuza alıp pahalıya satabilirsin); **Ekipman** sekmesinde depodan salona kur; boş slot kalmadıysa **İşletme** → *Alan Aç* ile slot artır.
4. **Personel** sekmesinden antrenör/temizlikçi işe al: gelir ve memnuniyet bonusu verir, her gün maaş ister.
5. Her gün sonunda otomatik hesaplaşma: üye harcaması + aidat gelirleri − kira − maaşlar. **Günü Bitir** ile günü kapat ya da 1×/2×/4× hızla akışı izle.
6. **Finans** sekmesinde 14 günlük net grafiği ve son günün kalem dökümü; **Görev** sekmesinde 6 adımlı zincir (son adım: şehre açılmak).
7. **İşletme** sekmesinden galeri, inşaat ve emlak yatırımlarını aç: her biri günlük pasif gelir ve itibar getirir (Aşama 9'da ayrı mekânlar olarak gezilebilir hale gelecek).
8. **Araç** sekmesinden oto galeriyi aç (₺25.000): gelen ilanları incele, ekspertiz yaptır, pazarlık et, aracı al, bakımını yap ve kârla sat. Araç stoğu ve satış fiyatı kayda yazılır.
9. **İnşaat** sekmesinden müteahhitlik ofisini aç (₺25.000): arsa al, proje seç, günler geçtikçe şantiyedeki bina yükselir; teslim sonrası daireleri sat ya da kiraya ver (günlük kira gün sonunda kasaya girer).
10. Oyun her gün sonunda ve her 5 günde bir otomatik kaydeder; uygulama açılışında kayıt varsa devam eder. **Menü → Yeni Oyun** sıfırlar (onay ister).

## Ekonomi (yönetim modu)

- Aidat: taban aylık ₺900 (panelden 400–2.600 arası değiştirilebilir); plan çarpanları aylık 1.0, 3 aylık 0.9, yıllık 0.75. Aidat kayıt/yenileme anında peşin alınır.
- Üye günlük harcaması (PT, kafe, dolap): aylık ücret / 30 × 1.0; ekipman kalitesi ve personel bonusuyla çarpılır.
- Gider: kira ₺40 + slot başına ₺8; personel maaşı (antrenör ₺70, temizlik ₺45, resepsiyon ₺55, yönetici ₺120); işletme açılış bedelleri.
- Memnuniyet: ekipman kalitesi, personel ve doluluk etkiler; %60 altında üye ayrılma riski artar. Yenileme olasılığı memnuniyet/100.
- Piyasa: endeks %65–%155 arasında; satışta alış fiyatının %62'si döner, bu yüzden al-sat ancak endeks farkıyla kâr eder.
- Ölçülen denge (`tools/balance_probe`, 60 gün, "her adayı kaydet + en ucuz ekipmanı al" politikası): kasa ₺2.500 → **₺183.750**, 29 üye, 10 ekipman, 10 slot, toplam net ₺181.250, memnuniyet %66. Ekonomi prototip için **cömerttir** (yıllık aidat peşin ₺8.213); zorlaştırmak için `MEMBER_DAILY_SPEND_RATIO`, `DAILY_RENT`, `RENT_PER_SLOT`, plan çarpanları ve `MG_QUESTS` ödülleri ayarlanır.

## Eski üçüncü şahıs modu (Aşama 1–4, `scenes/main.tscn`)

Aşağıdaki sistemler korunur ve test edilir, ancak oyun içinden açılmaz; geliştirici referansı ve gelecek aşamaların altyapısıdır.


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
scenes/            management.tscn (varsayılan: yönetim modu), main.tscn (eski üçüncü şahıs modu)
scripts/
  autoload/        Events, Loc, GameState, SaveManager, Quests, Clock, Staff, Business,
                   Construction, RealEstate, Quality, Progress, BackupSystem, Benchmark,
                   Gym (kurulu ekipman + salon kimliği), Members (üyeler), Market (piyasa),
                   Sim (gün döngüsü), Ledger (işlem defteri), VehicleTrade (oto galeri),
                   Contractor (müteahhitlik), Empire (net değer/unvan), City, Campaign
  ui/management/   management_root (üst çubuk + 10 sekme), mg_panel_base, mg_members, mg_gym,
                   mg_market, mg_staff, mg_business, mg_vehicles, mg_construction,
                   mg_campaign, mg_finance, mg_quests
  gameplay/        gym_diorama (3D salon); eski mod: equipment, customer, vehicle, traffic, pedestrian
  core/            Balance (ekonomi verisi), WorldLayout (dünya ölçüleri, yollar, binalar)
  player/          player, camera_rig (eski mod)
  world/           world_builder, city_builder, traffic_light, interior_decorator, construction_visuals
  ui/              hud, virtual_joystick, shop/salon/business/vehicle/construction/emlak/quest/settings panelleri
tools/             mg_shot (yönetim ekran görüntüsü + perf), management_probe (yönetim uçtan uca),
                   balance_probe (60 günlük denge), screenshot_runner, perf_probe, backup_probe,
                   platform_check, playthrough_probe, build_android.sh
tests/             test_runner (690 kontrol)
```

Ayrıntılı modül sorumlulukları ve genişletme rehberi: `docs/architecture.md`. Ölçülen performans değerleri: `docs/performance.md`.

## Testler

```bash
godot --headless --path . res://tests/test_runner.tscn          # 738 kontrol (birim + sahne)
godot --headless --path . res://tools/trade_probe.tscn           # 112 kontrol (salon kimliği, defter, araç ticareti, müteahhitlik, kayıt)
godot --headless --path . res://tools/tycoon_probe.tscn          # 87 kontrol (şehir, panel düğmeleri, kampanya, unvan, araç/inşaat sekmeleri, kayıt)
godot --headless --path . res://tools/city_probe.tscn            # 65 kontrol (şehir ekonomisi, müşteri akışı, şantiye görseli)
godot --headless --path . res://tools/management_probe.tscn       # 57 kontrol (yönetim modu uçtan uca)
godot --headless --path . res://tools/platform_check.tscn         # 21 kontrol (Android/platform)
godot --headless --path . res://tools/playthrough_probe.tscn      # 12 kontrol (3B oynanış + kayıt)
godot --headless --path . res://tools/balance_probe.tscn          # 7 kontrol (60 günlük denge)
godot --headless --path . res://tools/backup_probe.tscn           # yedekleme/kurtarma
godot --headless --path . res://tools/perf_probe.tscn             # kare süresi / düğüm-mesh sayımı
```

Sonuç (bu sürüm): **1.099 kontrol, 0 hata** (`test_runner` 738, `trade_probe` 112, `tycoon_probe` 87, `city_probe` 65, `management_probe` 57, `platform_check` 21, `playthrough_probe` 12, `balance_probe` 7) + `backup_probe` BACKUP_OK. `perf_probe`: 1186 düğüm / 563 mesh / 26 ışık (7 aktif), ortalama kare 6,96 ms, 143 FPS (headless CPU, `gl_compatibility`). Ayrıntılar ve kapsam: `docs/test-report.md`.

Görsel doğrulama (yazılım tabanlı OpenGL, `xvfb`):

```bash
xvfb-run -a godot --path . res://tools/screenshot_runner.tscn -- --out=/tmp/spawn.png --view=spawn
# view: spawn | interior | street | placement | placement_clear | shop | salon | businesses | vehicles | driving | quests

xvfb-run -a godot --path . res://tools/mg_shot.tscn -- --out=/tmp/mg.png --frames=120
# --demo (örnek oyun durumu) --tab=uyeler|ekipman|piyasa|personel|isletmeler|arac|insaat|kampanya|finans|gorevler
```

## Geçici (placeholder) varlıklar

- Tüm 3D modeller kodla üretilir (kutular, silindirler, materyaller). Dışarıdan hazır model/kaplama kullanılmaz.
- Ses: motor, müzik ve 6 arayüz/ortam efekti kodla sentezlenir (harici ses dosyası yok); sürekli ortam katmanı ve gerçek cihazda dinleme doğrulaması yoktur.
- Karakter animasyonu basit prosedürel salınımdır; iskelet animasyonu yoktur.
- Simge ve açılış görselleri proje içinde üretilmiştir (`assets/`).

## Bilinen sınırlamalar

- **Yönetim modunda insan karakteri yoktur** (ürün kararı): salon diyoraması yalnızca mekân ve ekipmanı gösterir, üye/müşteri avatarları çizilmez. Üye varlığı sayı ve panellerle temsil edilir.
- 3D diyorama kodla üretilen kutu/silindir geometrisidir (placeholder); harici model, kaplama veya animasyon yoktur.
- Aşama 1–7 üçüncü şahıs modu (`scenes/main.tscn`) korunur ama oyun içinden açılmaz; yalnızca komut satırından çalıştırılır.
- Android cihaz/emülatörde çalıştırma doğrulanmadı (ortamda KVM yok); APK imza/manifest hizalaması ve paket içeriği doğrulandı, paket PCK'sı masaüstü Godot ile hatasız açıldı.
- Şehir tek bir cadde şeridi üzerinde 4 bölgeye yayılır; NPC araç akışı (5 araç, iki şerit) ve yayalar vardır, ancak yol ağı tek cadde ve kavşak yoktur.
- Bina içleri tek oda + masa düzeyindedir; dekorasyon prosedürel olarak üretilir (tezgâh, raf, bitki, tablo), ayrı sahne geçişi yoktur (kapıdan yürüyerek girilir).
- İnşaat projeleri tamamlandığında dünyada görsel değişiklik üretir (garaj kapıları, salon genişletme kütlesi, yenilenen vitrin); inşa süreci boyunca iskele/şantiye animasyonu yoktur.
- Araç fiziği arcade'dir: vites otomatiktir (manuel vites yok), süspansiyon/drift modeli yoktur; hasar görsel deformasyon değil performans kaybıdır.
- Personel tek tek yönetilmez (antrenör/temizlik görevlisi ikili); bakım onarımı panelden yapılır, çalışan NPC animasyonu yoktur.
- Kayıt sürümü 3'tür; eski sürüm kayıtları okunurken eksik alanlar varsayılanla doldurulur (şehir seçilmemişse seçim ekranına dönülür).
- Şehir haritası stilize bir Türkiye çizimidir (kodla çizilen vektör harita); gerçek coğrafi sınır/il detayı yoktur.
- Aynı anda tek salon yönetilir: şehir seçimi yeni oyunun konumunu belirler, ikinci bir şehirde şube açma henüz yoktur.
- Kampanya etkisi günlük doğrusal azalır; kampanya görselleri/reklam sahneleri yoktur.
- Unvan eşikleri statiktir ve yalnız net değere bakar; itibar/üye sayısı unvanı etkilemez, unvanın oyun mekaniğine (indirim, kredi, yeni bölge) etkisi henüz yoktur.
- İnşaat projeleri gün sayar ve dünyada görsel değişiklik üretir; şantiye animasyonu, işçi NPC'si ve maliyet aşımı/gecikme olayı yoktur.
- Müzik prosedüreldir ve gerçek cihazda dinlenerek doğrulanmadı; yalnızca akışın geçerliliği ve oynatıcı durumu test edildi.
- Grafik kalitesi üç ön ayarla (Düşük/Orta/Yüksek) sınırlıdır: gölge mesafesi, sis ve glow değişir; gölge çözünürlüğü ve doku kalitesi ayrı ayarlanmaz. Gerçek cihazda FPS ölçülmedi (`docs/performance.md`).
- Mobil dokunmatik sürüş ve joystick fiziksel cihazda denenmedi; girişler otomasyon testleriyle doğrulandı.

## Kaynak kod ölçeği

Sayım: `git ls-files -co --exclude-standard` ile izlenen + izlenmeyen dosyalar, `wc -l` ile satır sayısı. Üretilen/dışa aktarılan dosyalar (`.godot/`, `dist/`, `.import`), ikili varlıklar (`assets/*.png`) ve üçüncü taraf bağımlılıklar (Godot motoru, Android SDK) hariç tutulur.

| Kapsam | Dosya | Satır |
| --- | --- | --- |
| `scripts/` (`.gd`) | 72 | 10.491 |
| `tests/` | 2 | 1.380 |
| `tools/` | 17 | 859 |
| `scenes/` | 2 | 18 |
| Kök (`project.godot`, `export_presets.cfg`, betikler) | 6 | — |
| **Toplam kaynak** | **~99** | **~12.750** |
| Belgeler (`README.md`, `docs/*.md`) | 5 | 731 |

Aşama 7 sonunda kaynak 51 dosya / 7.648 satırdı; Aşama 8 (yönetim modu) ile yaklaşık +48 dosya, +5.100 satır eklendi.

## Depo ve arşiv

Kaynak kod iki yerde kalıcıdır:

| Konum | İçerik |
| --- | --- |
| GitHub: `https://github.com/flee2727/S-f-rdan-Zirveye` (`main`) | Tüm geçmiş (Aşama 1–4), 51 kaynak dosya / 7.648 satır |
| Çalışma kopyası: `/workspace/project` (`master`) | Aynı ağaç, `origin` bu depoya bağlı |

```bash
git clone https://github.com/flee2727/S-f-rdan-Zirveye.git
cd S-f-rdan-Zirveye
godot --headless --path . res://tests/test_runner.tscn      # 738 kontrol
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

Tamamlanan Aşama 1–12, planlanan sonraki adımlar ve teknik borç listesi: `docs/ROADMAP.md`.
