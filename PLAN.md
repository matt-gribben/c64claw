# C64 OpenClaw Terminal Plan

## Summary

- Build a pure-assembly C64 terminal app for VICE 3.7.1 on this machine.
- Use `64tass + Make`, with an autostart `.prg` as the primary dev artifact.
- Phase 1 delivers the PETSCII terminal UI only.
- Phase 2 adds host communication through VICE SwiftLink/ACIA emulation over a localhost socket-backed RS232 device.
- Phase 3 keeps the same C64 protocol and swaps the static host harness for an OpenClaw-backed adapter. The exact OpenClaw transport stays deferred by design.

## Implementation Changes

- Create three top-level areas: `src/` for 6502 assembly, `host/` for the Node harness/adapter, and `scripts/` for build and VICE launch helpers.
- Add a repo-local bootstrap step that fetches a pinned `64tass` release if it is not already available; do not depend on a system package manager.
- Add `make` targets for `build`, `run-ui`, `run-harness`, `run-e2e`, and `clean`.

### Phase 1 C64 App

- Build an autostart `.prg` with a minimal BASIC stub that jumps into machine code.
- Use direct screen RAM and color RAM writes for rendering; use KERNAL only for startup/setup and keyboard polling.
- Use a fixed 40x25 layout: title/header row, transcript region, separator/status row, prompt row, input row.
- Start in uppercase/graphics PETSCII mode with a branded boot splash, then transition into the main shell.
- Implement a local transcript buffer, status buffer, prompt buffer, and single-line input editor.
- Support at minimum: character entry, backspace/delete, cursor left/right, home/end, return to submit, and clear-line.

### Phase 2 Serial + Static Harness

- Launch VICE with ACIA enabled in SwiftLink mode at `$DE00`, bound to a localhost socket-backed RS232 device; do not use IP232.
- Use Node.js 22 for the host harness, running as a TCP server that speaks the C64 protocol directly.
- Make the harness fixture-driven: on connect it sends a welcome/status message, and on submitted commands it returns canned multi-line responses and predictable error cases.
- Keep all text payloads terminal-safe: host code transliterates UTF-8 to uppercase ASCII-safe output, and the C64 converts that into screen codes/PETSCII for display.

### Phase 3 OpenClaw Bridge

- Keep the Node TCP server and wire protocol unchanged.
- Replace the static fixture provider with an adapter module that exposes one boundary: submit a command line, receive an async stream of terminal events.
- Limit OpenClaw-specific knowledge to that adapter so phases 1-2 do not need rework when the final integration transport is chosen.

## Interfaces

- Wire protocol frame format: `0xA5 0x5A version type seq len_lo len_hi payload checksum`.
- `version` is fixed at `1` for v1.
- `checksum` is a one-byte XOR of `version`, `type`, `seq`, `len_lo`, `len_hi`, and all payload bytes.
- Receiver behavior: consume by length when framed correctly, and resync by scanning for the two-byte magic header after invalid checksum or impossible length.

### Message Types

- `HELLO` from C64 to host on connect, carrying protocol version and terminal dimensions.
- `HELLO_ACK` from host to C64, carrying protocol confirmation and initial status/prompt text.
- `INPUT_LINE` from C64 to host when the user presses return.
- `OUTPUT_TEXT` from host to C64 for transcript append data.
- `STATUS_TEXT` from host to C64 for status bar updates.
- `PROMPT_TEXT` from host to C64 for prompt-label updates.
- `ERROR_TEXT` from host to C64 for recoverable host-side failures.
- `PING` / `PONG` for link health.

## Test Plan

- Build smoke test: bootstrap toolchain and assemble the `.prg` from a clean checkout.
- UI screenshot test: launch VICE with limited cycles and `-exitscreenshot`, then verify boot splash and shell chrome are present.
- Input test: use VICE `-keybuf` to inject sample commands and verify local editing/submission behavior via screen output.
- Protocol unit tests in Node: frame encode/decode, checksum validation, resync after garbage bytes, and text sanitization.
- Phase 2 end-to-end test: start the Node harness, launch VICE with SwiftLink/socket config, inject a command, and assert the canned response/status update appears on screen.
- Phase 3 acceptance will reuse the same e2e test shape once the OpenClaw adapter transport is chosen.

## Assumptions

- v1 targets VICE only, not physical C64 hardware.
- The primary UX is a command terminal, not a menu-first UI or dashboard.
- The first deliverable is an autostart `.prg`; `d64` packaging can be added later without changing the core architecture.
- OpenClaw integration is intentionally deferred behind the adapter boundary, so the next planning pass can focus only on that transport without revisiting the C64 UI or serial protocol.
