# Test raporu

Son güncelleme: 2026-12-26 (Aşama 1–12: şehir seçimi, kampanya, emlak, imparatorluk sıralaması, araç ticareti, müteahhitlik; 1.099 kontrol)

## Aşama 12 — Salon kimliği, araç ticareti, müteahhitlik testleri

Yeni test dosyası: `tools/trade_probe.tscn` (112 kontrol) + genişletilen `tools/tycoon_probe.tscn`
(87 kontrol, gerçek düğme tıklamaları) + `tools/city_probe.tscn` (65 kontrol, şantiye görseli).

```bash
# tek komutla tümü (temiz klonda --import gerekirse otomatik yapılır)
./tools/run_tests.sh
godot --headless --path . res://tools/trade_probe.tscn     # SUMMARY | checks=112 failures=0 (TRADE_OK)
godot --headless --path . res://tools/tycoon_probe.tscn    # SUMMARY | checks=87 failures=0 (TYCOON_OK)
godot --headless --path . res://tools/city_probe.tscn      # SUMMARY | checks=65 failures=0 (CITY_OK)
godot --headless --path . res://tests/test_runner.tscn     # SUMMARY | checks=738 failures=0 (ALL_TESTS_PASSED)
```

| Alan | Doğrulanan davranış |
| --- | --- |
| Salon kimliği | Varsayılan ad dolu; 2 karakterden kısa ad reddedilir; geçerli ad kayda yazılır; `mg_salon_adi` görevi tamamlanır |
| Aç/kapat | Kapalıyken yeni aday gelmez, üye harcaması işlemez, memnuniyet düşer; açılınca gelir ve memnuniyet geri gelir; `mg_salon_acil` görevi tamamlanır |
| Temizlik | Gün geçtikçe düşer, memnuniyeti düşürür, `Gym.clean()` ücreti deftere `Temizlik` etiketiyle yazar, %90 üstüne çıkar, zaten temizken tekrar ücret almaz |
| İşlem defteri | Kategori bazlı net toplamlar, son kayıt sırası, etiket toplamları (görev ödüllerinden bağımsız para doğrulaması) |
| Galeri kilidi | Parasız açılmaz; açılışta `İşletme açılışı` gideri tam olarak düşer, `oto_galeri` kilidi ve `mg_oto_galeri` görevi tamamlanır, ilanlar üretilir |
| İlanlar | Her ilanda geçerli model, modelin ilk üretim yılından küçük olmayan yıl, pozitif fiyat ve adil değer; arıza sınıflandırması (görünür/gizli) tutarlı |
| Ekspertiz | Ücret tam bir kez düşer, ilan `revealed` olur, ikinci çağrı ücret almaz |
| Pazarlık | Çok düşük teklif reddedilir ve teklif hakkı tükenir; istenen fiyat kabul edilir ve anlaşılan fiyat kaydedilir; yakın teklif karşı teklif alır, karşı teklif kabul edilince fiyat sabitlenir; pazarlık tek başına para hareketi yaratmaz |
| Alım / bakım / satış | Araç bedeli deftere düşer, galeriye girer, ilan listeden kalkar, `mg_ilk_arac` tamamlanır; bakım arızaları temizler ve masraf defterini büyütür; satış gerçekleşen kârı ve satış sayacını günceller; envanter değeri imparatorluk net değerine eklenir |
| Müteahhitlik | Ofis parasız açılmaz, açılınca `muteahhitlik` kilidi ve görevi tamamlanır; arsa bedeli deftere düşer, aynı arsa iki kez alınamaz; inşaat maliyeti düşer, ikinci arsa alınmadan yeni proje başlamaz, gün geçtikçe aşama ilerler ve bina tamamlanır |
| Daireler | Daire sayısı veriden gelir; satış bedeli kasaya girer ve durum `satildi` olur, ikinci satış reddedilir; kiralanan daire gün sonunda kira getirir; portföy değeri net değere eklenir |
| Dünyada şantiye | `ConstructionVisuals._contract_site` başlangıçta gizli; proje başlayınca görünür, gövde yükselir, tabela `ŞANTİYE` → `TAMAMLANDI` metnine geçer |
| Arayüz (gerçek düğmeler) | Üyeler sekmesinde ad alanı + "Adı Kaydet" salonu yeniden adlandırır; "Salon Kapat"/"Salonu Aç" durumu değiştirir; Araç sekmesinde "Galeriyi Aç" ve "Ekspertiz" düğmeleri çalışır ve rapor görünür; İnşaat sekmesinde "Ofisi Aç", "Arsayı Al", "Projeyi Başlat" düğmeleri gerçek durumu değiştirir; Finans sekmesinde "Sektör Kâr" ve "İşlem Geçmişi" kartları çizilir |
| Kayıt | Salon adı, galeri kilidi, araç envanteri ve satış fiyatı, arsa sahipliği, inşaat ilerlemesi ve işlem geçmişi kayıttan geri gelir |
| Dünya masaları | Galeri masası → `arac` sekmesi, inşaat masası → `insaat` sekmesi, emlak masası → `isletmeler` sekmesi (`test_runner`) |

