; c64claw terminal core
; PETSCII UI with optional SwiftLink static harness support

SCREEN_RAM         = $0400
COLOR_RAM          = $d800
BORDER_COLOR       = $d020
BACKGROUND_COLOR   = $d021
TEXT_COLOR         = $0286
RASTER_LINE        = $d012
VIC_CTRL1          = $d011
VIC_CTRL2          = $d016
VIC_MEMPTR         = $d018
CIA2_PRA           = $dd00
BOOT_SCREEN_RAM    = $4400
BOOT_BITMAP_RAM    = $6000

ACIA_DATA          = $de00
ACIA_STATUS        = $de01
ACIA_COMMAND       = $de02
ACIA_CONTROL       = $de03

CIA1_PRA           = $dc00
CIA1_PRB           = $dc01
CIA1_DDRA          = $dc02
CIA1_DDRB          = $dc03

ACIA_STATUS_DSR    = $40
ACIA_STATUS_DCD    = $20
ACIA_STATUS_TDRE   = $10
ACIA_STATUS_RDRF   = $08

ACIA_COMMAND_INIT  = $0b
ACIA_CONTROL_INIT  = $1e

KERNAL_CHROUT      = $ffd2
KERNAL_GETIN       = $ffe4
KERNAL_CLRCHN      = $ffcc
KERNAL_CINT        = $ff81
KERNAL_IOINIT      = $ff84
KERNAL_RESTORE     = $ff8a
NO_KEY_CODE        = $40

ZP_STRING_PTR      = $02
ZP_DEST_PTR        = $04
ZP_SOURCE_PTR      = $06
ZP_COLOR_PTR       = $08

COLOR_BLACK        = $00
COLOR_BLUE         = $06
COLOR_YELLOW       = $07
COLOR_LIGHT_GREY   = $0f

TRANSCRIPT_START   = 4
TRANSCRIPT_ROWS    = 14
INPUT_MAX_LEN      = 38
STATUS_MAX_LEN     = 39
FRAME_PAYLOAD_MAX  = 40

FRAME_MAGIC_1      = $a5
FRAME_MAGIC_2      = $5a
FRAME_VERSION      = $01
MSG_HELLO          = $01
MSG_HELLO_ACK      = $02
MSG_INPUT_LINE     = $03
MSG_OUTPUT_TEXT    = $04
MSG_STATUS_TEXT    = $05
MSG_ERROR_TEXT     = $06
MSG_PING           = $07
MSG_PONG           = $08

KEY_RETURN         = $0d
KEY_CURSOR_DOWN    = $11
KEY_DELETE         = $14
KEY_CURSOR_RIGHT   = $1d
KEY_CURSOR_UP      = $91
KEY_HOME           = $13
KEY_END            = $94
KEY_CLEAR          = $93
KEY_CURSOR_LEFT    = $9d

* = $0801

        .word basic_next
        .word 10
        .byte $9e
        .text "2061"
        .byte 0
basic_next
        .word 0

start
        jsr KERNAL_IOINIT
        jsr KERNAL_RESTORE
        jsr KERNAL_CINT
        jsr KERNAL_CLRCHN
        lda #$8e
        jsr KERNAL_CHROUT
        lda #COLOR_BLACK
        sta BORDER_COLOR
        lda #COLOR_BLUE
        sta BACKGROUND_COLOR
        lda #COLOR_LIGHT_GREY
        sta TEXT_COLOR

        jsr save_vic_state
        jsr show_boot_screen
        jsr boot_delay
        jsr restore_vic_text_mode
        jsr init_state
        .if ENABLE_ACIA
        jsr acia_init
        .endif
        jsr draw_shell

main_loop
        .if ENABLE_ACIA
        jsr acia_service
        .endif
        jsr poll_keyboard
        jsr animate_thinking
        jsr wait_frame
        jmp main_loop

init_state
        lda #0
        sta input_len
        sta cursor_pos
        sta transcript_line
        sta host_connected
        sta tx_seq
        sta rx_state
        lda #0
        sta hello_retry_lo
        sta hello_retry_hi
        lda #NO_KEY_CODE
        sta last_keycode
        jsr reset_input_buffer
        ldx #<status_waiting
        ldy #>status_waiting
        jsr set_status_text
        rts

show_boot_screen
        jsr enter_boot_bitmap_mode
        jsr load_boot_bitmap
        rts

boot_delay
        lda #32
        sta boot_delay_hi
        lda #0
        sta boot_delay_lo
boot_delay_loop
        ldy #$ff
boot_delay_inner
        dey
        bne boot_delay_inner
        dec boot_delay_lo
        lda boot_delay_lo
        cmp #$ff
        bne boot_delay_loop
        dec boot_delay_hi
        lda boot_delay_hi
        bne boot_delay_loop
        rts

save_vic_state
        lda VIC_CTRL1
        sta saved_vic_ctrl1
        lda VIC_CTRL2
        sta saved_vic_ctrl2
        lda VIC_MEMPTR
        sta saved_vic_memptr
        lda CIA2_PRA
        sta saved_cia2_pra
        rts

enter_boot_bitmap_mode
        lda saved_cia2_pra
        and #$fc
        ora #$02
        sta CIA2_PRA
        lda #$3b
        sta VIC_CTRL1
        lda #$18
        sta VIC_CTRL2
        lda #$18
        sta VIC_MEMPTR
        lda #COLOR_BLUE
        sta BACKGROUND_COLOR
        lda #COLOR_BLUE
        sta BORDER_COLOR
        rts

restore_vic_text_mode
        lda saved_cia2_pra
        sta CIA2_PRA
        lda saved_vic_ctrl1
        sta VIC_CTRL1
        lda saved_vic_ctrl2
        sta VIC_CTRL2
        lda saved_vic_memptr
        sta VIC_MEMPTR
        rts

load_boot_bitmap
        lda #<boot_bitmap_data
        sta ZP_SOURCE_PTR
        lda #>boot_bitmap_data
        sta ZP_SOURCE_PTR+1
        lda #<BOOT_BITMAP_RAM
        sta ZP_DEST_PTR
        lda #>BOOT_BITMAP_RAM
        sta ZP_DEST_PTR+1
        ldx #31
        jsr copy_full_pages
        ldy #0
