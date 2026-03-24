#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <program.prg>" >&2
  exit 1
fi

PROGRAM="$1"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

exec x64sc \
  -default \
  -addconfig "$ROOT/vice/c64sc-local.cfg" \
  -autostart "$PROGRAM" \
  -autostartprgmode 1 \
  -sounddev dummy \
  -keyboardmapping 0 \
  -keymap 0 \
  -symkeymap "$ROOT/vice/gtk3_sym_us_local.vkm" \
  -acia1 \
  -acia1mode 1 \
  -acia1base 0xde00 \
  -myaciadev 0 \
  -rsdev1baud 9600 \
  -rsdev1 "|${ROOT}/scripts/rs232_stdio_harness.sh"