## Aşama 11 — İmparatorluk sıralaması testleri

`Empire` autoload (net değer + unvan) eklendikten sonra tüm paketler birlikte koşuldu:

```bash
godot --headless --path . res://tests/test_runner.tscn          # 734 kontrol
godot --headless --path . res://tools/tycoon_probe.tscn          # 63 kontrol
godot --headless --path . res://tools/city_probe.tscn            # 58 kontrol
godot --headless --path . res://tools/management_probe.tscn       # 50 kontrol
godot --headless --path . res://tools/platform_check.tscn         # 21 kontrol
godot --headless --path . res://tools/playthrough_probe.tscn      # 12 kontrol
godot --headless --path . res://tools/balance_probe.tscn          # 7 kontrol
godot --headless --path . res://tools/backup_probe.tscn           # BACKUP_OK
```

Son sonuçlar: `734/0`, `63/0` → `TYCOON_OK`, `58/0` → `CITY_OK`, `50/0` → `MANAGEMENT_OK`,
`21/0` → `PLATFORM_OK`, `12/0` → `PLAYTHROUGH_OK`, `7/0` → `BALANCE_OK`, `BACKUP_OK`
(toplam **945 kontrol, 0 hata**).

`test_runner._test_empire()` (18 kontrol): unvan tablosunun büyüklüğü, eşik→indeks eşlemesi, aralık
dışı indeksin boş dönmesi, net değerin kasa + varlık toplamına eşitliği, başlangıç ekipmanının
değerli olması, mülk alımının net değeri artırması, unvanın yükselmesi ve en iyi unvanın saklanması,
ilerleme oranının [0,1] aralığında olması, kayıt yükünde `empire` anahtarının varlığı, `reset()` ve
`from_dict()` turu, zirve unvanında `next_rank()` boş ve ilerleme 1.0.

`tycoon_probe` (4 ek kontrol): yönetim başlığındaki **Unvan** etiketinin `Empire.rank_title()` ile
aynı olması, Finans panelinde "Kariyer ve Unvan" kartı, "Net değer" satırı ve "Sonraki unvan" satırı.

## Aşama 10 — Müteahhit dönüşümü testleri

Şehir seçimi (10 şehir), kampanyalar (4 kampanya), emlak portföyü ve panel düzeni eklendikten sonra
tüm paketler birlikte koşuldu:

```bash
godot --headless --path . res://tests/test_runner.tscn          # 715 kontrol
godot --headless --path . res://tools/tycoon_probe.tscn          # 59 kontrol
godot --headless --path . res://tools/city_probe.tscn            # 58 kontrol
godot --headless --path . res://tools/management_probe.tscn       # 50 kontrol
godot --headless --path . res://tools/playthrough_probe.tscn      # 12 kontrol
godot --headless --path . res://tools/balance_probe.tscn          # 7 kontrol
godot --headless --path . res://tools/platform_check.tscn         # 21 kontrol
godot --headless --path . res://tools/backup_probe.tscn           # BACKUP_OK
```

Son sonuçlar: `715/0`, `59/0` → `TYCOON_OK`, `58/0` → `CITY_OK`, `50/0` → `MANAGEMENT_OK`,
`12/0` → `PLAYTHROUGH_OK`, `7/0` → `BALANCE_OK`, `21/0` → `PLATFORM_OK`, `BACKUP_OK`
(toplam **922 kontrol, 0 hata**).

