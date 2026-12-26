# AGENTS.md — Sıfırdan Zirveye

Godot 4.3 (GDScript) 3D iş/yaşam simülasyonu. Tüm arayüz Türkçe. Hedef: Android (`gl_compatibility`),
ileride iOS. Çevrimdışı, otomatik kayıt.

**Varsayılan sahne `scenes/main.tscn` (Aşama 9 birleşik şehir modu).** Oyuncu üçüncü şahıs kamerayla
şehirde yürür, salona girer, müşteriler gelir ve ekipmanlarda çalışır. Yönetim ekranları ayrı sahne
değil, aynı oyunun üzerine açılan kaplamadır: `ui.open_management(tab)` / `ui.close_management()`,
`Yönetim` düğmesi veya `Tab`; kaplama açıkken `ui.is_blocking()` true ve HUD + joystick gizlenir.
`scenes/management.tscn` (Aşama 8 bağımsız yönetim sahnesi + 3D diyorama) test araçları için korunur.

Ekipman verisinin tek doğruluk kaynağı `Gym.installed` (`type`, `pos`, `rot`, `condition`).
3B `EquipmentManager` (`scripts/gameplay/equipment_manager.gd`) `Gym.changed` sinyalini dinler ve
düğümleri yeniden kurar; `Equipment.gym_index` ile ilgili kayda bağlanır. Ayrı bir ekipman listesi
tutmayın — iki liste arasında kopyalama yapılan her yer hata kaynağıdır (Aşama 9'da tam bu yüzden
ekipmanlar dünyada görünmüyordu).

## Komutlar

```bash
# Tüm paketler tek komutla (temiz klonda --import'u kendisi çalıştırır)
./tools/run_tests.sh

# Temiz klonda ilk komut: sınıf önbelleği (yoksa Balance/WorldLayout gibi class_name çözülemez)
godot --headless --path . --import

# Testler (738 kontrol; birleşik şehir + yönetim dahil)
godot --headless --path . res://tests/test_runner.tscn

# Birleşik sahne sonda testi (65 kontrol; şantiye görseli dahil)
godot --headless --path . res://tools/city_probe.tscn

# Yönetim modu uçtan uca sonda (57 kontrol)
godot --headless --path . res://tools/management_probe.tscn

# Aşama 12 sonda testi (112 kontrol; salon kimliği, defter, araç ticareti, müteahhitlik, kayıt)
godot --headless --path . res://tools/trade_probe.tscn

# Şehir/panel/ticaret arayüz sonda testi (87 kontrol; gerçek düğme tıklamaları)
godot --headless --path . res://tools/tycoon_probe.tscn

# Oyun içi ekran görüntüsü (xvfb gerekir; --view: street | gym | gym_inside | gym_busy | management)
xvfb-run -a godot --path . res://tools/screenshot_runner.tscn -- --out=/tmp/kare.png --view=gym_busy --frames=1500

# 60 günlük denge sonda testi (7 kontrol)
godot --headless --path . res://tools/balance_probe.tscn

# Yönetim modu ekran görüntüsü (xvfb gerekir)
xvfb-run -a godot --path . res://tools/mg_shot.tscn -- --out=/tmp/mg.png --frames=120 --demo --tab=piyasa
#   --tab: uyeler | ekipman | piyasa | personel | isletmeler | finans | gorevler

# Uçtan uca oynanış (2 oyun günü, 12 kontrol — eski yürüyüş modu)
godot --headless --path . res://tools/playthrough_probe.tscn

# Platform/ihracat doğrulaması (21 kontrol)
godot --headless --path . res://tools/platform_check.tscn

# Yedekleme + bulut (yerel HTTP sunucusu gerekir: 127.0.0.1:8765)
godot --headless --path . res://tools/backup_probe.tscn

# Performans ölçümü
godot --headless --path . res://tools/perf_probe.tscn

# APK (debug; --release için keystore ortam değişkenleri)
GODOT_BIN=godot ./tools/build_android.sh [--release]
```

`--headless` çalıştırmalarında "dummy" render katmanı `Parameter "m" is null` uyarıları verir;
bunlar proje kaynaklı değildir. Görsel doğrulama için `xvfb-run` kullanın:

```bash
xvfb-run -a godot --path . res://tools/screenshot_runner.tscn -- --out=/tmp/x.png --view=settings
```

