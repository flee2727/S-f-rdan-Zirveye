# Mimari

## Genel bakış

Proje, giriş sahnesi `scenes/city_select.tscn` (şehir seçimi → `management.tscn` veya `main.tscn`) ve veri odaklı autoload'lardan oluşur. Sahne düzeyindeki sistemler (dünya, oyuncu, müşteriler, yerleştirme, arayüz) birbirini doğrudan çağırmak yerine `Events` sinyal veriyolunu kullanır. Böylece Aşama 3+ modülleri (araçlar, inşaat, emlak, şehir) mevcut kodu değiştirmeden eklenebilir.

```
main.gd
 ├─ world_builder      → salon, sokak, komşu binalar, tabela, ışık
 ├─ player + camera_rig → hareket, çarpışma, dokunmatik kamera
 ├─ equipment_manager  → ekipman listesi, satın alma, yerleştirme, kayıt
 ├─ customer_manager   → müşteri üretimi, ekipman ataması
 ├─ vehicle_manager    → araç satın alma/satma, park alanı, kayıt
 ├─ placement_controller → hayalet model, ızgara, doğrulama
 └─ ui_root            → HUD, joystick, paneller, bildirimler
```

## Autoload'lar

| Autoload | Sorumluluk | Kayıt anahtarı |
| --- | --- | --- |
| `Events` | Sinyal veriyolu (para, itibar, müşteri, görev, gün, panel istekleri) | — |
| `Loc` | Türkçe metinler; eksik anahtar `!!anahtar!!` olarak görünür | — |
| `GameState` | Para, itibar, istatistikler, açık işletmeler, bekleyen ekipman | `game` |
| `Quests` | Görev zinciri ilerlemesi ve ödülleri | `quests` |
| `Clock` | Gün/saat, açık-kapalı durumu, otomatik gün ilerlemesi | `clock` |
| `Staff` | İşe alınan personel, maaşlar, gelir/yıpranma/itibar etkileri | `staff` |
| `Business` | İşletme açma koşulları, günlük pasif gelir | `game.unlocked_businesses` |
| `City` | Seçili şehir, kira/talep/maaş çarpanları, başlangıç sermayesi | `city` |
| `Campaign` | Süreli pazarlama kampanyaları, talep/harcama çarpanları, günlük azalma | `campaign` |
| `Construction` | İnşaat projeleri, süre, tamamlanma | `construction` |
| `RealEstate` | Emlak portföyü, pasif kira | `real_estate` |
| `Empire` | Net değer (kasa + varlıklar) ve unvan sıralaması | `empire` |
| `Gym` / `Members` / `Market` / `Sim` | Salon slotları, üyeler, piyasa endeksi, gün sonu hesaplaşması | `gym`, `members`, `market`, `sim` |
| `SaveManager` | JSON kayıt, yedek dosya, otomatik kayıt, dünya anlık görüntüsü | kök |
| `Quality` | Düşük/Orta/Yüksek grafik ön ayarları (gölge, sis, glow) | `quality` |
| `Music` | Prosedürel döngülü müzik, aç/kapat | `music` |
| `Sfx` | Prosedürel ses efektleri (tıklama, satın alma, seviye, kapı, adım, hata), 8 oynatıcı | `sfx` |
| `Backup` | Sürümlü yerel yedekler + HTTP uç noktasına yükleme/indirme | — (kendi dosyaları) |
| `Benchmark` | Saha performans ölçümü (p50/p95/ortalama FPS) | `user://benchmark.json` |
| `Ambient` | Sürekli ortam sesi (sokak uğultusu + rüzgâr), saate göre düzey | `ambient` |

Sahne düğümleri (autoload değil): `EquipmentManager`, `CustomerManager`, `VehicleManager`, `PlacementController`, `WorldBuilder`, `PlayerController`, `CameraRig`, `UIRoot`.

Yardımcı sınıflar: `MeshFactory` (mesh/materyal/doku önbelleği), `MeshMerger` (statik geometri birleştirme),
`HumanoidRig` (iskelet), `WorldLayout`, `PlacementValidator`, `LightCuller`.

`SaveManager`, dünya durumunu sahne tarafından sağlanan `world_snapshot` / `world_restore` çağrılabilirleriyle alır; autoload'lar sahneyi tanımaz.

## Veri odaklı denge

`scripts/core/balance.gd` tek kaynaktır:

- `EQUIPMENT`: ad, açıklama, fiyat, gelir, kullanım süresi, boyut, kapasite, itibar, renkler.
- `STAFF`: işe alma bedeli, günlük maaş, gelir bonusu, yıpranma çarpanı, itibar bonusu, günlük otomatik onarım.
- `BUSINESSES`: açma bedeli, günlük gelir, gereken itibar.
- `VEHICLES`: fiyat, satış oranı, azami hız, hızlanma, geri vites hızı, dönüş hızı, gövde ölçüsü, renk.
- `VEHICLE_PARK_OFFSETS`: salon önündeki park noktaları (en fazla 3 araç).
- `QUESTS`: olay adı, hedef, ödül, başlık/açıklama anahtarları.
- Sabitler: yıpranma, onarım maliyeti, düşük durum eşiği, gün uzunluğu, hızlar.

Yeni içerik eklemek için çoğu durumda yalnızca bu dosya ve `Loc` metinleri düzenlenir.

## Yeni ekipman eklemek

1. `Balance.EQUIPMENT` içine yeni anahtar ve alanları ekle.
2. `Equipment._build_visual()` içinde `match type` dalına prosedürel model ekle (yoksa varsayılan kutu kullanılır).
3. `Equipment.use_spot()` içinde müşterinin duracağı noktayı tanımla.
4. Test: `godot --headless --path . res://tests/test_runner.tscn` (fiyat/gelir/boyut kontrolleri otomatik).

## Yeni personel eklemek

`Balance.STAFF` içine kayıt ekle; `Staff` sistemi bonusları veriden okur. Arayüz `SalonPanel` otomatik listeler.

## Yeni işletme eklemek

`Balance.BUSINESSES` içine kayıt ekle. `BusinessPanel` otomatik listeler; günlük gelir `Events.day_changed` üzerinden işlenir.

## Karakter iskeleti

`HumanoidRig` bir `Skeleton3D`'dir: 11 kemik (kalça, omurga, baş, 2 kemikli kollar ve bacaklar).
Gövde parçaları `BoneAttachment3D` ile kemiklere bağlanır (vertex skinning yok — geçici/placeholder).
API: `build(materials)`, `set_walk(delta, speed)`, `set_idle(delta)`, `set_workout(delta)`.
Yeni karakter eklemek için rig'i oluşturup aynı API'yi çağırmak yeterlidir; `player.gd`, `customer.gd`,
`pedestrian.gd` bu deseni kullanır.

## Yedekleme

`Backup.save_local()` geçerli kaydı `user://backups/save_<zaman>.json` olarak yazar ve son 5 dosyayı tutar.
`Backup.upload(url)` / `Backup.download(url)` HTTP ile tam kaydı taşır; uç nokta
`ProjectSettings["sifirdan/cloud_backup_url"]` ile veya `Backup.set_endpoint()` ile verilir.
Uç nokta tanımlı değilse oyun tamamen çevrimdışı çalışır.

## Kayıt biçimi (sürüm 2)

```json
{
  "version": 1,
  "saved_at": 1735000000,
  "game": { "money": 2500, "reputation": 5.0, "pending_equipment": "", "stats": {...},
            "unlocked_businesses": ["gym"], "garage": ["hatch"] },
  "quests": { "index": 0, "completed": [], "progress": {} },
  "clock": { "day": 1, "day_time": 0.1 },
  "staff": { "hired": [] },
  "world": {
    "player": {"pos": [..], "rot": 3.14, "camera_yaw": 0.0},
    "equipment": [{"type": "treadmill", "pos": [..], "rot": 180.0, "condition": 100.0}],
    "vehicles": [{"type": "hatch", "pos": [..], "rot": 3.14}]
  }
}
```

Araç içindeyken kayıt alınırsa oyuncu konumu araçla aynıdır; geri yüklemede oyuncu aracın 2.4 m yanına taşınır (`_restore_world`).

Kayıt konumu: `user://sifirdan_zirveye_save.json` (yedek: `..._backup.json`). Yazma atomiktir: önce yedek, sonra geçici dosya, sonra yer değiştirme. Bozuk kayıtta yedek denenir, o da bozuksa yeni oyun başlar.

Şema değişirse `SaveManager.SAVE_VERSION` artırılmalı ve `_migrate()` içinde dönüşüm yazılmalıdır.

## Araç sistemi (Aşama 3, uygulandı)