copy_boot_bitmap_tail
        lda (ZP_SOURCE_PTR),y
        sta (ZP_DEST_PTR),y
        iny
        cpy #64
        bcc copy_boot_bitmap_tail

        lda #<boot_screen_data
        sta ZP_SOURCE_PTR
        lda #>boot_screen_data
        sta ZP_SOURCE_PTR+1
        lda #<BOOT_SCREEN_RAM
        sta ZP_DEST_PTR
        lda #>BOOT_SCREEN_RAM
        sta ZP_DEST_PTR+1
        ldx #3
        jsr copy_full_pages
        ldy #0
copy_boot_screen_tail
        lda (ZP_SOURCE_PTR),y
        sta (ZP_DEST_PTR),y
        iny
        cpy #232
        bcc copy_boot_screen_tail

        lda #<boot_colorram_data
        sta ZP_SOURCE_PTR
        lda #>boot_colorram_data
        sta ZP_SOURCE_PTR+1
        lda #<COLOR_RAM
        sta ZP_DEST_PTR
        lda #>COLOR_RAM
        sta ZP_DEST_PTR+1
        ldx #3
        jsr copy_full_pages
        ldy #0
copy_boot_colorram_tail
        lda (ZP_SOURCE_PTR),y
        sta (ZP_DEST_PTR),y
        iny
        cpy #232
        bcc copy_boot_colorram_tail
        rts

copy_full_pages
        ldy #0
copy_full_pages_loop
        lda (ZP_SOURCE_PTR),y
        sta (ZP_DEST_PTR),y
        iny
        bne copy_full_pages_loop
        inc ZP_SOURCE_PTR+1
        inc ZP_DEST_PTR+1
        dex
        bne copy_full_pages
        rts

draw_shell
        jsr clear_screen
        jsr colorize_screen
        jsr draw_title_bar
        jsr draw_transcript_frame
        jsr draw_footer_rows
        jsr update_status_display
        jsr update_prompt_label
        jsr render_input_line
        jsr append_system_line_ready
        jsr append_system_line_hint
        rts

colorize_screen
        lda #COLOR_LIGHT_GREY
        ldx #0
color_loop
        sta COLOR_RAM,x
        sta COLOR_RAM+$100,x
        sta COLOR_RAM+$200,x
        sta COLOR_RAM+$300,x
        inx
        bne color_loop
        rts

draw_title_bar
        lda #0
        sta draw_row
        lda #0
        sta draw_col
        ldx #<title_bar
        ldy #>title_bar
        jsr draw_string

        lda #1
        sta draw_row
        lda #0
        sta draw_col
        ldx #<title_rule
        ldy #>title_rule
        jsr draw_string
        rts

draw_transcript_frame
        lda #2
        sta draw_row
        lda #0
        sta draw_col
        ldx #<transcript_rule
        ldy #>transcript_rule
        jsr draw_string

        lda #3
        sta draw_row
        lda #0
        sta draw_col
        ldx #<transcript_label
        ldy #>transcript_label
        jsr draw_string
        rts

draw_footer_rows
        lda #18
        sta draw_row
        lda #0
        sta draw_col
        ldx #<debug_blank
        ldy #>debug_blank
        jsr draw_string

        lda #19
        sta draw_row
        lda #0
        sta draw_col
        ldx #<status_rule
        ldy #>status_rule
        jsr draw_string

        lda #21
        sta draw_row
        lda #0
        sta draw_col
        ldx #<prompt_label
        ldy #>prompt_label
        jsr draw_string

        lda #22
        sta draw_row
        lda #0
        sta draw_col
        ldx #<input_rule
        ldy #>input_rule
        jsr draw_string

        lda #24
        sta draw_row
        lda #0
        sta draw_col
        ldx #<help_row
        ldy #>help_row
        jsr draw_string
        jsr update_debug_display
        rts

update_status_display
        lda #20
        sta draw_row
        lda #0
        sta draw_col
        ldx #<status_clear
        ldy #>status_clear
        jsr draw_string
        lda #20
        sta draw_row
        lda #0
        sta draw_col
        ldx #<status_buffer
        ldy #>status_buffer
        jsr draw_string
        rts

update_prompt_label
        lda #21
        sta draw_row
        lda #0
        sta draw_col
        ldx #<prompt_label
        ldy #>prompt_label
        jsr draw_string
        rts

update_debug_display
        lda #18
        sta draw_row
        lda #0
        sta draw_col
        ldx #<debug_blank
        ldy #>debug_blank
        jsr draw_string

        lda #'K'
        sta debug_line+0
        lda #'C'
        sta debug_line+1
        lda #':'
        sta debug_line+2
        lda debug_keycode
        jsr byte_to_hex_chars
        sta debug_line+3
        stx debug_line+4

        lda #' '
        sta debug_line+5
        lda #'G'
        sta debug_line+6
        lda #'I'
        sta debug_line+7
        lda #':'
        sta debug_line+8
        lda debug_getin
        jsr byte_to_hex_chars
        sta debug_line+9
        stx debug_line+10

        lda #' '
        sta debug_line+11
        lda #'S'
        sta debug_line+12
        lda #'R'
        sta debug_line+13
        lda #'C'
        sta debug_line+14
        lda #':'
        sta debug_line+15
        lda debug_source
        sta debug_line+16

        lda #' '
        sta debug_line+17
        lda #'F'
        sta debug_line+18
        lda #'N'
        sta debug_line+19
        lda #':'
        sta debug_line+20
        lda debug_final
        jsr byte_to_hex_chars
        sta debug_line+21
        stx debug_line+22

        lda #' '
        sta debug_line+23
        lda #'C'
        sta debug_line+24
        lda #'H'
        sta debug_line+25
        lda #':'
        sta debug_line+26
        lda debug_final
        jsr byte_to_char_debug
        sta debug_line+27

        lda #18
        sta draw_row
        lda #0
        sta draw_col
        ldx #<debug_line
        ldy #>debug_line
        jsr draw_string
        rts

byte_to_hex_chars
        pha
        lsr
        lsr
        lsr
        lsr
        jsr nibble_to_hex
        tay
        pla
        and #$0f
        jsr nibble_to_hex
        tax
        tya
        rts

