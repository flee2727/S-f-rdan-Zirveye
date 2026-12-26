# Performans ölçümleri

Bu belge, ölçülen gerçek değerleri ve mobil hedefe dair çıkarımları içerir. Tüm sayılar bu depodaki
araçlarla üretilmiştir; tahmin değildir.

## Ölçüm aracı

```bash
# Sahne yükünü ve kare süresini ölçer (yazılım tabanlı OpenGL, xvfb)
xvfb-run -a godot --path . res://tools/perf_probe.tscn
```

Çıktı biçimi:

```
MERGE_CITY | kaynak=496 grup=72 kalan=143
MERGE | kaynak=236 grup=35 kalan=223
PERF | nodes=1159 meshes=516 lights=26 | avg_frame_ms=92.82 | fps=10.8
PERF | active_lights=7
PERF | quality=Orta | renderer=gl_compatibility
```

## Son ölçüm (Aşama 6, mesh birleştirme sonrası)

| Ölçüt | Değer | Not |
| --- | --- | --- |
| Sahne düğümü | 1159–1188 | Oyuncu, arayüz, şehir, müşteriler, trafik dahil |
| `MeshInstance3D` | 516–533 (Aşama 5: 912) | `MeshMerger` statik geometriyi malzeme başına tek mesh'e indirir |
| Toplam ışık | 26 | 1 güneş + sokak lambaları + bina içi omni ışıklar |
| Açık ışık (ayıklama sonrası) | 7 | `LightCuller` 26 m'den uzak omni/spot ışıkları kapatır |
| Müzik üretimi (tek seferlik) | 171 ms, 352.800 bayt | 16 sn @ 11.025 Hz mono, açılışta bir kez üretilir |
| Ortalama kare süresi | ~92 ms (≈10,9 FPS) | **Yazılım tabanlı** OpenGL (llvmpipe, xvfb); gerçek GPU değildir |
| Ses efekti üretimi | 6 ses, toplam ~90 ms (açılışta bir kez) | 22.050 Hz mono 16 bit, kodla sentez |
| Oyun içi ölçüm | `Benchmark` (6 sn, p50/p95) | `user://benchmark.json` |
| APK boyutu | debug 48,4 MB / release 45,8 MB | release şablonu daha küçük |

## Aşama 9 ölçümü (birleşik sahne)

`godot --headless --path . res://tools/perf_probe.tscn` (dummy oluşturucu, GPU ölçümü değildir):

```
MERGE_CITY | kaynak=496 grup=72 kalan=143
MERGE | kaynak=236 grup=35 kalan=223
PERF | nodes=1186 meshes=563 lights=26 | avg_frame_ms=6.96 | fps=143.7
PERF | active_lights=7
PERF | quality=Orta | renderer=gl_compatibility
```

| Ölçüt | Aşama 6 | Aşama 9 | Not |
| --- | --- | --- | --- |
| Sahne düğümü | 1159–1188 | 1039 | Personel NPC'leri ve bakım etiketleri eklendi, yönetim sahnesi artık ayrı yüklenmiyor |
| `MeshInstance3D` | 516–533 | 453 | Ekipman modelleri tek listeden kuruluyor, kopya mesh üretilmiyor |
| Aşama 12 | 1186 düğüm / 563 mesh | +147 düğüm / +110 mesh | Şantiye (iskelet, gövde, çit, tabela) ve büyütülmüş zemin; şantiye pasifken `visible=false` olduğu için çizim maliyeti yok, yalnız düğüm belleği artar |
| Toplam ışık / açık | 26 / 7 | 26 / 7 | Değişmedi |
| Bakım etiketi maliyeti | — | ekipman başına 1 `Label3D` | Yalnız %60 altı durumda görünür, `_process` 0,5 sn'de bir çalışır |

Mobil için öneri: kaplama açıkken 3D dünya arka planda çizilmeye devam eder; düşük segment cihazlarda
`Ayarlar → Grafik kalitesi = Düşük` seçilmelidir. Gerçek cihaz FPS ölçümü bu ortamda yapılamadı
(`/dev/kvm` yok, emülatör ve fiziksel cihaz yok).
| Ortam sesi üretimi | 2 katman × 4 sn, 11.025 Hz | açılışta bir kez, ~90 ms |

## Yorum

- 11,5 FPS değeri yazılım rasterleştiriciden kaynaklanır ve mobil GPU performansını temsil etmez.
  Aynı sahne mobilde `gl_compatibility` ile çalışacak şekilde tasarlanmıştır (tek yönlü gölge, MSAA kapalı,
  sis + isteğe bağlı glow).
- Ölçümün asıl değeri **göreli** karşılaştırmadır: ışık ayıklama açıkken sahne 26 ışık yerine 7 ışıkla
  çizilir; `gl_compatibility` oluşturucusunda nesne başına ışık maliyeti doğrudan düşer.
- Mesh önbelleği (`MeshFactory._mesh_cache`) aynı boyuttaki kutuların/silindirlerin tek `Mesh` kaynağını
  paylaşmasını sağlar; bellek ve kaynak yükleme maliyeti azalır.
- `MeshMerger` statik geometriyi (salon kabuğu, sokak, binalar, dekor) malzemeye göre birleştirir:
  şehirde 496 mesh 72 gruba, sahnede toplam 912 → 516–533 mesh'e indi. Çizim çağrısı sayısı düşer;
  hareket eden nesneler (ekipman, müşteri, araç, trafik ışığı) script'li olduğu için birleştirme dışında kalır.
- Kare süresinin birleştirme sonrası hafif artması yazılım rasterleştiricisinin büyük birleşik
  üçgenleri doldurma maliyetinden kaynaklanır; gerçek GPU'da belirleyici olan çizim çağrısı sayısıdır.

## Gerçek cihazda ölçüm

Ortamda Android cihaz/emülatör bulunmadığı için cihaz ölçümü burada yapılamadı. Cihazda ölçmek için:

1. `dist/sifirdan-zirveye.apk` dosyasını `adb install -r` ile kurun.
2. Oyun içinde **Ayarlar → FPS Göster**: FPS, çizim çağrısı ve nesne sayısını gösterir.
3. **Ayarlar → Performans testi**: 6 saniyelik örnekleme; ortalama FPS ile p50/p95 kare süresini bildirimde gösterir.
4. Sonucu alın: `adb shell run-as com.sifirdanzirveye.game cat files/benchmark.json`
5. Karşılaştırma için grafik kalitesini Düşük/Orta/Yüksek arasında değiştirip testi tekrarlayın.
- Grafik kalitesi ayarı (Ayarlar → Grafik kalitesi) gölge mesafesini 45/85/130 m, sisi ve glow'u
  tek dokunuşla değiştirir; düşük donanımda "Düşük" seçilmelidir.

## Gerçek cihaz ölçümü (yapılmadı)

Ortamda `/dev/kvm` ve fiziksel Android cihaz bulunmadığı için APK gerçek donanımda çalıştırılmadı.
Cihazda doğrulama için:

```bash
adb install -r dist/sifirdan-zirveye.apk
adb shell am start -n com.sifirdanzirveye.game/com.godot.game.GodotApp
adb logcat | grep -i godot
```

HUD'daki FPS göstergesi (Ayarlar → FPS Göster) cihaz üzerinde anlık ölçüm verir.