`tycoon_probe` şunları doğrular (59 kontrol): şehir tanımlarının bütünlüğü ve ekonomiye uygulanması
(kira/talep/maaş çarpanları, başlangıç sermayesi), şehir sahnesinin kurulması ve harita çizimi,
seçim akışı ve "Bu Şehirde Salon Aç" düğmesi, emlak alımında net ödenen tutar ve pasif kira,
kayıt/gerektirme turunda `city` + `campaign` + kasa korunumu, panelden **Başlat**/**Durdur**
düğmelerine gerçek basışla kampanya başlatma ve kasa düşüşü, panelden dünyaya geçişte şehir/kampanya
taşınması.

## Aşama 9 — Birleşik şehir + yönetim testleri

Açılış sahnesi `scenes/main.tscn` olduktan sonra tüm paketler birlikte koşuldu:

```bash
godot --headless --path . res://tests/test_runner.tscn       # 690 kontrol
godot --headless --path . res://tools/city_probe.tscn         # 58 kontrol (birleşik sahne)
godot --headless --path . res://tools/management_probe.tscn   # 49 kontrol
godot --headless --path . res://tools/balance_probe.tscn      # 7 kontrol (60 günlük denge)
godot --headless --path . res://tools/platform_check.tscn     # 21 kontrol
godot --headless --path . res://tools/playthrough_probe.tscn  # 12 kontrol
```

Son sonuçlar: `687/0` → `ALL_TESTS_PASSED`, `58/0` → `CITY_OK`, `49/0` → `MANAGEMENT_OK`,
`7/0` → `BALANCE_OK`, `21/0` → `PLATFORM_OK`, `12/0` → `PLAYTHROUGH_OK`
(Aşama 9 toplamı **837 kontrol, 0 hata**).

`test_runner` içine eklenen `_test_phase9_unified()` (33 kontrol) şunları doğrular: başlangıç seti
ile 3B görünümün eşitliği, ekipman konumu/dikdörtgeni, çakışma sorgusu, stoktan kurulum, otomatik
konum, durum yazımı, dünyadaki bakım etiketi (görünür/gizli), satış geliri, kayıt turu, slot sınırı,
günlük aşınma, personel NPC senkronu, kaplamanın açılıp kapanması, girdi kilidi ve `Tab` / `Esc`
klavye kısayolları (kaplama aç/kapat, HUD geri gelir).

`city_probe` gerçek `main.tscn` sahnesini kurar ve şu akışları uçtan uca doğrular (58 kontrol):

| # | Alan | Ne doğrular |
| --- | --- | --- |
| 1 | Açılış | Oyuncu, kamera, joystick, HUD, müşteri yöneticisi ve ekipman yöneticisi hazır |
| 2 | Ekipman verisi | `Gym.installed` ile 3B düğüm sayısı eşit, konumlar kayıttan gelir |
| 3 | Satın alma | Piyasadan alım → depo → `install` → düğüm eklenir, para düşer |
| 4 | Serbest yerleştirme | `Gym.set_transform` + kayıt turu konumu korur |
| 5 | Satış | Düğüm kalkar, gelir eklenir, `Gym.installed` küçülür |
| 6 | Onarım | Durum %100'e döner, para düşer |
| 7 | Personel | İşe alınan personel sahnede NPC olur, çıkarılınca silinir |
| 8 | Müşteri akışı | Müşteri doğar, ekipmana yürür, çalışır, ödeme yapar, ayrılır; gelir artar |
| 9 | Kaplama | `open_management` 7 sekmeyi kurar, `is_blocking` true, kapatınca false |
| 10 | Kayıt | Kaydet → değiştir → yükle: ekipman, para, gün, personel, müşteri sayacı geri döner |

Görsel doğrulama (`xvfb` + Mesa llvmpipe, 1280×720): `tools/screenshot_runner.tscn` ile dört kare
üretildi — `game_street.png` (üçüncü şahıs sokak), `game_gym.png` (salon içi ve ekipmanlar),
`game_customers.png` (müşteriler çalışırken, personel NPC'leri, HUD), `game_management.png`
(yönetim kaplaması). Karelerde 23 müşterinin uçtan uca hizmet aldığı (`served=23`) ve kasanın arttığı
gözlendi.

Görsel doğrulamada bulunan ve düzeltilen iki hata:

1. **Ekipmanlar dünyada görünmüyordu.** Nedeni: bir test çalıştırması boş `gym.installed` ile kayıt
   yazmıştı ve yükleme sonrası başlangıç seti verilmiyordu. `_start_session()` artık yükleme sonrası
   `Gym.installed` boşsa başlangıç ekipmanını geri veriyor.
2. **Kaplama açılırken HUD arkada görünüyordu.** `open_management()` HUD ve joystick'i gizliyor,
   `close_management()` geri getiriyor.

## Aşama 8 — Yönetim modu testleri

Paketler birlikte koşulur:

```bash
godot --headless --path . res://tests/test_runner.tscn        # 657 kontrol
godot --headless --path . res://tools/management_probe.tscn    # 49 kontrol
godot --headless --path . res://tools/balance_probe.tscn       # 7 kontrol (60 günlük denge)
godot --headless --path . res://tools/platform_check.tscn      # 21 kontrol
godot --headless --path . res://tools/playthrough_probe.tscn   # 12 kontrol (eski mod)
```

Son sonuçlar: `657/0` → `ALL_TESTS_PASSED`, `49/0` → `MANAGEMENT_OK`, `7/0` → `BALANCE_OK`,
`21/0` → `PLATFORM_OK`, `12/0` → `PLAYTHROUGH_OK` (toplam **746 kontrol, 0 hata**).

`management_probe` gerçek `scenes/management.tscn` sahnesini kurar ve şu akışı uçtan uca doğrular:

| # | Kontrol | Ne doğrular |
| --- | --- | --- |
| 1 | Başlangıç durumu | 2 kurulu ekipman, 6 slot, 2.500 ₺ kasa, 0 üye, 3 aday, zincir `management`, ilk görev `mg_ilk_uye`, `Sim` aktif |
| 2 | Üye kaydı | Aidat kasaya girer (+görev ödülü 300), üye sayısı 1, görev tamamlanır, sıradaki görev `mg_ilk_gun`, günlük gelir > 0 |
| 3 | Gün kapanışı | Gün +1, deftere kayıt, özet gün numarası doğru, "Üye geliri" kalemi > 0, kasa değişir, `mg_ilk_gun` tamamlanır |
| 4 | Piyasa | Alım stok oluşturur, kasa tam fiyat kadar azalır, endeks 5 güncellemede değişir ve %65–%155 sınırında kalır |
| 5 | Ekipman | `Gym.install` kurulu sayıyı artırır, `mg_ekipman` tamamlanır, sıradaki görev `mg_personel` |
| 6 | Personel | İşe alma başarılı, günlük maaş yükü > 0, `mg_personel` tamamlanır |
| 7 | Slot sınırı | Slotlar dolunca kurulum reddedilir, `add_slot(1)` yeni yer açar, kapasite hesabı tutarlı |
| 8 | 7 panel | Her sekme seçildiğinde panel oluşur ve içerik üretir (4/3/13/5/10/4/3 çocuk düğüm) |
| 9 | Kayıt/geri yükleme | Kasa, üye sayısı, kurulu ekipman, gün, görev indeksi ve zincir kimliği aynen döner; arayüz yenilenir |

`test_runner` içindeki `_test_management_mode()` aynı akışın 30 kontrolünü ana pakete dahil eder
(başlangıç durumu, sahne/panel kurulumu, üye–gün–piyasa–ekipman–personel akışı, 7 sekme, kayıt turu).

Görsel doğrulama (yazılım OpenGL, `xvfb`): `tools/mg_shot.tscn` 1280×720 kare üretir;
`--demo` ile 4 üye + koşu bandı + antrenör ve 4 oyun günü simüle edilip ekran görüntüsü alınır
(`docs/screenshots/management*.png`). Bu sırada diyorama, canlı pano (GÜN/ÜYE/MEMNUNİYET) ve
etiketlerin bakım yüzdesi gözle doğrulandı.

Bilinen gürültü: `--headless` çalıştırmalarında dummy render katmanı `Parameter "m" is null` ve
`mesh_get_surface_count` uyarıları basar; proje kaynaklı değildir, test sonucunu etkilemez.

## Denge sonda testi

```bash
godot --headless --path . res://tools/balance_probe.tscn   # 7 kontrol
```

60 oyun günü, basit bir oyuncu politikasıyla (her adayı kaydet, en ucuz ekipmanı al/kur, %45 altına
düşen ekipmanı onar, slot dolunca alan aç) simüle edilir.

```
BALANCE | cash=183750 members=29 installed=10 slots=10 min_cash=2500 ledger_days=60 ledger_net=181250 satisfaction=66.2
SUMMARY | checks=7 failures=0
RESULT | BALANCE_OK
```

Yorum: oyun iflas etmiyor, kasa hiç eksiye düşmüyor, üye ve ekipman sayısı büyüyor. Ancak ekonomi
prototip için cömerttir (60 günde 2.500 → 183.750 ₺); ana neden yıllık aidatın peşin alınması
(₺8.213) ve üye günlük harcamasının aylık ücretle eşit olması. Zorlaştırma kaldıraçları:
`MEMBER_DAILY_SPEND_RATIO`, `DAILY_RENT`, `RENT_PER_SLOT`, plan çarpanları, `MG_QUESTS` ödülleri.

## Performans (yönetim modu)

`tools/mg_shot` kare süresi de ölçer (`--frames=200`):

```
PERF | frames=40 | p50_ms=49.03 | max_ms=62.47 | objects=1957 | draw_calls=232
```

Bu değer **yazılım tabanlı OpenGL (llvmpipe, 1280×720)** ölçümüdür; telefon GPU'sunu temsil etmez.
Anlamlı olan sayılar: 232 çizim çağrısı ve 1.957 nesne — mobil için makul sınırlarda. Gerçek cihaz
ölçümü yapılamadı (KVM/cihaz yok).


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

Son sonuç: **`SUMMARY | checks=738 failures=0` → `RESULT | ALL_TESTS_PASSED`** (çıkış kodu 0).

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
| Bina girişi | Galeri kapısından yürüyerek içeri girme, HUD'da bina adı, masaların yönetim kaplamasını doğru sekmeyle açması (galeri→araç, inşaat→inşaat, emlak→işletme) |
| İnşaat | Proje başlatma, tek aktif proje kuralı, gün sayacı, bedel düşümü, gün geçişiyle tamamlanma, gelir çarpanı (+%5), kapasite bonusu (+2), garajın park kapasitesini artırması |
| Emlak | Alım ve bedel, geçersiz tür reddi, günlük kira geliri, portföy limiti, %80 satış geliri |
| Yönetim sekmeleri | 10 sekme (`uyeler, ekipman, piyasa, personel, isletmeler, arac, insaat, kampanya, finans, gorevler`) kayıtlı ve ilk görev `mg_salon_adi` |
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
| Ses efektleri | 6 prosedürel ses (tıklama, satın alma, seviye, kapı, adım, hata) üretimi ve veri doluluğu, 16 bit biçim, örnekleme hızı, aç/kapat davranışı, 8 eşzamanlı oynatıcı, olay tetikleme hatasızlığı |
| İskelet rig | 11 kemik ve ebeveyn zinciri, ≥15 gövde parçasının `BoneAttachment3D` ile bağlanması, yürüme/duruş/antrenman pozları arasında kemik dönüşleri, duruşa dönüş, oyuncu ve müşterinin rig kullanması |
| Mesh birleştirme | İki malzeme grubunun birleşmesi, mesh sayısının azalması, `no_merge` etiketli mesh'in korunması, script'li düğümün (müşteri) mesh'lerinin korunması, birleşik geometrinin AABB yayılımı, dünya/şehir birleştirme istatistikleri |
| Yedekleme | Yerel yedek yazma ve listeleme, dosya boyutu, yerel yedekten geri yükleme, son 5 yedeğe budama, uç nokta yokken yüklemenin reddi, uç nokta ayarlanınca bulutun açılması, ulaşılamayan uç noktada hata |
| Performans ölçümü | Ölçüm başlatma/bitirme, kare örneği sayısı, ortalama FPS, p50/p95 kare süresi sıralaması, platform bilgisi, `user://benchmark.json` yazımı |
| Ortam sesi | İki katmanın çalması, ses verisi üretimi, ileri döngü, 11.025 Hz, kapatınca kısılma, açınca yükselme, kayıtta `ambient` anahtarı ve geri yükleme |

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

## Oynanış duman testi (soak)

`tools/playthrough_probe.tscn` gerçek `main.tscn` sahnesini yükler, mevcut kaydı geçici olarak
kenara alır, temiz bir oyun başlatır ve **hızlandırılmış zamanla 2 oyun günü** çalıştırır.

```bash
godot --headless --path . res://tools/playthrough_probe.tscn
```

Son çalıştırma:

```
PLAY | başlangıç | gün=1 para=4000 hizmet=0
PASS | ekipman satın alındı (bench)
PASS | ekipman yerleştirildi
PASS | hedef gün sayısına ulaşıldı | 1 -> 3 (8694 kare)
PASS | müşteriler hizmet aldı | 0 -> 57
PASS | para akışı gerçekleşti | 4000 -> 11071
PASS | ekipman sayısı arttı | 2
PASS | en az bir görev tamamlandı | 2
PASS | ışık ayıklama açık ışık bırakıyor | 6
PASS | oyun kaydedildi
PASS | oyun geri yüklendi
PASS | para geri yüklendi | 11071
PASS | müşteri sayacı geri yüklendi | 57
SUMMARY | checks=12 failures=0
RESULT | PLAYTHROUGH_OK
```

Bu test oynanabilirliğin uçtan uca kanıtıdır: müşteri üretimi → yürüme → ekipman kullanımı →
ödeme → gelir → görev ilerlemesi → otomatik kayıt → geri yükleme zinciri gerçek sahnede çalışır.

Gözlem: `Engine.time_scale` 20× yapıldığında müşterilerin yol noktalarına varışı gecikir
(kare başına ~0,14 sn adım). 8× ve altında akış normaldir; bu bir oyun hatası değil, test
hızlandırmasının sınırıdır. Oyun normal hızda (1×) bu sorundan etkilenmez.

## APK doğrulaması

Derleme betiği (tek komut, doğrulama dahil):

```bash
# yalnızca debug
GODOT_BIN=godot ./tools/build_android.sh
# debug + release (imza bilgileri ortam değişkeninden)
KEYSTORE_PATH=~/sifirdan.keystore KEYSTORE_ALIAS=sifirdan KEYSTORE_PASSWORD=*** \
  GODOT_BIN=godot ./tools/build_android.sh --release
```

| Kontrol | Debug APK | Release APK |
| --- | --- | --- |
| Dosya | `dist/sifirdan-zirveye.apk` | `dist/sifirdan-zirveye-release.apk` |
| Boyut | 48.507.467 bayt | 45.877.882 bayt |
| SHA-256 | `bb6391254a4a257bbb6f64ce793b497872a25da59ca2322e0e06d39ed7f75fbe` (Aşama 12 son derleme) | `3be96b4f4ea3e0225aec1d5903dc91fbfd21bfa1d5e7c9fb25f79827618aab4a` |
| İmza | `CN=Android Debug` (v1+v2+v3) | `CN=Sifirdan Zirveye Demo` (v1+v2+v3), demo anahtarı |
| Hizalama | `zipalign -c -v 4` başarılı | `zipalign -c -v 4` başarılı |
| Paket | `com.sifirdanzirveye.game`, versionCode 1, versionName 0.1.0 | aynı |
| SDK | minSdk 21, targetSdk 34, compileSdk 34 | aynı |
| Yerel kod | `arm64-v8a`, `armeabi-v7a` | aynı |
| Etiket | `Sıfırdan Zirveye` | aynı |
| İçerik | 83 `.gdc` = kaynaktaki 83 `.gd` (birebir; `ledger`, `vehicle_trade`, `contractor`, `mg_vehicles`, `mg_construction` dahil) | 83 `.gdc` |

Notlar:

- SHA-256 değerleri her derlemede değişir (APK içine zaman damgası/imza bloğu girer); aynı komutla yeniden üretildiğinde içerik aynıdır.
- Release anahtarı depoda **tutulmaz**; `demo123456` parolalı demo keystore depo dışında (`/workspace/keys/sifirdan-demo.keystore`) üretilip yalnızca derleme sırasında kullanıldı. Play Store'a yükleme için kendi anahtarınızı üretin:
  `keytool -genkeypair -keystore ~/sifirdan.keystore -alias sifirdan -keyalg RSA -keysize 2048 -validity 10000`
- Debug APK `48,5 MB`, release `45,9 MB`; fark büyük ölçüde debug şablonunun hata ayıklama katmanından gelir.
- İndirme: `https://work-2-qdakpitlapvgdrnt.prod-runtime.all-hands.dev/sifirdan-zirveye-release.apk` (statik sunucu `dist/` klasörünü servis eder; `index.html` Türkçe indirme sayfasıdır).

Not: `--headless` çalıştırmalarında motorun "dummy" render katmanı `Parameter "m" is null` uyarıları üretir (`servers/rendering/dummy/storage/mesh_storage.h`). Bu, gerçek renderer ile yapılan `xvfb` çalıştırmalarında görülmez (0 hata) ve proje kaynaklı değildir.

### Temiz klon doğrulaması

Deponun yayımlanmış hâli, boş bir dizine klonlanıp sıfırdan test edildi (yerel `git bundle`):

```bash
git clone sifirdan-zirveye.bundle /tmp/clonecheck2 && cd /tmp/clonecheck2
GODOT_BIN=godot ./tools/run_tests.sh
```

Sonuç: `--import` otomatik çalıştı, ardından 9 paket geçti (`test_runner` 738, `trade_probe` 112,
`tycoon_probe` 87, `city_probe` 65, `management_probe` 57, `platform_check` 21, `playthrough_probe` 12,
`balance_probe` 7 = 1.099 kontrol, 0 hata). Bu adım, depoda eksik dosya olmadığını ve testlerin
yalnızca geliştirme makinesinin önbelleğine bağlı olmadığını kanıtlar.

**Yapılamayan:** APK'nın gerçek Android cihaz veya emülatörde çalıştırılması. Ortamda `/dev/kvm` yok; KVM'siz emülatör pratik değil. Bu nedenle dokunmatik girdi, ekran oranı ve mobil GPU davranışı cihazda doğrulanmadı. Bunun yerine aynı kod yolu `InputEventScreenTouch/Drag` olaylarıyla masaüstünde test edildi.

## Performans notları

- Hedef: orta segment Android (OpenGL ES 3.0). MSAA kapalı, tek yönlü ışık, 2048 gölge haritası, doku yok.
- Sahne: ~1 salon (duvar/zemin/tavan), sokak, 3 komşu blok, prosedürel ekipman ve müşteriler.
- Ekipman başına 6–14 mesh; müşteri başına ~8 mesh; aynı anda en fazla 8 müşteri.
- APK 48 MB (debug şablonu her iki mimariyi içerir). Release + tek mimari (`arm64-v8a`) ile belirgin küçülür.
- Masaüstünde yazılım OpenGL ile ölçüm anlamlı değil; gerçek FPS ölçümü cihaz gerektirir.

## Aşama 6 doğrulamaları

### 1. Yedekleme (gerçek HTTP sunucusuna karşı)

Yerel bir Python HTTP sunucusu (`127.0.0.1:8765`, POST → dosyaya yazar, GET → dosyayı döndürür) ayağa kaldırıldı ve Godot tarafı gerçek `HTTPRequest` ile sınandı:

```bash
python3 /tmp/backupsrv/srv.py &          # yerel test sunucusu
godot --headless --path . res://tools/backup_probe.tscn -- --url=http://127.0.0.1:8765/save
```

Çıktı (tam):

```
PASS | yerel yedek dosyası yazıldı | user://backups/save_2026-12-25_19-03-53.json
PASS | yedek listesi dolu | 4
PASS | yerel yedekten geri yükleme | 4321
PASS | bulut durumu okunabilir | false
PASS | bulut yükleme | { "ok": true, "code": 201, "error": "" }
PASS | bulut indirme | { "ok": true, "code": 200, "error": "" }
PASS | bulut yedeğinden geri yükleme | 9876
RESULT | BACKUP_OK | failures=0
```

Sunucu tarafında oluşan dosya (`/tmp/backupsrv/save.json`, 674 bayt) incelendi: anahtarlar `['clock','construction','game','music','progress','quality','quests','real_estate','saved_at','sfx','staff','version','world']`, `game.money = 9876`. Yani yükleme gerçekten tam kayıt yükünü gönderdi, indirme de oyun durumunu geri yükledi.

### 2. Platform hazırlık denetimi (Android + iOS)

```bash
godot --headless --path . res://tools/platform_check.tscn
```

Sonuç: **`SUMMARY | checks=21 failures=0` → `RESULT | PLATFORM_OK`**. Denetlenenler: her iki işleyicinin `gl_compatibility` olması, 1280×720 referans çözünürlük, `canvas_items`/`expand` ölçekleme, `export_presets.cfg` okunabilirliği, Android (paket adı, arm64, tam ekran) ve iOS (paket kimliği, sürüm, asgari iOS 12.0, yatay yönelim) seçenekleri, `scripts/` altında Android'e özel API (`JavaClassWrapper`, JNI) kullanılmaması, dokunmatik girdinin işlenmesi.

### 3. iOS dışa aktarma denemesi (gerçek çıktı)

| Adım | Komut | Sonuç |
| --- | --- | --- |
| Ön ayar denemesi | `godot --headless --path . --export-debug "iOS" /tmp/ios_test.ipa` | `ERROR: Cannot export project with preset "iOS" due to configuration errors: App Store Team ID not specified.` |
| Takım kimliği geçici olarak doldurulunca | aynı komut | `.pck` üretildi, Xcode projesi yazıldı (`/tmp/ios_test.xcodeproj`, `Images.xcassets`, `Launch Screen.storyboard`, `dummy.cpp/h`), ardından: `WARNING: Xcode Build: .ipa can only be built on macOS. Leaving Xcode project without building the package.` |

Yani proje tarafı iOS için **hazır ve Xcode projesi üretilebiliyor**; `.ipa` üretimi ve cihazda çalıştırma için macOS + Xcode + Apple Developer takımı/kod imzalama gerekiyor. Ayrıntı: `docs/ios.md`.

### 4. Performans ölçümü

`tools/perf_probe.tscn` (masaüstü, yazılım OpenGL) — mesh birleştirme sonrası:

```
MERGE_CITY | kaynak=496 grup=72 kalan=143
MERGE | kaynak=236 grup=35 kalan=223
PERF | nodes=1159 meshes=516 lights=26 | avg_frame_ms=92.82 | fps=10.8
PERF | active_lights=7
```

Mesh birleştirme öncesi aynı ölçüm `nodes=1380 meshes=912` idi; statik mesh sayısı **%42–44 azaldı**. Kare süresi bu ortamda anlamlı değil (yazılım rasterleştirici, GPU yok).

Oyun içi ölçüm aracı: Ayarlar → **Performans testi** 6 saniye kare süresi toplar, `user://benchmark.json` dosyasına yazar. Test paketindeki 0,7 sn'lik koşu:

```
BENCHMARK | {"avg_fps":145,"device":"GenericDevice","frames":102,"p50_ms":6.9,"p95_ms":6.9,"platform":"Linux","quality":"Orta","renderer":"gl_compatibility","worst_ms":13.5}
```

Gerçek cihaz ölçümü için: APK'yı telefona kurun, Ayarlar → FPS Göster (FPS + çizim çağrısı + nesne sayısı) ve Ayarlar → Performans testi'ni çalıştırın; sonuç `adb shell run-as com.sifirdanzirveye.game cat files/benchmark.json` ile alınabilir.

## Bilinen açıklar

- Trafik akışı (NPC araçlar) yok; yalnızca ışıklar ve yayalar var.
- Bina içleri tek oda + masa; iç dekorasyon ve ayrı sahne geçişi yok.
- İnşaat projeleri anında görsel değişiklik üretmiyor (ekonomi/kapasite parametrelerine yansıyor).
- Ses: motor, müzik ve 6 arayüz/ortam efekti prosedürel olarak üretiliyor; gerçek cihazda kulakla dinlenerek doğrulanmadı, ortam (rüzgâr/kalabalık) katmanı yok.
- Araç vitesi otomatik; manuel vites, süspansiyon ve görsel hasar modeli yok.
- Kayıt şeması sürüm 2; sürüm 1 kayıtları eksik alanlarda varsayılanla okunur (otomatik geçiş testi yok).
- Gerçek Android cihazda çalıştırma ve FPS ölçümü yapılmadı (KVM/cihaz yok); bunun yerine oyun içi ölçüm aracı ve masaüstü ölçümü sağlandı.
- Ortam sesi ve ses efektleri cihazda kulakla doğrulanmadı; yalnızca üretim/veri ve düğme davranışı test edildi.
- iOS: Xcode projesi üretilebiliyor, `.ipa` üretilemiyor (macOS + Xcode + imzalama gerekir).
- Karakterler kemik hiyerarşisiyle canlandırılıyor ancak vertex skinning yok: parçalar kemiklere ayrı ayrı bağlı (placeholder görünüm).