nibble_to_hex
        and #$0f
        cmp #$0a
        bcc nibble_digit
        clc
        adc #'A'-10
        rts
nibble_digit
        clc
        adc #'0'
        rts

byte_to_char_debug
        beq byte_to_char_none
        cmp #' '
        bcc byte_to_char_none
        cmp #'~'+1
        bcs byte_to_char_none
        rts
byte_to_char_none
        lda #'.'
        rts

render_input_line
        lda #23
        sta draw_row
        lda #0
        sta draw_col
        ldx #<input_blank
        ldy #>input_blank
        jsr draw_string

        lda #23
        sta draw_row
        lda #0
        sta draw_col
        ldx #<input_prefix
        ldy #>input_prefix
        jsr draw_string

        ldx #0
render_input_chars
        cpx input_len
        bcs render_cursor
        txa
        clc
        adc #4
        sta draw_col
        lda #23
        sta draw_row
        txa
        pha
        lda input_buffer,x
        jsr draw_char_a
        pla
        tax
        inx
        bne render_input_chars

render_cursor
        lda #23
        sta draw_row
        lda cursor_pos
        clc
        adc #4
        sta draw_col
        ldx draw_row
        lda row_color_lo,x
        clc
        adc draw_col
        sta ZP_COLOR_PTR
        lda row_color_hi,x
        adc #0
        sta ZP_COLOR_PTR+1
        lda #COLOR_YELLOW
        ldy #0
        sta (ZP_COLOR_PTR),y
        rts

poll_keyboard
        jsr KERNAL_GETIN
        sta debug_getin
        sta debug_final
        beq poll_keyboard_none
        lda #'G'
        sta debug_source
        lda #NO_KEY_CODE
        sta debug_keycode
        lda debug_getin
        bne dispatch_key
poll_keyboard_none
        lda #'N'
        sta debug_source
        lda #NO_KEY_CODE
        sta debug_keycode
        lda #0
dispatch_key
        sta debug_final
        bne key_dispatch_check_return
        jmp no_key
key_dispatch_check_return
        cmp #KEY_RETURN
        bne key_dispatch_check_delete
        jmp on_return
key_dispatch_check_delete
        cmp #KEY_DELETE
        bne key_dispatch_check_left
        jmp on_delete
key_dispatch_check_left
        cmp #KEY_CURSOR_LEFT
        bne key_dispatch_check_right
        jmp on_left
key_dispatch_check_right
        cmp #KEY_CURSOR_RIGHT
        bne key_dispatch_check_home
        jmp on_right
key_dispatch_check_home
        cmp #KEY_HOME
        bne key_dispatch_check_end
        jmp on_home
key_dispatch_check_end
        cmp #KEY_END
        bne key_dispatch_check_clear
        jmp on_end
key_dispatch_check_clear
        cmp #KEY_CLEAR
        bne key_dispatch_check_down
        jmp on_clear
key_dispatch_check_down
        cmp #KEY_CURSOR_DOWN
        bne key_dispatch_check_up
        jmp no_key
key_dispatch_check_up
        cmp #KEY_CURSOR_UP
        bne key_dispatch_printable
        jmp no_key
key_dispatch_printable
        jsr handle_printable
        rts

poll_live_keyboard
        lda #$ff
        sta CIA1_DDRA
        lda #$00
        sta CIA1_DDRB
        ldx #0
poll_live_row_loop
        lda keyboard_scan_masks,x
        sta CIA1_PRA
        lda CIA1_PRB
        cmp #$ff
        bne poll_live_row_found
        inx
        cpx #8
        bcc poll_live_row_loop
        lda #$ff
        sta CIA1_PRA
        lda #NO_KEY_CODE
        sta debug_keycode
        sta last_keycode
        lda #'N'
        sta debug_source
        lda #0
        rts
poll_live_row_found
        sta scan_row_value
        ldy #0
poll_live_col_loop
        lda scan_row_value
        and keyboard_scan_bits,y
        beq poll_live_col_found
        iny
        cpy #8
        bcc poll_live_col_loop
        lda #$ff
        sta CIA1_PRA
        lda #0
        rts
poll_live_col_found
        lda #$ff
        sta CIA1_PRA
        tya
        clc
        adc keyboard_row_offsets,x
        sta debug_keycode
        cmp last_keycode
        bne poll_live_key_new
        lda #'H'
        sta debug_source
        lda #0
        rts
poll_live_key_new
        sta last_keycode
        tax
        lda #'M'
        sta debug_source
        lda keyboard_code_map,x
        rts

no_key
        jsr update_debug_display
        rts

on_return
        jsr update_debug_display
        jsr submit_input
        rts

on_delete
        lda cursor_pos
        beq no_key
        ldx cursor_pos
delete_shift
        dex
        cpx input_len
        bcs delete_done
        lda input_buffer+1,x
        sta input_buffer,x
        inx
        cpx input_len
        bcc delete_shift
delete_done
        dec input_len
        dec cursor_pos
        jsr render_input_line
        jsr update_debug_display
        rts

on_left
        lda cursor_pos
        beq no_key
        dec cursor_pos
        jsr render_input_line
        jsr update_debug_display
        rts

on_right
        lda cursor_pos
        cmp input_len
        bcs no_key
        inc cursor_pos
        jsr render_input_line
        jsr update_debug_display
        rts

on_home
        lda #0
        sta cursor_pos
        jsr render_input_line
        jsr update_debug_display
        rts

on_end
        lda input_len
        sta cursor_pos
        jsr render_input_line
        jsr update_debug_display
        rts

on_clear
        jsr reset_input_buffer
        jsr render_input_line
        jsr update_debug_display
        rts

handle_printable
        cmp #$01
        bcc check_alpha_printable
        cmp #$1b
        bcc printable_candidate
        cmp #$c1
        bcc check_alpha_printable
        cmp #$db
        bcc printable_candidate
check_alpha_printable
        cmp #'A'
        bcc check_lowercase_printable
        cmp #'Z'+1
        bcc printable_candidate
check_lowercase_printable
        cmp #'a'
        bcc check_symbol_printable
        cmp #'z'+1
        bcc printable_candidate
check_symbol_printable
        cmp #' '
        bcc reject_printable
        cmp #'?'+1
        bcs reject_printable
