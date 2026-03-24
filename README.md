# c64claw

`c64claw` is an assembly-first Commodore 64 terminal frontend for OpenClaw, built and tested against VICE.

## Status

Current repo state:

- phase 1 local PETSCII UI is working
- phase 2 static host harness over SwiftLink/ACIA is working on this machine through the socket-backed VICE path
- boot now uses a multicolor OpenClaw splash derived from the official pixel lobster asset

The current app includes:

- multicolor startup splash
- transcript area, status row, and command buffer
- local commands: `HELP`, `ABOUT`, `CLEAR`
- static host responses with a framed serial protocol
- keyboard diagnostics and repeatable VICE verification scripts

## Tooling

- assembler: repo-local `64tass`
- emulator: `x64sc`
- host harness: Node.js
- build system: `make`

Keyboard input is pinned to repo-local VICE config so runs are deterministic on this machine:

- `vice/c64sc-local.cfg`
- `vice/gtk3_sym_us_local.vkm`

## Quick Start

Build the UI PRG:

```bash
make build
```

Run the local UI:

```bash
make run-ui
```

Run phase 2 with the static harness:

Terminal 1:

```bash
make run-harness
```

Terminal 2:

```bash
make run-phase2
```

## Useful Commands

- `make build-phase2` builds the phase-2 PRG
- `make run-kbd-diag` runs the standalone CIA keyboard diagnostic
- `make screenshot` captures the UI shell to `build/vice-ui.png`
- `make verify-input` verifies local input submission
- `make verify-editor` verifies cursor editing behavior
- `make verify-scroll` verifies transcript scrolling
- `make verify-phase2` verifies the socket-backed phase-2 handshake path

## Repo Layout

- `src/` contains the 6502 assembly sources
- `host/` contains the static harness and protocol code
- `scripts/` contains bootstrap, run, verification, and asset-generation scripts
- `vice/` contains pinned VICE config and keymap files

## Next Step

Phase 3 will replace the static harness provider with an OpenClaw-backed adapter while keeping the C64-side protocol shape intact.
