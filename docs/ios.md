# iOS hazırlığı ve doğrulama

Bu belge iOS tarafında neyin **gerçekten doğrulandığını**, neyin doğrulanamadığını ve
eksik adımları açıklar. Doğrulanmamış hiçbir şey "çalışıyor" olarak işaretlenmemiştir.

## Özet

| Konu | Durum | Kanıt |
| --- | --- | --- |
| iOS dışa aktarma ön ayarı | Var | `export_presets.cfg` → `preset.1` (`platform="iOS"`) |
| Paket kimliği / sürüm / asgari iOS | Ayarlandı | `com.sifirdanzirveye.game`, `0.1.0`, iOS 12.0 |
| Proje ayarlarının mobil uyumu | Doğrulandı | `tools/platform_check.tscn` → 21 kontrol, 0 hata |
| Platforma özel (Android) API kullanımı | Yok | `scripts/` taraması temiz |
| Dokunmatik girdi | Var | `InputEventScreenTouch` / `ScreenDrag` joystick + kamera |
| Xcode projesi üretimi | Doğrulandı (Linux'ta) | `/tmp/ios_test.xcodeproj`, `Images.xcassets`, `Launch Screen.storyboard`, `.pck` |
| `.ipa` üretimi | **Yapılamadı** | `WARNING: Xcode Build: .ipa can only be built on macOS` |
| Gerçek iPhone/iPad cihazda çalıştırma | **Yapılamadı** | macOS + Xcode + imzalama yok |

## Neden `.ipa` üretilemiyor

Godot 4.3'te iOS dışa aktarma zinciri Xcode komut satırı araçlarına bağlıdır ve yalnızca
macOS'ta çalışır. Bu ortam Debian tabanlı bir konteyner:

1. `--export-debug "iOS"` çağrısı ilk olarak **App Store Team ID** ister:
   `ERROR: Cannot export project with preset "iOS" due to configuration errors: App Store Team ID not specified.`
2. Takım kimliği geçici olarak doldurulduğunda dışa aktarma ilerler, `.pck` ve Xcode
   projesini üretir, sonra durur:
   `WARNING: Xcode Build: .ipa can only be built on macOS. Leaving Xcode project without building the package.`
3. `xcodebuild`, kod imzalama sertifikaları ve `altool`/`Transporter` yalnızca macOS'ta bulunur.

## macOS üzerinde tamamlamak için adımlar

1. macOS + Xcode 15 (veya üstü) kurun, `xcode-select --install` ile komut satırı araçlarını doğrulayın.
2. Godot 4.3'ün iOS dışa aktarma şablonlarını indirin (Editör → Editor → Manage Export Templates).
3. Apple Developer hesabından takım kimliği (Team ID) alın; imzalama sertifikası ve
   provisioning profile oluşturun.
4. `export_presets.cfg` içinde `application/app_store_team_id` alanını doldurun
   (bu depoya gerçek kimlik yazılmaz).
5. Dışa aktarın:
   ```bash
   godot --headless --path . --export-release "iOS" dist/sifirdan-zirveye.ipa
   ```
   veya Editör → Project → Export → iOS → Export Project.
6. Cihazda denemek için Xcode projesini açıp (Godot `dist/ios/` klasörü) imzalı derleme
   yapın ya da TestFlight üzerinden yükleyin.
7. Cihazda doğrulama: joystick hareketi, dokunarak kamera döndürme, kayıt/geri yükleme,
   Ayarlar → Performans testi (`user://benchmark.json` → Xcode Devices penceresinden alınır).

## Proje tarafında iOS uyumu için alınan önlemler

- İşleyici `gl_compatibility` (OpenGL ES 3.0 uyumlu, Metal gerektirmez).
- MSAA kapalı, gölge haritası 2048, doku boyutları 64×64 prosedürel (bellek dostu).
- Ekran ölçekleme `canvas_items` + `expand`; 1280×720 referans, her en-boy oranında dolar.
- Girdi tamamen dokunmatik (joystick + sağ yarı sürükleme); klavye yalnızca masaüstü kolaylığı.
- Kayıt `user://` altında JSON; iOS'ta sandbox içinde kalır, bulut yedeği HTTP ile taşınabilir.
- Arayüz Türkçe, tek dil; `Loc` sözlüğü genişletilebilir.

## Bilinen iOS riskleri

- iOS'ta `user://` yolu Xcode cihaz konsolundan erişilir; dosya paylaşımı kapalı
  (`user_data/accessible_from_files_app=false`). Bulut yedeği bu yüzden HTTP uç noktasıyla yapılır.
- Gerçek cihazda FPS ölçülmedi; benchmark aracı cihazda çalıştırılmak üzere hazır.
- App Store inceleme gereksinimleri (gizlilik metinleri, simge boyutları) bu depoda ele alınmadı.