printable_candidate
        ldx input_len
        cpx #INPUT_MAX_LEN
        bcs reject_printable
        jsr normalize_petscii
        sta key_value
        ldx input_len
insert_shift
        cpx cursor_pos
        beq insert_store
        lda input_buffer-1,x
        sta input_buffer,x
        dex
        jmp insert_shift
insert_store
        ldx cursor_pos
        lda key_value
        sta input_buffer,x
        inc input_len
        inc cursor_pos
        jsr render_input_line
        jsr update_debug_display
        rts

normalize_petscii
        cmp #$01
        bcc normalize_alpha
        cmp #$1b
        bcs normalize_alpha
        clc
        adc #$40
        rts
normalize_alpha
        cmp #$c1
        bcc normalize_lowercase
        cmp #$db
        bcs normalize_lowercase
        and #$7f
        rts
normalize_lowercase
        cmp #'a'
        bcc normalize_done
        cmp #'z'+1
        bcs normalize_done
        and #$df
normalize_done
        rts

reject_printable
        jmp no_key

submit_input
        lda input_len
        bne submit_nonempty
        jsr append_system_line_empty
        rts
submit_nonempty
        jsr copy_input_to_command_line
        jsr dispatch_local_command
        bcs submit_handled
        jsr append_command_line
        lda host_connected
        beq submit_no_host
        jsr start_thinking
        jsr send_input_line_frame
        ldx #<status_sent
        ldy #>status_sent
        jsr set_status_text
        jsr update_status_display
        jmp submit_handled
submit_no_host
        jsr append_system_line_pending
submit_handled
        jsr reset_input_buffer
        jsr render_input_line
        rts

dispatch_local_command
        jsr append_command_line
        jsr match_command_help
        bcc dispatch_check_about
        jsr append_help_line_1
        jsr append_help_line_2
        jsr append_help_line_3
        sec
        rts
dispatch_check_about
        jsr match_command_about
        bcc dispatch_check_clear
        jsr append_about_line_1
        jsr append_about_line_2
        sec
        rts
dispatch_check_clear
        jsr match_command_clear
        bcc dispatch_check_ping
        jsr clear_transcript_area
        lda #0
        sta transcript_line
        jsr append_system_line_cleared
        sec
        rts
dispatch_check_ping
        jsr match_command_ping
        bcc dispatch_no_match
        .if ENABLE_ACIA
        lda host_connected
        beq dispatch_ping_no_host
        jsr start_thinking
        jsr send_ping_frame
        ldx #<status_ping
        ldy #>status_ping
        jsr set_status_text
        jsr update_status_display
        jmp dispatch_ping_done
dispatch_ping_no_host
        jsr append_system_line_pending
dispatch_ping_done
        .else
        jsr append_system_line_pending
        .endif
        sec
        rts
dispatch_no_match
        clc
        rts

match_command_help
        ldx #<cmd_help
        ldy #>cmd_help
        jmp match_command_string

match_command_about
        ldx #<cmd_about
        ldy #>cmd_about
        jmp match_command_string

match_command_clear
        ldx #<cmd_clear
        ldy #>cmd_clear
        jmp match_command_string

match_command_ping
        ldx #<cmd_ping
        ldy #>cmd_ping
        jmp match_command_string

match_command_string
        stx ZP_STRING_PTR
        sty ZP_STRING_PTR+1
        ldy #0
match_loop
        lda (ZP_STRING_PTR),y
        beq match_end
        cpy input_len
        bcs match_fail
        cmp input_buffer,y
        bne match_fail
        iny
        bne match_loop
match_end
        cpy input_len
        bne match_fail
        sec
        rts
match_fail
        clc
        rts

clear_transcript_area
        lda #TRANSCRIPT_START
        sta draw_row
clear_transcript_loop
        lda #0
        sta draw_col
        ldx #<blank_row
        ldy #>blank_row
        jsr draw_string
        inc draw_row
        lda draw_row
        cmp #TRANSCRIPT_START+TRANSCRIPT_ROWS
        bcc clear_transcript_loop
        rts

acia_init
        lda #0
        sta ACIA_STATUS
        lda #ACIA_COMMAND_INIT
        sta ACIA_COMMAND
        lda #ACIA_CONTROL_INIT
        sta ACIA_CONTROL
        rts

acia_service
        jsr acia_poll
        lda host_connected
        bne acia_service_done
        lda hello_retry_lo
        ora hello_retry_hi
        beq acia_send_hello
        lda hello_retry_lo
        bne acia_retry_dec_lo
        dec hello_retry_hi
acia_retry_dec_lo
        dec hello_retry_lo
        jmp acia_service_done
acia_send_hello
        jsr send_hello_frame
        lda #50
        sta hello_retry_lo
        lda #0
        sta hello_retry_hi
        ldx #<status_hello
        ldy #>status_hello
        jsr set_status_text
        jsr update_status_display
acia_service_done
        rts

wait_frame
wait_frame_bottom
        .if ENABLE_ACIA
        jsr acia_poll
        .endif
        lda RASTER_LINE
        cmp #$ff
        bne wait_frame_bottom
wait_frame_top
        .if ENABLE_ACIA
        jsr acia_poll
        .endif
        lda RASTER_LINE
        bne wait_frame_top
        rts

acia_link_ready
        lda ACIA_STATUS
        and #ACIA_STATUS_DSR | ACIA_STATUS_DCD
        bne acia_link_not_ready
        sec
        rts
acia_link_not_ready
        clc
        rts

acia_poll
        lda ACIA_STATUS
        and #ACIA_STATUS_RDRF
        beq acia_poll_done
acia_poll_loop
        lda ACIA_DATA
        jsr protocol_receive_byte
        lda ACIA_STATUS
        and #ACIA_STATUS_RDRF
        bne acia_poll_loop
acia_poll_done
        rts

send_hello_frame
        lda #MSG_HELLO
        sta frame_type
        lda #<hello_payload
        sta frame_ptr_lo
        lda #>hello_payload
        sta frame_ptr_hi
        lda #3
        sta frame_length
        jmp send_frame

send_input_line_frame
        lda #MSG_INPUT_LINE
        sta frame_type
        lda #<input_buffer
        sta frame_ptr_lo
        lda #>input_buffer
        sta frame_ptr_hi
        lda input_len
        sta frame_length
        jmp send_frame