- `Vehicle` (`CharacterBody3D`): arcade fizik; gaz/fren `driver.input_vector.y`, direksiyon `x`. Hız `velocity.dot(forward)` ile takip edilir, dönüş hızla orantılıdır.
- `VehicleManager`: satın alma (para + park yeri kontrolü), satış (iade = fiyat × satış oranı), `snapshot/restore`.
- `PlayerController.enter_vehicle/exit_vehicle`: oyuncu çarpışması kapanır, model gizlenir, kamera hedefi araca geçer (`CameraRig.set_target`).
- `VehiclePanel`: galeri, fiyat, satış değeri, satın alma/satma.
- HUD'da bağlamsal **Bin/İn** düğmesi; `E` tuşu aynı işi yapar.

## Sonraki aşamalar için hazır arayüzler

Mevcut kod, aşağıdaki modüllerin eklenmesine izin verir; bunlar **henüz uygulanmadı**:

- **İnşaat**: `ConstructionSystem`; `WorldLayout` bölge dikdörtgenleri ve `PlacementValidator` yeniden kullanılır.
- **Emlak**: `Business` ile aynı desen (açma bedeli, günlük kira, itibar kapısı).
- **Yakıt/hasar/trafik**: `Vehicle` içine yakıt tüketimi, `VehicleManager` içine tamir; yol tabelaları ve trafik ışığı `Area3D` ile.
- **Şehir bölgeleri**: `WorldLayout` içine bölge sabitleri + `DistrictManager`; kapılar `Area3D` ile `Events.district_entered` sinyali yayar.

## Performans yaklaşımı

- `gl_compatibility` oluşturucu, MSAA kapalı, tek yönlü ışık, 2048 gölge haritası.
- Tüm materyaller `StandardMaterial3D`; dokular 64×64 kodla üretilir (harici dosya yok), `MeshFactory` önbelleği paylaşılır.
- Müşteri sayısı `Balance.MAX_CUSTOMERS` ile sınırlı; müşteri modeli ~8 kutu.
- Ekipman modelleri 6–14 parça; toplam çizim çağrısı salon içinde ~100–150.
- Arayüz tek CanvasLayer; paneller açıldığında oyun girdisi kilitlenir (hareket durur).
- `MeshMerger` statik geometriyi malzemeye göre birleştirir (sahne mesh sayısı 912 → 516–533); script'li
  düğümler, iskelet parçaları ve `no_merge` etiketli düğümler korunur.
- `LightCuller` 26 m'den uzak omni/spot ışıkları kapatır (26 → 7 açık ışık).
- `Benchmark` ile cihazda kare süresi dağılımı ölçülebilir; HUD FPS göstergesi çizim çağrısını da yazar.

## Aşama 8 — Yönetim modu mimarisi

Aşama 8'de varsayılan sahne `scenes/management.tscn` idi; Aşama 9'da açılış sahnesi yeniden
`scenes/main.tscn` oldu ve yönetim paneli bu sahnenin üzerine kaplama olarak açılıyor. Dünya simülasyonu
artık sahne düğümlerinde değil, autoload veri modellerinde tutulur; sahne bu veriyi çizer ve komut verir.
Bu ayrım Aşama 9+ (çalışanlar, araç galerisi, inşaat, emlak, genişleyen şehir) için genişleme noktasıdır.

```
management_root.gd (Control)
 ├─ üst çubuk: gün / kasa / üye / itibar / hız düğmeleri / Günü Bitir
 ├─ sol: SubViewport → gym_diorama.gd (Camera3D + kodla üretilen salon)
 └─ sağ: TabBar + 7 panel (mg_panel_base.gd türevi)
        mg_members · mg_gym · mg_market · mg_staff · mg_business · mg_finance · mg_quests
```

| Autoload | Veri | Kayıt anahtarı | Not |
| --- | --- | --- | --- |
| `Gym` | `installed[]`, `slots_extra` | `gym` | Ekipman listesi; diyorama bu listeyi çizer |
| `Members` | `list[]`, `prospects[]`, `monthly_fee`, `marketing` | `members` | Aidat, memnuniyet, yenileme/ayrılma |
| `Market` | `index{}`, `history{}`, `stock[]` | `market` | Fiyat endeksi, depo |
| `Sim` | `ledger[]`, `speed` | `sim` | Gün döngüsü, defter, otomatik kayıt |

Veri akışı: panel → autoload metodu → `changed` sinyali → `management_root._refresh_all()` → panel
`refresh()`. Gün kapanışı: `Sim.end_day()` → `Clock` günü ilerletir → `Sim._on_day_changed()` →
`Members.settle` + kira + aday üretimi + `Market.update_prices()` + `Gym.daily_wear()` → defter kaydı →
`Events.management_day` → görev zinciri → 5 günde bir `SaveManager.save_game(false)`.

