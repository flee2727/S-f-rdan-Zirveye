# AGENTS.md — Sıfırdan Zirveye

Godot 4.3 (GDScript) 3D iş/yaşam simülasyonu. Tüm arayüz Türkçe. Hedef: Android (`gl_compatibility`),
ileride iOS. Çevrimdışı, otomatik kayıt.

**Varsayılan sahne `scenes/management.tscn` (Aşama 8 yönetim modu).** Ekranda insan karakteri yok:
sol panelde kodla üretilen 3D salon diyoraması (`scripts/gameplay/gym_diorama.gd`), sağda 7 sekmeli
panel (`scripts/ui/management/`). `scenes/main.tscn` (Aşama 1–7 üçüncü şahıs yürüyüş modu) yalnızca
geliştirici referansıdır, oyun içinden açılmaz.

## Komutlar

```bash
# Testler (657 kontrol; yönetim modu dahil)
godot --headless --path . res://tests/test_runner.tscn

# Yönetim modu uçtan uca sonda (49 kontrol)
godot --headless --path . res://tools/management_probe.tscn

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
  `BackupSystem`, `Benchmark`; **Aşama 8:** `Gym` (kurulu ekipman + slotlar), `Members` (üyeler,
  adaylar, aidat, memnuniyet), `Market` (fiyat endeksi, depo, alım-satım), `Sim` (gün döngüsü, defter).
- `scripts/ui/management/`: `management_root.gd` (üst çubuk + sekmeler + menü/yardım) ve
  `mg_panel_base.gd` türevi 7 panel: `mg_members`, `mg_gym`, `mg_market`, `mg_staff`,
  `mg_business`, `mg_finance`, `mg_quests`.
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