## Mimari özet

- `scripts/autoload/`: `GameState`, `SaveManager`, `Clock`, `Quests`, `Loc`, `Events`, `Balance`,
  `Music`, `Sfx`, `Ambient`, `Construction`, `RealEstate`, `Staff`, `Quality`, `Progress`,
  `BackupSystem`, `Benchmark`, `Empire`, `City`, `Campaign`; **Aşama 8:** `Gym` (kurulu ekipman +
  slotlar + salon kimliği/açık-kapalı/temizlik), `Members` (üyeler, adaylar, aidat, memnuniyet),
  `Market` (fiyat endeksi, depo, alım-satım), `Sim` (gün döngüsü); **Aşama 12:** `Ledger` (kategorili
  işlem defteri), `VehicleTrade` (oto galeri), `Contractor` (müteahhitlik).
- `scripts/ui/management/`: `management_root.gd` (üst çubuk + 10 sekme + menü/yardım) ve
  `mg_panel_base.gd` türevi paneller: `mg_members`, `mg_gym`, `mg_market`, `mg_staff`,
  `mg_business`, `mg_vehicles`, `mg_construction`, `mg_campaign`, `mg_finance`, `mg_quests`.
- `scripts/gameplay/`: `gym_diorama.gd` (3D salon), `PlayerController`, `CameraRig`,
  `EquipmentManager`, `Equipment`, `CustomerManager`, `Customer`, `PlacementController`,
  `Vehicle*`, `Traffic*`, `Pedestrian*` (son ikisi yalnızca eski modda kullanılır).
- `scripts/world/`: `WorldBuilder`, `WorldLayout`, `MeshMerger`, `LightCuller`, `CharacterRig`.
- `scripts/ui/`: `HUD`, `UIRoot`, eski mod panelleri (`shop`, `settings`, `vehicles`, …).
- `tools/`: doğrulama sahneleri (test/ölçüm/ekran görüntüsü) + `build_android.sh`. `tools/*` ve
  `tests/*` APK'ya **dahil edilmez** (`export_presets.cfg` → `exclude_filter`).

## Yönetim modu kuralları (Aşama 8)

- Kayıt anahtarları: `gym`, `members`, `market`, `sim` (`SaveManager.build_payload/apply_payload`).
- `Gym.reset()` başlangıç takımını kurar; `Gym.from_dict()` **doğrudan temizler** (reset çağırmaz,
  yoksa yüklenen kayıt 2 fazla ekipmanla açılır).
- `Gym.install(type)` ekipmanı `Market.stock`'tan düşer; önce `Market.buy()` gerekir.
- `Sim.end_day()` günü bitirir: `Members.settle` → kira → yeni adaylar → defter kaydı →
  `Events.management_day` → 5 günde bir otomatik kayıt.
- `Quests` zinciri `chain_id` taşır (`classic` | `management`); olaylar **tüm** tamamlanmamış
  görevlerde sayılır, `_advance()` sıradaki tamamlanmamış görevi bulur.
- Yeni yönetim paneli eklemek: `mg_panel_base.gd` türet, `refresh()` yaz, `management_root.TAB_LABELS`
  listesine `{"id","title"}` ekle (root paneli `id` ile eşler).
- Ekonomi sabitleri `Balance` içinde: `MEMBER_DAILY_SPEND_RATIO`, `DAILY_RENT`, `RENT_PER_SLOT`,
  `MARKET_*`, `MG_QUESTS`. Denge değişince `management_probe` ve `test_runner` yeniden koşmalı.
- Godot 4.3'te `GDScript` girintisi sekmelidir; `python3 - <<EOF` ile dosya yazarken sekmeler
  bozulabilir — düzenlemeleri dosya düzenleyici aracıyla yapın.

## Aşama 12 kuralları

- Para **sadece** `GameState.earn/spend` üzerinden hareket eder; ikisi de `Ledger`'a kayıt yazar.
  Yeni gelir/gider eklerken `category` (salon | arac | insaat | emlak | personel | pazarlama |
  isletme | genel) ve Türkçe `label` verin — gün sonu dökümü ve Finans paneli bunları grupluyor.
- `Ledger.entries` en fazla `MAX_ENTRIES` (240) kayıt tutar. Sıra bağımlı kod yazmayın:
  `Sim._day_lines()` gün penceresine (`_lines_from_day`) bakar, indekse değil.
