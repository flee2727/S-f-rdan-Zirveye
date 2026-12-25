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
PERF | nodes=1380 meshes=912 lights=26 | avg_frame_ms=87.02 | fps=11.5
PERF | active_lights=7
PERF | quality=Orta | renderer=gl_compatibility
```

## Son ölçüm (Aşama 5)

| Ölçüt | Değer | Not |
| --- | --- | --- |
| Sahne düğümü | 1379–1380 | Oyuncu, arayüz, şehir, müşteriler, trafik dahil |
| `MeshInstance3D` | 912 | Çoğu statik bina/sokak/dekor parçası |
| Toplam ışık | 26 | 1 güneş + sokak lambaları + bina içi omni ışıklar |
| Açık ışık (ayıklama sonrası) | 7 | `LightCuller` 26 m'den uzak omni/spot ışıkları kapatır |
| Müzik üretimi (tek seferlik) | 171 ms, 352.800 bayt | 16 sn @ 11.025 Hz mono, açılışta bir kez üretilir |
| Ortalama kare süresi | ~87 ms (≈11,5 FPS) | **Yazılım tabanlı** OpenGL (llvmpipe, xvfb); gerçek GPU değildir |

## Yorum

- 11,5 FPS değeri yazılım rasterleştiriciden kaynaklanır ve mobil GPU performansını temsil etmez.
  Aynı sahne mobilde `gl_compatibility` ile çalışacak şekilde tasarlanmıştır (tek yönlü gölge, MSAA kapalı,
  sis + isteğe bağlı glow).
- Ölçümün asıl değeri **göreli** karşılaştırmadır: ışık ayıklama açıkken sahne 26 ışık yerine 7 ışıkla
  çizilir; `gl_compatibility` oluşturucusunda nesne başına ışık maliyeti doğrudan düşer.
- Mesh önbelleği (`MeshFactory._mesh_cache`) aynı boyuttaki kutuların/silindirlerin tek `Mesh` kaynağını
  paylaşmasını sağlar; bellek ve kaynak yükleme maliyeti azalır.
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
