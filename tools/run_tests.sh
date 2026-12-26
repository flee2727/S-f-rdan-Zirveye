#!/usr/bin/env bash
# Tüm headless testleri sırayla çalıştırır. Temiz klonda Godot'nun sınıf önbelleğini
# (`.godot/global_script_class_cache.cfg`) üretmek için önce `--import` çalıştırır;
# bu olmadan `class_name` sabitleri (Balance, WorldLayout...) çözülemez.
#
# Kullanım:
#   ./tools/run_tests.sh                     # tüm paketler
#   GODOT_BIN=/path/to/godot ./tools/run_tests.sh tests
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
cd "$ROOT" || exit 1

SUITES=(
	"tests/test_runner"
	"tools/trade_probe"
	"tools/tycoon_probe"
	"tools/city_probe"
	"tools/management_probe"
	"tools/platform_check"
	"tools/mobile_probe"
	"tools/playthrough_probe"
	"tools/balance_probe"
	"tools/perf_probe"
)

if [ "${1:-}" = "tests" ]; then
	SUITES=("tests/test_runner")
fi

if [ ! -f "$ROOT/.godot/global_script_class_cache.cfg" ]; then
	echo "== ilk çalıştırma: sınıf önbelleği üretiliyor (--import) =="
	"$GODOT_BIN" --headless --path . --import || exit 1
fi

failures=0
for suite in "${SUITES[@]}"; do
	log="/tmp/$(basename "$suite").log"
	"$GODOT_BIN" --headless --path . "res://$suite.tscn" > "$log" 2>&1
	status=$?
	line="$(grep -E 'SUMMARY|PERF \| nodes=' "$log" | tr '\n' ' ')"
	echo "-- $suite | exit=$status | $line"
	if [ $status -ne 0 ]; then
		failures=$((failures + 1))
		grep -E '^FAIL|SCRIPT ERROR' "$log" | head -5
	fi
done

if [ $failures -ne 0 ]; then
	echo "!! $failures paket başarısız"
	exit 1
fi
echo "== tüm paketler geçti =="