send_ping_frame
        lda #MSG_PING
        sta frame_type
        lda #<ping_payload
        sta frame_ptr_lo
        lda #>ping_payload
        sta frame_ptr_hi
        lda #4
        sta frame_length
        jmp send_frame

send_pong_frame
        lda #MSG_PONG
        sta frame_type
        lda #<pong_payload
        sta frame_ptr_lo
        lda #>pong_payload
        sta frame_ptr_hi
        lda #4
        sta frame_length
        jmp send_frame

send_frame
        lda #FRAME_MAGIC_1
        jsr acia_write_byte
        lda #FRAME_MAGIC_2
        jsr acia_write_byte
        lda #FRAME_VERSION
        sta frame_checksum
        jsr acia_write_byte
        lda frame_type
        jsr frame_write_checked
        lda tx_seq
        jsr frame_write_checked
        lda frame_length
        jsr frame_write_checked
        lda #0
        jsr frame_write_checked
        lda frame_ptr_lo
        sta ZP_SOURCE_PTR
        lda frame_ptr_hi
        sta ZP_SOURCE_PTR+1
        ldy #0
send_frame_payload_loop
        cpy frame_length
        bcs send_frame_tail
        lda (ZP_SOURCE_PTR),y
        jsr frame_write_checked
        iny
        bne send_frame_payload_loop
send_frame_tail
        lda frame_checksum
        jsr acia_write_byte
        inc tx_seq
        rts

frame_write_checked
        pha
        eor frame_checksum
        sta frame_checksum
        pla
        jmp acia_write_byte

acia_write_byte
        pha
acia_wait_tdre
        lda ACIA_STATUS
        and #ACIA_STATUS_TDRE
        beq acia_wait_tdre
        pla
        sta ACIA_DATA
        rts

protocol_receive_byte
        ldx rx_state
        cpx #0
        bne rx_check_state_1
        jmp rx_state_0
rx_check_state_1
        cpx #1
        bne rx_check_state_2
        jmp rx_state_1
rx_check_state_2
        cpx #2
        bne rx_check_state_3
        jmp rx_state_2
rx_check_state_3
        cpx #3
        bne rx_check_state_4
        jmp rx_state_3
rx_check_state_4
        cpx #4
        bne rx_check_state_5
        jmp rx_state_4
rx_check_state_5
        cpx #5
        bne rx_check_state_6
        jmp rx_state_5
rx_check_state_6
        cpx #6
        bne rx_check_state_7
        jmp rx_state_6
rx_check_state_7
        cpx #7
        bne rx_check_state_8
        jmp rx_state_7
rx_check_state_8
        jmp rx_state_8

rx_state_0
        cmp #FRAME_MAGIC_1
        beq rx_state_0_match
        rts
rx_state_0_match
        lda #1
        sta rx_state
        rts

rx_state_1
        cmp #FRAME_MAGIC_2
        beq rx_magic2_ok
        jmp rx_reset_then_maybe_magic1
rx_after_reset_magic1
        cmp #FRAME_MAGIC_1
        beq rx_after_reset_match
        rts
rx_after_reset_match
        lda #1
        sta rx_state
        rts
rx_magic2_ok
        lda #2
        sta rx_state
        rts

rx_state_2
        cmp #FRAME_VERSION
        beq rx_version_match
        jmp rx_reset
rx_version_match
        sta rx_checksum
        lda #3
        sta rx_state
        rts

rx_state_3
        sta rx_type
        eor rx_checksum
        sta rx_checksum
        lda #4
        sta rx_state
        rts

rx_state_4
        sta rx_seq
        eor rx_checksum
        sta rx_checksum
        lda #5
        sta rx_state
        rts

rx_state_5
        sta rx_length
        eor rx_checksum
        sta rx_checksum
        lda #6
        sta rx_state
        rts

rx_state_6
        pha
        eor rx_checksum
        sta rx_checksum
        pla
        cmp #0
        bne rx_reset
        lda rx_length
        cmp #FRAME_PAYLOAD_MAX+1
        bcs rx_reset
        lda #0
        sta rx_index
        lda rx_length
        beq rx_ready_for_checksum
        lda #7
        sta rx_state
        rts
rx_ready_for_checksum
        lda #8
        sta rx_state
        rts

rx_state_7
        ldy rx_index
        sta rx_payload,y
        eor rx_checksum
        sta rx_checksum
        inc rx_index
        lda rx_index
        cmp rx_length
        bcc rx_return
        lda #8
        sta rx_state
        rts

rx_state_8
        cmp rx_checksum
        bne rx_reset
        jsr dispatch_received_frame
rx_reset
        lda #0
        sta rx_state
rx_return
        rts

rx_reset_then_maybe_magic1
        lda #0
        sta rx_state
        jmp rx_after_reset_magic1

dispatch_received_frame
        lda thinking_active
        beq dispatch_received_frame_ready
        jsr stop_thinking
dispatch_received_frame_ready
        ldy rx_length
        lda #0
        sta rx_payload,y
        lda rx_type
        cmp #MSG_HELLO_ACK
        beq rx_handle_hello_ack
        cmp #MSG_OUTPUT_TEXT
        beq rx_handle_output
        cmp #MSG_STATUS_TEXT
        beq rx_handle_status
        cmp #MSG_ERROR_TEXT
        beq rx_handle_output
        cmp #MSG_PING
        beq rx_handle_ping
        cmp #MSG_PONG
        beq rx_handle_pong
        rts

rx_handle_hello_ack
        lda #1
        sta host_connected
        ldx #<status_connected
        ldy #>status_connected
        jsr set_status_text
        jsr update_status_display
        jsr append_system_line_connected
        rts

rx_handle_output
        ldx #<rx_payload
        ldy #>rx_payload
        jsr append_line
        rts

rx_handle_status
        ldx #<rx_payload
        ldy #>rx_payload
        jsr set_status_text
        jsr update_status_display
        rts

rx_handle_ping
        jsr send_pong_frame
        rts

rx_handle_pong
        ldx #<status_pong
        ldy #>status_pong
        jsr set_status_text
        jsr update_status_display
        rts

