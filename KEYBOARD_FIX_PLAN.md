# Fix C64Claw Keyboard Input on This Machine

## Summary

Restore keyboard input by treating this as a VICE/launcher plus app-regression problem, not just an app-decoding bug.

Decisions locked:
- Target `x64sc` on this machine as the primary emulator path.
- Optimize for a reliable local setup first, not a portable generic launcher.
- Treat the host keyboard layout as `US`.
- Stop relying on the current mixed `SCNKEY`/`GETIN`/debug experiments in the main app.
- Use the standalone keyboard diagnostic as the source of truth, then integrate a proven manual CIA matrix scanner back into the app.

## Implementation Changes

### 1. Stabilize the emulator input path first

- Keep the standalone keyboard diagnostic PRG and make it the mandatory first-stage validation tool.
- Add a repo-local VICE keymap file instead of depending on the stock GTK keymaps.
- Base that file on the stock US positional GTK map, then patch only the broken host-to-C64 mappings observed on this machine.
- Point all local launchers at the repo-local keymap explicitly with `-keymap 3` or `-poskeymap <repo-local-file>` so runs are deterministic.
- Stop switching between multiple stock keymap variants in scripts; pin one launcher strategy and keep it fixed.

### 2. Split phase-1 UI from phase-2 serial execution

- Refactor the C64 build into:
  - a shared core for rendering/input/editor logic
  - a UI-only entrypoint with no ACIA init/service
  - a phase-2 entrypoint with ACIA enabled
- The `run-ui` path must not touch ACIA registers at all.
- The phase-2 path keeps serial code, but frame-paces its main loop and retries `HELLO` on frame timing only.
- This prevents serial work from regressing local keyboard behavior again.

### 3. Replace the current app keyboard path with one proven scanner

- Remove the current hybrid keyboard experiments from the main terminal path once diagnosis is complete.
- Reuse the same manual CIA matrix scanner that passes in the diagnostic PRG.
- Keep a single translation table from matrix position to terminal actions/ASCII:
  - letters `A-Z`
  - digits `0-9`
  - space
  - return
  - delete/backspace
  - cursor left/right and up/down as needed by the editor
  - home
  - punctuation already supported by the terminal UI
- Handle edge-triggered keypresses first; do not depend on KERNAL keyboard buffering for v1.
- If repeat behavior is needed, implement simple app-side repeat later; do not block the fix on full repeat semantics.

### 4. Remove temporary debug scaffolding after validation

- Keep the keyboard diagnostic PRG as a permanent dev tool.
- Remove the temporary in-app debug row from the main terminal once keyboard input is confirmed working.
- Keep only lightweight, non-user-facing debug hooks if needed for future phase-2 serial work.

## Test Plan

### Keyboard diagnostic acceptance

- `make run-kbd-diag` must show matrix changes for:
  - `A`
  - `SPACE`
  - `RETURN`
  - `L`
  - `P`
  - `,`
  - `.`
  - at least one cursor key
- Use the diagnostic to confirm the repo-local keymap is correct before touching terminal acceptance.

### UI-only terminal acceptance

- `make run-ui` must allow live typing in the command line.
- Manual checks:
  - `HELP` appears while typing and submits on Return
  - `ABOUT` and `CLEAR` work
  - Backspace/delete removes characters
  - cursor movement works for the supported editor keys
- Automated checks:
  - keep `make verify-input`
  - keep `make verify-editor`
  - keep `make verify-scroll`

### Phase-2 acceptance after UI is stable

- `make run-phase2-socket` must preserve local typing responsiveness first.
- Only after local typing is stable:
  - verify `HELLO` handshake
  - verify one submitted command reaches the static harness
  - verify one host response appears in the transcript/status area

## Important Interfaces and Artifacts

- Add one repo-local VICE keymap file under the repo and treat it as required local tooling.
- Add separate build/run targets for:
  - UI-only terminal
  - phase-2 terminal
  - keyboard diagnostic
- Shared C64 input logic should expose one internal interface:
  - poll keyboard matrix
  - translate matrix position to terminal action/character
  - feed editor/submit path

## Assumptions

- There is no commit history to recover the earlier working phase-1 build from.
- The failure is reproducible only after VICE/GTK host-key mapping and phase-2 app changes together; both must be addressed.
- Reliable operation on this machine is the priority; generic cross-layout launcher behavior is deferred.
- `x64sc` remains the primary emulator unless the pinned repo-local keymap still fails in the diagnostic, in which case the next plan revision should switch emulator frontend rather than continue editing app input logic.
