#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "usage: $0 <program.prg> <raw-keybuf-text> <output.png>" >&2
  exit 1
fi

PROGRAM="$1"
KEYBUF_TEXT="$2"
OUTPUT_IMAGE="$3"
MON_FILE="$(mktemp)"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
trap 'rm -f "$MON_FILE"; [[ -n "${HARNESS_PID:-}" ]] && kill "$HARNESS_PID" 2>/dev/null || true' EXIT
rm -f "$OUTPUT_IMAGE"

node "$ROOT/host/static-harness.js" >/tmp/c64claw-harness.log 2>&1 &
HARNESS_PID=$!
sleep 1

cat > "$MON_FILE" <<EOF
del 1
keybuf "${KEYBUF_TEXT}"
x
EOF

timeout 20s x64sc \
  -console \
  -nativemonitor \
  -silent \
  -default \
  -addconfig "$ROOT/vice/c64sc-local.cfg" \
  -sounddev dummy \
  -autostart "$PROGRAM" \
  -autostartprgmode 1 \
  -keyboardmapping 0 \
  -keymap 0 \
  -symkeymap "$ROOT/vice/gtk3_sym_us_local.vkm" \
  -acia1 \
  -acia1mode 1 \
  -acia1base 0xde00 \
  -myaciadev 2 \
  -rsdev3baud 9600 \
  -rsdev3 "127.0.0.1:25232" \
  -initbreak 0x0836 \
  -moncommands "$MON_FILE" \
  -limitcycles 20000000 \
  -exitscreenshot "$OUTPUT_IMAGE" || true

test -f "$OUTPUT_IMAGE"