set_status_text
        stx ZP_STRING_PTR
        sty ZP_STRING_PTR+1
        ldy #0
set_status_copy_loop
        lda (ZP_STRING_PTR),y
        beq set_status_pad
        sta status_buffer,y
        iny
        cpy #STATUS_MAX_LEN
        bcc set_status_copy_loop
set_status_pad
        cpy #STATUS_MAX_LEN
        bcs set_status_done
        lda #' '
set_status_pad_loop
        sta status_buffer,y
        iny
        cpy #STATUS_MAX_LEN
        bcc set_status_pad_loop
set_status_done
        lda #0
        sta status_buffer+STATUS_MAX_LEN
        rts

copy_input_to_command_line
        ldx #0
copy_command_loop
        cpx input_len
        bcs copy_command_done
        lda input_buffer,x
        sta command_line+4,x
        inx
        bne copy_command_loop
copy_command_done
        lda #0
        sta command_line+4,x
        rts

reset_input_buffer
        lda #0
        sta input_len
        sta cursor_pos
        ldx #0
reset_input_loop
        sta input_buffer,x
        inx
        cpx #INPUT_MAX_LEN
        bcc reset_input_loop
        rts

append_command_line
        ldx #<command_line
        ldy #>command_line
        jsr append_line
        ldx #4
clear_command_tail
        lda #0
        sta command_line,x
        inx
        cpx #INPUT_MAX_LEN+4
        bcc clear_command_tail
        rts

append_system_line_ready
        ldx #<line_ready
        ldy #>line_ready
        jmp append_line

append_system_line_hint
        ldx #<line_hint
        ldy #>line_hint
        jmp append_line

append_system_line_pending
        ldx #<line_pending
        ldy #>line_pending
        jmp append_line

append_system_line_empty
        ldx #<line_empty
        ldy #>line_empty
        jmp append_line

append_system_line_connected
        ldx #<line_connected
        ldy #>line_connected
        jmp append_line

append_system_line_cleared
        ldx #<line_cleared
        ldy #>line_cleared
        jmp append_line

append_help_line_1
        ldx #<line_help_1
        ldy #>line_help_1
        jmp append_line

append_help_line_2
        ldx #<line_help_2
        ldy #>line_help_2
        jmp append_line

append_help_line_3
        ldx #<line_help_3
        ldy #>line_help_3
        jmp append_line

append_about_line_1
        ldx #<line_about_1
        ldy #>line_about_1
        jmp append_line

append_about_line_2
        ldx #<line_about_2
        ldy #>line_about_2
        jmp append_line

start_thinking
        lda thinking_active
        bne start_thinking_done
        lda #0
        sta thinking_phase
        sta thinking_tick
        lda transcript_line
        sta thinking_row
        ldx #<line_thinking_0
        ldy #>line_thinking_0
        jsr append_line
        lda #1
        sta thinking_active
start_thinking_done
        rts

stop_thinking
        lda thinking_active
        beq stop_thinking_done
        lda thinking_row
        clc
        adc #TRANSCRIPT_START
        sta draw_row
        lda #0
        sta draw_col
        ldx #<blank_row
        ldy #>blank_row
        jsr draw_string
        lda #0
        sta thinking_active
        sta thinking_phase
        sta thinking_tick
stop_thinking_done
        rts

animate_thinking
        lda thinking_active
        beq animate_thinking_done
        inc thinking_tick
        lda thinking_tick
        and #$07
        bne animate_thinking_done
        lda thinking_phase
        clc
        adc #1
        and #$03
        sta thinking_phase
        tax
        lda thinking_line_lo,x
        sta line_ptr_lo
        lda thinking_line_hi,x
        sta line_ptr_hi
        lda thinking_row
        clc
        adc #TRANSCRIPT_START
        sta draw_row
        lda #0
        sta draw_col
        ldx #<blank_row
        ldy #>blank_row
        jsr draw_string
        ldx line_ptr_lo
        ldy line_ptr_hi
        jsr draw_string
animate_thinking_done
        rts

append_line
        stx line_ptr_lo
        sty line_ptr_hi
        lda transcript_line
        cmp #TRANSCRIPT_ROWS
        bcc append_no_scroll
        jsr scroll_transcript
        lda #TRANSCRIPT_ROWS-1
        sta transcript_line
append_no_scroll
        lda transcript_line
        clc
        adc #TRANSCRIPT_START
        sta draw_row
        lda #0
        sta draw_col
        ldx #<blank_row
        ldy #>blank_row
        jsr draw_string
        ldx line_ptr_lo
        ldy line_ptr_hi
        lda transcript_line
        clc
        adc #TRANSCRIPT_START
        sta draw_row
        lda #0
        sta draw_col
        jsr draw_string
        inc transcript_line
        rts

scroll_transcript
        ldx #0
scroll_row_loop
        cpx #TRANSCRIPT_ROWS-1
        bcs clear_last_row
        txa
        clc
        adc #TRANSCRIPT_START+1
        tay
        lda row_screen_lo,y
        sta ZP_SOURCE_PTR
        lda row_screen_hi,y
        sta ZP_SOURCE_PTR+1
        txa
        clc
        adc #TRANSCRIPT_START
        tay
        lda row_screen_lo,y
        sta ZP_DEST_PTR
        lda row_screen_hi,y
        sta ZP_DEST_PTR+1
        ldy #0
scroll_copy_loop
        lda (ZP_SOURCE_PTR),y
        sta (ZP_DEST_PTR),y
        iny
        cpy #40
        bcc scroll_copy_loop
        inx
        jmp scroll_row_loop

clear_last_row
        lda #TRANSCRIPT_START+TRANSCRIPT_ROWS-1
        sta draw_row
        lda #0
        sta draw_col
        ldx #<blank_row
        ldy #>blank_row
        jsr draw_string
        rts

draw_string
        stx ZP_STRING_PTR
        sty ZP_STRING_PTR+1
        ldx draw_row
        lda row_screen_lo,x
        clc
        adc draw_col
        sta ZP_DEST_PTR
        lda row_screen_hi,x
        adc #0
        sta ZP_DEST_PTR+1
        ldy #0
