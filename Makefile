ROOT := $(CURDIR)
BUILD_DIR := $(ROOT)/build
TOOLS_DIR := $(ROOT)/tools
TOOLS_BIN_DIR := $(TOOLS_DIR)/bin
TOOLS_SRC_DIR := $(TOOLS_DIR)/src
TASS_VERSION := 1.59.3120
TASS_BIN := $(TOOLS_BIN_DIR)/64tass
PROGRAM := $(BUILD_DIR)/c64claw-ui.prg
LISTING := $(BUILD_DIR)/c64claw-ui.lst
PHASE2_PROGRAM := $(BUILD_DIR)/c64claw-phase2.prg
PHASE2_LISTING := $(BUILD_DIR)/c64claw-phase2.lst
DIAG_PROGRAM := $(BUILD_DIR)/keyboard-diag.prg
DIAG_LISTING := $(BUILD_DIR)/keyboard-diag.lst
VICE_SCREENSHOT := $(BUILD_DIR)/vice-ui.png
VICE_INPUT_SCREENSHOT := $(BUILD_DIR)/vice-input-verify.png
VICE_EDITOR_SCREENSHOT := $(BUILD_DIR)/vice-editor-verify.png
VICE_SCROLL_SCREENSHOT := $(BUILD_DIR)/vice-scroll-verify.png
VICE_PHASE2_SCREENSHOT := $(BUILD_DIR)/vice-phase2-verify.png

.PHONY: all build build-phase2 build-diag bootstrap-64tass run-ui run-kbd-diag run-harness run-phase2 run-phase2-socket screenshot verify-input verify-editor verify-scroll verify-phase2 verify-phase2-socket clean

all: build

build: $(PROGRAM)

build-phase2: $(PHASE2_PROGRAM)

bootstrap-64tass: $(TASS_BIN)

$(TASS_BIN):
	mkdir -p "$(TOOLS_BIN_DIR)" "$(TOOLS_SRC_DIR)"
	"$(ROOT)/scripts/bootstrap_64tass.sh" "$(TASS_VERSION)" "$(TOOLS_SRC_DIR)" "$(TOOLS_BIN_DIR)"

$(PROGRAM): $(TASS_BIN) $(ROOT)/src/ui.asm $(ROOT)/src/main.asm
	mkdir -p "$(BUILD_DIR)"
	"$(TASS_BIN)" --cbm-prg --vice-labels -L "$(LISTING)" -o "$(PROGRAM)" "$(ROOT)/src/ui.asm"

$(PHASE2_PROGRAM): $(TASS_BIN) $(ROOT)/src/phase2.asm $(ROOT)/src/main.asm
	mkdir -p "$(BUILD_DIR)"
	"$(TASS_BIN)" --cbm-prg --vice-labels -L "$(PHASE2_LISTING)" -o "$(PHASE2_PROGRAM)" "$(ROOT)/src/phase2.asm"

$(DIAG_PROGRAM): $(TASS_BIN) $(ROOT)/src/keyboard_diag.asm
	mkdir -p "$(BUILD_DIR)"
	"$(TASS_BIN)" --cbm-prg --vice-labels -L "$(DIAG_LISTING)" -o "$(DIAG_PROGRAM)" "$(ROOT)/src/keyboard_diag.asm"

build-diag: $(DIAG_PROGRAM)

run-ui: $(PROGRAM)
	"$(ROOT)/scripts/run_vice_ui.sh" "$(PROGRAM)"

run-kbd-diag: $(DIAG_PROGRAM)
	"$(ROOT)/scripts/run_vice_diag.sh" "$(DIAG_PROGRAM)"

run-harness:
	"$(ROOT)/scripts/run_harness.sh"

run-phase2: $(PHASE2_PROGRAM)
	"$(ROOT)/scripts/run_vice_phase2.sh" "$(PHASE2_PROGRAM)"

run-phase2-socket: $(PHASE2_PROGRAM)
	"$(ROOT)/scripts/run_vice_phase2_socket.sh" "$(PHASE2_PROGRAM)"

screenshot: $(PROGRAM)
	mkdir -p "$(BUILD_DIR)"
	x64sc -silent -default -addconfig "$(ROOT)/vice/c64sc-local.cfg" -sounddev dummy \
		-keyboardmapping 0 -keymap 0 -symkeymap "$(ROOT)/vice/gtk3_sym_us_local.vkm" \
		-autostart "$(PROGRAM)" -autostartprgmode 1 -autostart-warp \
		-keybuf "run\r" -keybuf-delay 4 -limitcycles 8000000 -exitscreenshot "$(VICE_SCREENSHOT)" || \
		test -f "$(VICE_SCREENSHOT)"

verify-input: $(PROGRAM)
	mkdir -p "$(BUILD_DIR)"
	"$(ROOT)/scripts/verify_input.sh" "$(PROGRAM)" "HELLO\\x0d" "$(VICE_INPUT_SCREENSHOT)"

verify-editor: $(PROGRAM)
	mkdir -p "$(BUILD_DIR)"
	"$(ROOT)/scripts/verify_input.sh" "$(PROGRAM)" "HELO\\x9d\\x9dL\\x0d" "$(VICE_EDITOR_SCREENSHOT)"

verify-scroll: $(PROGRAM)
	mkdir -p "$(BUILD_DIR)"
	"$(ROOT)/scripts/verify_input.sh" "$(PROGRAM)" "ONE\\x0dTWO\\x0dTHREE\\x0dFOUR\\x0dFIVE\\x0dSIX\\x0dSEVEN\\x0dEIGHT\\x0dNINE\\x0d" "$(VICE_SCROLL_SCREENSHOT)"

verify-phase2: $(PHASE2_PROGRAM)
	mkdir -p "$(BUILD_DIR)"
	"$(ROOT)/scripts/verify_phase2.sh" "$(PHASE2_PROGRAM)" "PING\\x0d" "$(VICE_PHASE2_SCREENSHOT)"

verify-phase2-socket: $(PHASE2_PROGRAM)
	mkdir -p "$(BUILD_DIR)"
	"$(ROOT)/scripts/verify_phase2_socket.sh" "$(PHASE2_PROGRAM)" "PING\\x0d" "$(VICE_PHASE2_SCREENSHOT)"

clean:
	rm -rf "$(BUILD_DIR)"