- Görev ödülleri aynı işlem içinde kasaya girer; testlerde para farkı yerine `Ledger` tutarlarını
  doğrulayın (`tools/trade_probe.gd` → `_ledger_amount`).
- `Business.unlock("oto_galeri"/"muteahhitlik")` kilidi açar; `VehicleTrade.is_unlocked()` ve
  `Contractor.is_unlocked()` bu işletmeye bakar. Galeri paneli ilan yoksa `refresh_listings()` çağırır.
- Araç ilanları her gün yenilenir → pazarlık edilmiş ama satın alınmamış fiyat o gün geçerlidir.
- `Contractor` gün sonunda ilerler ve kirayı `GameState.earn(..., "insaat")` ile öder; Sim'in
  gün sonu işleyicisi en sonda çalıştığı için bu gelir aynı günün dökümünde görünür.
- Dünya etkileşimi: `main.gd::_open_building_panel()` masaları sekmelere eşler
  (galeri→`arac`, inşaat→`insaat`, emlak→`isletmeler`, resepsiyon→`uyeler`).
- `ConstructionVisuals._refresh_contract_site()` şantiyeyi çizer; `Contractor.changed`,
  `Events.contract_started/completed`, `Events.game_loaded` sinyalleriyle tazelenir.

## Kurallar / tuzaklar

- `Clock` API: `hour_float()`, `time_string()`, `advance(delta)`, `is_open()` — `Clock.hour` yok.
- `SaveManager`: `build_payload()`, `apply_payload(dict)`, `save_game()`, `load_game()`.
- `main.gd` üyeleri: `customer_manager`, `equipment_manager`, `placement`, `player`, `light_culler`
  (`customers` diye bir alan yok).
- Tip çıkarımı: `_main` `Node` olarak tutulduğunda `var x := _main.foo()` hata verir; açık tip yazın.
- Hızlandırılmış test: `Engine.time_scale` 8× güvenli; 20× üstünde müşteri yol noktalarına varamaz.
- Release imzası depoda tutulmaz; demo keystore `/workspace/keys/sifirdan-demo.keystore`
  (parola `demo123456`) yalnızca yerel derleme içindir.
- Android emülatörü yok (`/dev/kvm` yok) → cihaz testi yapılamaz; dokunmatik kod yolu
  `InputEventScreenTouch/Drag` ile masaüstünde test edilir.
- Ortam sıfırlandığında Android derleme zinciri kaybolur. Gerekli üç şey: (1) şablonlar
  `~/.local/share/godot/export_templates/4.3.stable/` (`/workspace/tools/templates.tpz` → `unzip`,
  içindeki `templates/` klasörünü bir üst dizine taşı), (2) editör ayarlarında `android_sdk_path`
  (`/workspace/tools/android-sdk`) ve `java_sdk_path` (`/usr/lib/jvm/java-2*-openjdk-amd64`),
  (3) `~/.android/debug.keystore` — `export_presets.cfg` mutlak yol bekler. JDK 21 ile derleme
  doğrulandı (Godot 4.3 JDK 17 istese de apksigner zinciri 21'de çalışıyor).

- Aşama 11: `Empire` autoload net değeri türetir (kasa + `RealEstate.portfolio_value()`
  + işletme maliyetleri + `Gym.installed` ekipman fiyatları + tamamlanan inşaat + garaj araçları).
  Unvan eşikleri `Balance.RANKS`; kayıtta yalnız `empire.best_rank` tutulur.
- Panel bloğu eklerken `str_replace` ile tab girintisi kaybolabilir; yeni blokları
  `python3` + `"\t"` sabitiyle yazıp `sed -n '..' | cat -A` ile doğrula.
- APK üretimi: `GODOT_BIN=... BUILD_TOOLS=... KEYSTORE_PATH=... KEYSTORE_ALIAS=... KEYSTORE_PASSWORD=... ./tools/build_android.sh --release`
  (betik keystore alanlarını geçici yazar, sonra `export_presets.cfg`'yi geri kopyalar).

## Belgeler

`README.md`, `docs/test-report.md`, `docs/architecture.md`, `docs/ROADMAP.md`,
`docs/performance.md`, `docs/ios.md`, `docs/screenshots/`.
