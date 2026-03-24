# c64claw

Assembly-first Commodore 64 frontend for OpenClaw, developed against VICE on this machine.

## Current Status

Phase 1 is implemented as a local PETSCII terminal shell:

- branded boot splash
- transcript window
- status row
- command buffer
- local command handling for `HELP`, `ABOUT`, and `CLEAR`
- local input submission path verified in VICE

Phase 2 adds a static host harness over VICE SwiftLink/ACIA emulation:

- Node static harness over RS232, with a pipe-backed path as the primary VICE integration and a raw TCP socket path kept for debugging
- framed serial protocol between the C64 app and host
- host handshake, command submission, and transcript/status updates

Keyboard input is pinned to a repo-local VICE setup:

- `vice/c64sc-local.cfg` provides a clean local resource baseline
- `vice/gtk3_sym_us_local.vkm` pins the project to the stock GTK symbolic US map, with room for local overrides if needed
- `run-ui`, `run-kbd-diag`, and phase-2 launchers all use the same config/keymap path

## Tooling

- assembler: repo-local `64tass` bootstrap
- emulator: `x64sc`
- build system: `make`

## Commands

- `make build`
  Builds `build/c64claw-ui.prg`.

- `make build-phase2`
  Builds the phase-2 binary explicitly.

- `make run-ui`
  Launches the UI-only binary in VICE.

- `make run-kbd-diag`
  Launches the standalone CIA keyboard diagnostic.

- `make screenshot`
  Captures the shell UI to `build/vice-ui.png`.

- `make run-harness`
  Starts the static phase-2 host harness.

- `make run-phase2`
  Launches the separate phase-2 binary with SwiftLink/ACIA enabled against the pipe-backed static harness.

- `make run-phase2-socket`
  Launches the C64 UI against the raw TCP socket harness path that is still under investigation in VICE.

- `make verify-input`
  Injects `HELLO` after the shell is live and captures `build/vice-input-verify.png`.

- `make verify-editor`
  Injects an edited command sequence (`HELO`, cursor-left, insert `L`) and captures `build/vice-editor-verify.png`.

- `make verify-scroll`
  Injects enough commands to force transcript scrolling and captures `build/vice-scroll-verify.png`.

- `make verify-phase2`
  Runs the pipe-backed static harness, injects `PING` after the shell is live, and captures `build/vice-phase2-verify.png`.

- `make verify-phase2-socket`
  Runs the raw TCP socket harness path and captures `build/vice-phase2-verify.png`.

## Next Phase

Phase 3 will replace the static harness responses with an OpenClaw-backed adapter.