draw_string_loop
        lda (ZP_STRING_PTR),y
        beq draw_string_done
        pha
        tya
        pha
        pla
        tay
        pla
        jsr ascii_to_screen
        sta (ZP_DEST_PTR),y
        iny
        cpy #40
        bcc draw_string_loop
draw_string_done
        rts

draw_char_a
        pha
        ldx draw_row
        lda row_screen_lo,x
        clc
        adc draw_col
        sta ZP_DEST_PTR
        lda row_screen_hi,x
        adc #0
        sta ZP_DEST_PTR+1
        pla
        jsr ascii_to_screen
        ldy #0
        sta (ZP_DEST_PTR),y
        rts

clear_screen
        lda #$20
        ldx #0
clear_loop
        sta SCREEN_RAM,x
        sta SCREEN_RAM+$100,x
        sta SCREEN_RAM+$200,x
        sta SCREEN_RAM+$300,x
        inx
        bne clear_loop
        rts

ascii_to_screen
        cmp #'A'
        bcc ascii_check_digit
        cmp #'Z'+1
        bcs ascii_check_digit
        sec
        sbc #$40
        rts
ascii_check_digit
        cmp #'0'
        bcc ascii_check_space
        cmp #'9'+1
        bcs ascii_check_space
        rts
ascii_check_space
        cmp #' '
        beq ascii_space
        cmp #'-'
        beq ascii_dash
        cmp #'/'
        beq ascii_slash
        cmp #':'
        beq ascii_colon
        cmp #'.'
        beq ascii_period
        cmp #'*'
        beq ascii_asterisk
        cmp #'?'
        beq ascii_question
        lda #$20
        rts
ascii_space
        lda #$20
        rts
ascii_dash
        lda #$2d
        rts
ascii_slash
        lda #$2f
        rts
ascii_colon
        lda #$3a
        rts
ascii_period
        lda #$2e
        rts
ascii_asterisk
        lda #$2a
        rts
ascii_question
        lda #$3f
        rts

row_screen_lo
        .byte <(SCREEN_RAM+00*40), <(SCREEN_RAM+01*40), <(SCREEN_RAM+02*40), <(SCREEN_RAM+03*40), <(SCREEN_RAM+04*40)
        .byte <(SCREEN_RAM+05*40), <(SCREEN_RAM+06*40), <(SCREEN_RAM+07*40), <(SCREEN_RAM+08*40), <(SCREEN_RAM+09*40)
        .byte <(SCREEN_RAM+10*40), <(SCREEN_RAM+11*40), <(SCREEN_RAM+12*40), <(SCREEN_RAM+13*40), <(SCREEN_RAM+14*40)
        .byte <(SCREEN_RAM+15*40), <(SCREEN_RAM+16*40), <(SCREEN_RAM+17*40), <(SCREEN_RAM+18*40), <(SCREEN_RAM+19*40)
        .byte <(SCREEN_RAM+20*40), <(SCREEN_RAM+21*40), <(SCREEN_RAM+22*40), <(SCREEN_RAM+23*40), <(SCREEN_RAM+24*40)

row_screen_hi
        .byte >(SCREEN_RAM+00*40), >(SCREEN_RAM+01*40), >(SCREEN_RAM+02*40), >(SCREEN_RAM+03*40), >(SCREEN_RAM+04*40)
        .byte >(SCREEN_RAM+05*40), >(SCREEN_RAM+06*40), >(SCREEN_RAM+07*40), >(SCREEN_RAM+08*40), >(SCREEN_RAM+09*40)
        .byte >(SCREEN_RAM+10*40), >(SCREEN_RAM+11*40), >(SCREEN_RAM+12*40), >(SCREEN_RAM+13*40), >(SCREEN_RAM+14*40)
        .byte >(SCREEN_RAM+15*40), >(SCREEN_RAM+16*40), >(SCREEN_RAM+17*40), >(SCREEN_RAM+18*40), >(SCREEN_RAM+19*40)
        .byte >(SCREEN_RAM+20*40), >(SCREEN_RAM+21*40), >(SCREEN_RAM+22*40), >(SCREEN_RAM+23*40), >(SCREEN_RAM+24*40)

row_color_lo
        .byte <(COLOR_RAM+00*40), <(COLOR_RAM+01*40), <(COLOR_RAM+02*40), <(COLOR_RAM+03*40), <(COLOR_RAM+04*40)
        .byte <(COLOR_RAM+05*40), <(COLOR_RAM+06*40), <(COLOR_RAM+07*40), <(COLOR_RAM+08*40), <(COLOR_RAM+09*40)
        .byte <(COLOR_RAM+10*40), <(COLOR_RAM+11*40), <(COLOR_RAM+12*40), <(COLOR_RAM+13*40), <(COLOR_RAM+14*40)
        .byte <(COLOR_RAM+15*40), <(COLOR_RAM+16*40), <(COLOR_RAM+17*40), <(COLOR_RAM+18*40), <(COLOR_RAM+19*40)
        .byte <(COLOR_RAM+20*40), <(COLOR_RAM+21*40), <(COLOR_RAM+22*40), <(COLOR_RAM+23*40), <(COLOR_RAM+24*40)

row_color_hi
        .byte >(COLOR_RAM+00*40), >(COLOR_RAM+01*40), >(COLOR_RAM+02*40), >(COLOR_RAM+03*40), >(COLOR_RAM+04*40)
        .byte >(COLOR_RAM+05*40), >(COLOR_RAM+06*40), >(COLOR_RAM+07*40), >(COLOR_RAM+08*40), >(COLOR_RAM+09*40)
        .byte >(COLOR_RAM+10*40), >(COLOR_RAM+11*40), >(COLOR_RAM+12*40), >(COLOR_RAM+13*40), >(COLOR_RAM+14*40)
        .byte >(COLOR_RAM+15*40), >(COLOR_RAM+16*40), >(COLOR_RAM+17*40), >(COLOR_RAM+18*40), >(COLOR_RAM+19*40)
        .byte >(COLOR_RAM+20*40), >(COLOR_RAM+21*40), >(COLOR_RAM+22*40), >(COLOR_RAM+23*40), >(COLOR_RAM+24*40)

title_bar
        .text " C64 OPENCLAW TERMINAL                "
        .byte 0
title_rule
        .text "----------------------------------------"
        .byte 0