Görev zinciri: `Quests.chain_id` ("classic" | "management"), `Balance.MG_QUESTS` 6 adım. `_handle()`
olayı zincirdeki **tüm** tamamlanmamış görevlerde sayar; `_advance()` `current_index`'i sıradaki
tamamlanmamış göreve taşır. Böylece oyuncu görev sırasını beklemeden ilerleyebilir.

Diorama: tek `Camera3D` (hafif sway), `DirectionalLight3D` (gölge) + `WorldEnvironment` (glow yok,
`gl_compatibility`), ekipmanlar 4 sütunlu ızgarada `_slot_position()` ile yerleştirilir. Bakım düştükçe
gövde rengi kırmızıya kayar; etiketler ad + bakım yüzdesini gösterir; duvar panosu gün/üye/memnuniyet
değerlerini canlı yazar. Tüm geometri `BoxMesh`/`CylinderMesh`/`Label3D` — harici varlık yok.

## Aşama 9 — Birleşik şehir mimarisi

Açılış sahnesi `scenes/main.tscn`. Dünya (şehir, salon içi, müşteriler, personel NPC'leri) ve yönetim
arayüzü aynı sahne ağacında yaşar; yönetim paneli ayrı bir sahne olarak yüklenmez, `_root` altına
kaplama olarak eklenir.

```
main.gd (Node3D)
 ├─ WorldBuilder / city: yol, bina, salon içi, ışıklar, mesh birleştirme
 ├─ player (CharacterBody3D) + camera_rig (CameraRig) + Joystick/HUD (ui_root)
 ├─ customer_manager (CustomerManager → Customer düğümleri)
 ├─ equipment_manager (EquipmentManager → Equipment düğümleri)
 ├─ staff NPC'leri (_sync_staff_npcs, Staff.changed)
 └─ ui_root
      ├─ hud (kasa, gün, görev, seviye, seri, günlük hedef)
      ├─ eylem düğmesi + Yönetim düğmesi (Tab)
      └─ management kaplaması (overlay_mode = true, 7 sekme)
```

Ekipman veri akışı (tek kaynak):

```
mg_market "Al" → Market.buy(type)  → Market.stock
mg_gym "Kur"  → Gym.install(type[, pos, rot])
                     │  (konum yoksa auto_position: rect_free ile çakışmasız nokta)
                     └─ Gym.changed → EquipmentManager._sync()
                                          ├─ yeni kayıt → Equipment.setup + Gym.item_position/rotation
                                          ├─ silinen kayıt → node.queue_free()
                                          └─ kalan kayıt → gym_index güncelle
Gym.sell(i) / Gym.repair(i) / Gym.set_condition(i) → aynı sinyal → 3B görünüm güncellenir
```

- `Equipment.condition` artık `Gym.installed[gym_index]["condition"]` için proxy; ayrı kopya tutulmaz.
- `EquipmentManager.count()` her zaman `Gym.installed.size()` ile eşit olmalı; `city_probe` bunu doğrular.
- Bakım etiketi: `Equipment._process` 0,5 sn'de bir `_refresh_status()` çağırır; %60 altında
  `Bakım %NN`, arızalıda `ARIZALI` yazar. Etiket yalnız düşük durumda görünür (mobilde çizim yükü düşük).
- Kaplama: `ui.open_management(tab)` HUD + joystick'i gizler, `ui.is_blocking()` true olur ve oyuncu
  girdisi kilitlenir; `close_management()` veya panelin `closed` sinyali HUD'u geri getirir ve kayıt yazar.
- Personel NPC: `Staff.changed` → `main._sync_staff_npcs()`; işe alınan her personel için salonda
  `StaffNPC` düğümü, işten çıkarılınca `queue_free()`.
- Oynanamaz durum koruması: yükleme sonrası `Gym.installed` boşsa başlangıç seti yeniden kurulur
  (`_start_session()`), aksi hâlde salon ekipmansız ve gelirsiz kalır.

Genişleme noktaları: yeni işletme → `Business` + `Balance.BUSINESSES` + dünyada tezgâh/etkileşim
noktası; yeni ekipman → `Balance.EQUIPMENT` + `Equipment._build_visual()`; yeni bölge →
`WorldLayout` sabitleri + `WorldBuilder` çağrısı.
