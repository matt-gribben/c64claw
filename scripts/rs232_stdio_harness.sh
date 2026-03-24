#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOG_FILE="${C64CLAW_RS232_LOG:-/tmp/c64claw-rs232.log}"

printf '[rs232-wrapper] start %s\n' "$(date -Is)" >>"${LOG_FILE}"

if [[ -n "${C64CLAW_RS232_LOG:-}" ]]; then
  exec node "${ROOT}/host/stdio-harness.js" 2>>"${C64CLAW_RS232_LOG}"
fi

exec node "${ROOT}/host/stdio-harness.js" 2>>"${LOG_FILE}"
