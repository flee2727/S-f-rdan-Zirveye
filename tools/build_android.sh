#!/usr/bin/env bash
# Android APK derleme betiği.
#
# Kullanım:
#   ./tools/build_android.sh              # yalnızca debug APK (debug anahtarıyla imzalı)
#   ./tools/build_android.sh --release    # debug + release APK (imza bilgileri ortam değişkeninden)
#
# Release imzası için gerekli ortam değişkenleri:
#   KEYSTORE_PATH, KEYSTORE_ALIAS, KEYSTORE_PASSWORD
# Örnek keystore üretimi:
#   keytool -genkeypair -keystore ~/sifirdan.keystore -alias sifirdan \
#     -keyalg RSA -keysize 2048 -validity 10000
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
BUILD_TOOLS="${BUILD_TOOLS:-}"
DIST="$ROOT/dist"
PRESET="$ROOT/export_presets.cfg"
BACKUP="$DIST/.export_presets.backup.cfg"

mkdir -p "$DIST"
cd "$ROOT" || exit 1

build_debug() {
	echo "== debug APK =="
	"$GODOT_BIN" --headless --path . --export-debug "Android" "$DIST/sifirdan-zirveye.apk" || return 1
}

build_release() {
	if [ -z "${KEYSTORE_PATH:-}" ] || [ -z "${KEYSTORE_ALIAS:-}" ] || [ -z "${KEYSTORE_PASSWORD:-}" ]; then
		echo "!! release için KEYSTORE_PATH, KEYSTORE_ALIAS, KEYSTORE_PASSWORD gerekli" >&2
		return 1
	fi
	cp "$PRESET" "$BACKUP"
	python3 - "$PRESET" <<'PY'
import sys
path = sys.argv[1]
text = open(path).read()
text = text.replace('keystore/release=""', 'keystore/release="%s"' % __import__('os').environ['KEYSTORE_PATH'], 1)
text = text.replace('keystore/release_user=""', 'keystore/release_user="%s"' % __import__('os').environ['KEYSTORE_ALIAS'], 1)
text = text.replace('keystore/release_password=""', 'keystore/release_password="%s"' % __import__('os').environ['KEYSTORE_PASSWORD'], 1)
open(path, 'w').write(text)
PY
	echo "== release APK =="
	"$GODOT_BIN" --headless --path . --export-release "Android" "$DIST/sifirdan-zirveye-release.apk"
	local status=$?
	cp "$BACKUP" "$PRESET"
	rm -f "$BACKUP"
	return $status
}

verify_apk() {
	local apk="$1"
	[ -f "$apk" ] || return 1
	if [ -z "$BUILD_TOOLS" ]; then
		BUILD_TOOLS="$(ls -d "${ANDROID_HOME:-/usr/lib/android-sdk}"/build-tools/* 2>/dev/null | tail -1)"
	fi
	echo "-- $(basename "$apk"): $(stat -c%s "$apk") bayt, sha256=$(sha256sum "$apk" | cut -d' ' -f1)"
	if [ -n "$BUILD_TOOLS" ] && [ -x "$BUILD_TOOLS/apksigner" ]; then
		"$BUILD_TOOLS/apksigner" verify "$apk" || return 1
		echo "   imza: geçerli"
		"$BUILD_TOOLS/zipalign" -c -v 4 "$apk" > /dev/null 2>&1 || return 1
		echo "   hizalama: geçerli"
	fi
}

"$GODOT_BIN" --headless --path . --import || exit 1
status=0
build_debug || status=1
verify_apk "$DIST/sifirdan-zirveye.apk" || status=1

if [ "${1:-}" = "--release" ]; then
	build_release || status=1
	verify_apk "$DIST/sifirdan-zirveye-release.apk" || status=1
fi

exit $status