transcript_rule
        .text "----------------------------------------"
        .byte 0
transcript_label
        .text "TRANSCRIPT"
        .byte 0
status_rule
        .text "----------------------------------------"
        .byte 0
prompt_label
        .text "COMMAND BUFFER  LOCAL: HELP ABOUT CLEAR"
        .byte 0
input_rule
        .text "----------------------------------------"
        .byte 0
help_row
        .text "DEL BKSP  LEFT RIGHT  HOME  END  RETURN"
        .byte 0
debug_blank
        .text "                                        "
        .byte 0
debug_line
        .text "KC:00 GI:00 SRC:N FN:00 CH:.           "
        .byte 0
status_clear
        .text "                                        "
        .byte 0
input_blank
        .text "                                        "
        .byte 0
input_prefix
        .text "CMD "
        .byte 0
blank_row
        .text "                                        "
        .byte 0
line_ready
        .text "SYSTEM READY"
        .byte 0
line_hint
        .text "TYPE A COMMAND AND PRESS RETURN"
        .byte 0
line_pending
        .text "HOST LINK NOT CONNECTED YET"
        .byte 0
line_empty
        .text "EMPTY COMMAND IGNORED"
        .byte 0
line_connected
        .text "HOST HARNESS CONNECTED"
        .byte 0
line_cleared
        .text "TRANSCRIPT CLEARED"
        .byte 0
line_help_1
        .text "HELP  SHOW LOCAL COMMANDS"
        .byte 0
line_help_2
        .text "ABOUT SHOW PHASE 2 INFO"
        .byte 0
line_help_3
        .text "CLEAR RESET THE TRANSCRIPT WINDOW"
        .byte 0
line_about_1
        .text "PHASE 2 USES SWIFTLINK TO A HOST FIXTURE"
        .byte 0
line_about_2
        .text "OPENCLAW ADAPTER COMES IN PHASE 3"
        .byte 0
line_thinking_0
        .text "THINKING"
        .byte 0
line_thinking_1
        .text "THINKING."
        .byte 0
line_thinking_2
        .text "THINKING.."
        .byte 0
line_thinking_3
        .text "THINKING..."
        .byte 0
status_waiting
        .text "WAITING FOR HOST SOCKET"
        .byte 0
status_hello
        .text "HELLO SENT TO HOST"
        .byte 0
status_connected
        .text "HOST CONNECTED VIA SWIFTLINK"
        .byte 0
status_sent
        .text "SENT COMMAND TO HOST"
        .byte 0
status_ping
        .text "SENT PING FRAME"
        .byte 0
status_pong
        .text "PONG RECEIVED"
        .byte 0
cmd_help
        .text "HELP"
        .byte 0
cmd_about
        .text "ABOUT"
        .byte 0
cmd_clear
        .text "CLEAR"
        .byte 0
cmd_ping
        .text "PING"
        .byte 0
command_line
        .text "CMD "
        .fill INPUT_MAX_LEN, 0
hello_payload
        .byte FRAME_VERSION, 40, 25
ping_payload
        .text "PING"
pong_payload
        .text "PONG"

draw_row
        .byte 0
draw_col
        .byte 0
input_len
        .byte 0
cursor_pos
        .byte 0
transcript_line
        .byte 0
key_value
        .byte 0
host_connected
        .byte 0
hello_retry_lo
        .byte 0
hello_retry_hi
        .byte 0
boot_delay_lo
        .byte 0
boot_delay_hi
        .byte 0
tx_seq
        .byte 0
frame_type
        .byte 0
frame_length
        .byte 0
frame_checksum
        .byte 0
frame_ptr_lo
        .byte 0
frame_ptr_hi
        .byte 0
rx_state
        .byte 0
rx_type
        .byte 0
rx_seq
        .byte 0
rx_length
        .byte 0
rx_index
        .byte 0
rx_checksum
        .byte 0
line_ptr_lo
        .byte 0
line_ptr_hi
        .byte 0
thinking_active
        .byte 0
thinking_row
        .byte 0
thinking_phase
        .byte 0
thinking_tick
        .byte 0
debug_keycode
        .byte 0
debug_getin
        .byte 0
debug_source
        .byte 'N'
debug_final
        .byte 0
scan_row_value
        .byte 0
last_keycode
        .byte NO_KEY_CODE
keyboard_code_map
        .byte KEY_DELETE, KEY_RETURN, KEY_CURSOR_RIGHT, 0, 0, 0, 0, KEY_CURSOR_DOWN
        .byte '3', 'W', 'A', '4', 'Z', 'S', 'E', 0
        .byte '5', 'R', 'D', '6', 'C', 'F', 'T', 'X'
        .byte '7', 'Y', 'G', '8', 'B', 'H', 'U', 'V'
        .byte '9', 'I', 'J', '0', 'M', 'K', 'O', 'N'
        .byte '+', 'P', 'L', '-', '.', ':', 0, ','
        .byte 0, 0, ';', KEY_HOME, 0, '=', 0, '/'
        .byte '1', 0, 0, '2', ' ', 0, 'Q', 0
keyboard_scan_masks
        .byte $fe, $fd, $fb, $f7, $ef, $df, $bf, $7f
keyboard_scan_bits
        .byte $01, $02, $04, $08, $10, $20, $40, $80
keyboard_row_offsets
        .byte 0, 8, 16, 24, 32, 40, 48, 56
thinking_line_lo
        .byte <line_thinking_0, <line_thinking_1, <line_thinking_2, <line_thinking_3
thinking_line_hi
        .byte >line_thinking_0, >line_thinking_1, >line_thinking_2, >line_thinking_3
status_buffer
        .fill STATUS_MAX_LEN, ' '
        .byte 0
input_buffer
        .fill INPUT_MAX_LEN, 0
rx_payload
        .fill FRAME_PAYLOAD_MAX+1, 0
saved_vic_ctrl1
        .byte 0
saved_vic_ctrl2
        .byte 0
saved_vic_memptr
        .byte 0
saved_cia2_pra
        .byte 0
boot_bitmap_data
        .binary "generated/boot_bitmap.bin"
boot_screen_data
        .binary "generated/boot_screen.bin"
boot_colorram_data
        .binary "generated/boot_colorram.bin"
