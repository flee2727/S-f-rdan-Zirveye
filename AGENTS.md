# AGENTS.md — Sıfırdan Zirveye

Godot 4.3 (GDScript) 3D iş/yaşam simülasyonu. Tüm arayüz Türkçe. Hedef: Android (`gl_compatibility`),
ileride iOS. Çevrimdışı, otomatik kayıt.

## Komutlar

```bash
# Testler (627 kontrol)
godot --headless --path . res://tests/test_runner.tscn

# Uçtan uca oynanış (2 oyun günü, 12 kontrol)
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
  `BackupSystem`, `Benchmark`.
- `scripts/gameplay/`: `PlayerController`, `CameraRig`, `EquipmentManager`, `Equipment`,
  `CustomerManager`, `Customer`, `PlacementController`, `Vehicle*`, `Traffic*`, `Pedestrian*`.
- `scripts/world/`: `WorldBuilder`, `WorldLayout`, `MeshMerger`, `LightCuller`, `CharacterRig`
  (iskelet + BoneAttachment3D parçaları).
- `scripts/ui/`: `HUD`, `UIRoot`, paneller (`shop`, `settings`, `vehicles`, `business`, `staff`, …).
- `tools/`: doğrulama sahneleri (test/ölçüm/ekran görüntüsü) + `build_android.sh`. `tools/*` ve
  `tests/*` APK'ya **dahil edilmez** (`export_presets.cfg` → `exclude_filter`).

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

## Belgeler

`README.md`, `docs/test-report.md`, `docs/architecture.md`, `docs/ROADMAP.md`,
`docs/performance.md`, `docs/ios.md`, `docs/screenshots/`.
