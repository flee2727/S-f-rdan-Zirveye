# Mimari

## Genel bakış

Proje, tek giriş sahnesi (`scenes/main.tscn`) ve veri odaklı autoload'lardan oluşur. Sahne düzeyindeki sistemler (dünya, oyuncu, müşteriler, yerleştirme, arayüz) birbirini doğrudan çağırmak yerine `Events` sinyal veriyolunu kullanır. Böylece Aşama 3+ modülleri (araçlar, inşaat, emlak, şehir) mevcut kodu değiştirmeden eklenebilir.

```
main.gd
 ├─ world_builder      → salon, sokak, komşu binalar, tabela, ışık
 ├─ player + camera_rig → hareket, çarpışma, dokunmatik kamera
 ├─ equipment_manager  → ekipman listesi, satın alma, yerleştirme, kayıt
 ├─ customer_manager   → müşteri üretimi, ekipman ataması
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
| `SaveManager` | JSON kayıt, yedek dosya, otomatik kayıt, dünya anlık görüntüsü | kök |

`SaveManager`, dünya durumunu sahne tarafından sağlanan `world_snapshot` / `world_restore` çağrılabilirleriyle alır; autoload'lar sahneyi tanımaz.

## Veri odaklı denge

`scripts/core/balance.gd` tek kaynaktır:

- `EQUIPMENT`: ad, açıklama, fiyat, gelir, kullanım süresi, boyut, kapasite, itibar, renkler.
- `STAFF`: işe alma bedeli, günlük maaş, gelir bonusu, yıpranma çarpanı, itibar bonusu, günlük otomatik onarım.
- `BUSINESSES`: açma bedeli, günlük gelir, gereken itibar.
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

## Kayıt biçimi (sürüm 1)

```json
{
  "version": 1,
  "saved_at": 1735000000,
  "game": { "money": 2500, "reputation": 5.0, "pending_equipment": "", "stats": {...}, "unlocked_businesses": ["gym"] },
  "quests": { "index": 0, "completed": [], "progress": {} },
  "clock": { "day": 1, "day_time": 0.1 },
  "staff": { "hired": [] },
  "world": { "player": {"pos": [..], "rot": 3.14, "yaw": 0.0}, "equipment": [{"type": "treadmill", "pos": [..], "rot": 180.0, "condition": 100.0}] }
}
```

Kayıt konumu: `user://sifirdan_zirveye_save.json` (yedek: `..._backup.json`). Yazma atomiktir: önce yedek, sonra geçici dosya, sonra yer değiştirme. Bozuk kayıtta yedek denenir, o da bozuksa yeni oyun başlar.

Şema değişirse `SaveManager.SAVE_VERSION` artırılmalı ve `_migrate()` içinde dönüşüm yazılmalıdır.

## Aşama 3+ için hazır arayüzler

Mevcut kod, aşağıdaki modüllerin eklenmesine izin verir; bunlar **henüz uygulanmadı**:

- **Araçlar**: `Balance.VEHICLES` + `VehicleSystem` autoload; `Player` içinde `mode` (yaya/sürüş) ve `DrivingController`. Kamera rig'i hedef düğümü değiştirilerek araç takip eder.
- **İnşaat**: `ConstructionSystem`; `WorldLayout` bölge dikdörtgenleri ve `PlacementValidator` yeniden kullanılır.
- **Emlak**: `Business` ile aynı desen (açma bedeli, günlük kira, itibar kapısı).
- **Şehir bölgeleri**: `WorldLayout` içine bölge sabitleri + `DistrictManager`; kapılar `Area3D` ile `Events.district_entered` sinyali yayar.

## Performans yaklaşımı

- `gl_compatibility` oluşturucu, MSAA kapalı, tek yönlü ışık, 2048 gölge haritası.
- Tüm materyaller `StandardMaterial3D` ve düz renk; doku yok (APK boyutu ve bellek tasarrufu).
- Müşteri sayısı `Balance.MAX_CUSTOMERS` ile sınırlı; müşteri modeli ~8 kutu.
- Ekipman modelleri 6–14 parça; toplam çizim çağrısı salon içinde ~100–150.
- Arayüz tek CanvasLayer; paneller açıldığında oyun girdisi kilitlenir (hareket durur).
