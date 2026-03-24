SCREEN_RAM       = $0400
COLOR_RAM        = $d800
BORDER_COLOR     = $d020
BACKGROUND_COLOR = $d021
TEXT_COLOR       = $0286
RASTER_LINE      = $d012

CIA1_PRA         = $dc00
CIA1_PRB         = $dc01
CIA1_DDRA        = $dc02
CIA1_DDRB        = $dc03

KERNAL_CHROUT    = $ffd2
KERNAL_CLRCHN    = $ffcc
KERNAL_CINT      = $ff81
KERNAL_IOINIT    = $ff84
KERNAL_RESTORE   = $ff8a

COLOR_BLACK      = $00
COLOR_BLUE       = $06
COLOR_LIGHT_GREY = $0f
NO_KEY_MASK      = $ff
ZP_PTR_LO        = $02
ZP_PTR_HI        = $03
ZP_DST_LO        = $04
ZP_DST_HI        = $05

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
        jsr clear_screen
        jsr colorize_screen
        jsr draw_static_text

main_loop
        jsr scan_keyboard
        jsr draw_matrix_values
        jsr wait_frame
        jmp main_loop

scan_keyboard
        lda #$ff
        sta CIA1_DDRA
        lda #$00
        sta CIA1_DDRB
        ldx #0
scan_loop
        lda scan_masks,x
        sta CIA1_PRA
        lda CIA1_PRB
        sta row_values,x
        inx
        cpx #8
        bcc scan_loop
        lda #$ff
        sta CIA1_PRA
        rts

draw_matrix_values
        ldx #0
draw_loop
        txa
        pha
        asl
        asl
        asl
        tay

        lda #'R'
        sta line_buffer+0
        pla
        pha
        clc
        adc #'0'
        sta line_buffer+1
        lda #':'
        sta line_buffer+2
        lda #' '
        sta line_buffer+3

        lda row_values,x
        jsr byte_to_hex
        sta line_buffer+4
        stx line_buffer+5

        ldx #0
copy_bits
        lda #' '
        sta line_buffer+6,x
        inx
        cpx #24
        bcc copy_bits

        pla
        tax
        lda row_values,x
        sta temp_byte
        ldy #0
bit_loop
        lda temp_byte
        and bit_masks,y
        bne bit_open
        lda #'0'
        bne bit_store
bit_open
        lda #'1'
bit_store
        sta line_buffer+7,y
        iny
        cpy #8
        bcc bit_loop

        txa
        clc
        adc #4
        sta draw_row
        lda #0
        sta draw_col
        ldx #<line_buffer
        ldy #>line_buffer
        jsr draw_string
        inx
        cpx #8
        bcc draw_loop
        rts

byte_to_hex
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
        adc #'A' - 10
        rts
nibble_digit
        clc
        adc #'0'
        rts

draw_static_text
        lda #0
        sta draw_row
        lda #0
        sta draw_col
        ldx #<title_text
        ldy #>title_text
        jsr draw_string

        lda #1
        sta draw_row
        lda #0
        sta draw_col
        ldx #<rule_text
        ldy #>rule_text
        jsr draw_string

        lda #2
        sta draw_row
        lda #0
        sta draw_col
        ldx #<hint_text
        ldy #>hint_text
        jsr draw_string
        rts

draw_string
        stx ZP_PTR_LO
        sty ZP_PTR_HI
        ldx draw_row
        lda row_lo,x
        clc
        adc draw_col
        sta ZP_DST_LO
        lda row_hi,x
        adc #0
        sta ZP_DST_HI
        ldy #0
draw_string_loop
        lda (ZP_PTR_LO),y
        beq draw_string_done
        jsr ascii_to_screen
        sta (ZP_DST_LO),y
        iny
        cpy #40
        bcc draw_string_loop
draw_string_done
        rts

ascii_to_screen
        cmp #'A'
        bcc ascii_digit
        cmp #'Z'+1
        bcs ascii_digit
        sec
        sbc #$40
        rts
ascii_digit
        cmp #'0'
        bcc ascii_symbol
        cmp #'9'+1
        bcs ascii_symbol
        rts
ascii_symbol
        cmp #' '
        beq ascii_space
        cmp #':'
        beq ascii_colon
        lda #$20
        rts
ascii_space
        lda #$20
        rts
ascii_colon
        lda #$3a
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

wait_frame
wait_frame_bottom
        lda RASTER_LINE
        cmp #$ff
        bne wait_frame_bottom
wait_frame_top
        lda RASTER_LINE
        bne wait_frame_top
        rts

row_lo
        .byte <(SCREEN_RAM+00*40), <(SCREEN_RAM+01*40), <(SCREEN_RAM+02*40), <(SCREEN_RAM+03*40), <(SCREEN_RAM+04*40)
        .byte <(SCREEN_RAM+05*40), <(SCREEN_RAM+06*40), <(SCREEN_RAM+07*40), <(SCREEN_RAM+08*40), <(SCREEN_RAM+09*40)
        .byte <(SCREEN_RAM+10*40), <(SCREEN_RAM+11*40), <(SCREEN_RAM+12*40), <(SCREEN_RAM+13*40), <(SCREEN_RAM+14*40)
        .byte <(SCREEN_RAM+15*40), <(SCREEN_RAM+16*40), <(SCREEN_RAM+17*40), <(SCREEN_RAM+18*40), <(SCREEN_RAM+19*40)
        .byte <(SCREEN_RAM+20*40), <(SCREEN_RAM+21*40), <(SCREEN_RAM+22*40), <(SCREEN_RAM+23*40), <(SCREEN_RAM+24*40)

row_hi
        .byte >(SCREEN_RAM+00*40), >(SCREEN_RAM+01*40), >(SCREEN_RAM+02*40), >(SCREEN_RAM+03*40), >(SCREEN_RAM+04*40)
        .byte >(SCREEN_RAM+05*40), >(SCREEN_RAM+06*40), >(SCREEN_RAM+07*40), >(SCREEN_RAM+08*40), >(SCREEN_RAM+09*40)
        .byte >(SCREEN_RAM+10*40), >(SCREEN_RAM+11*40), >(SCREEN_RAM+12*40), >(SCREEN_RAM+13*40), >(SCREEN_RAM+14*40)
        .byte >(SCREEN_RAM+15*40), >(SCREEN_RAM+16*40), >(SCREEN_RAM+17*40), >(SCREEN_RAM+18*40), >(SCREEN_RAM+19*40)
        .byte >(SCREEN_RAM+20*40), >(SCREEN_RAM+21*40), >(SCREEN_RAM+22*40), >(SCREEN_RAM+23*40), >(SCREEN_RAM+24*40)

title_text
        .text " C64 KEYBOARD MATRIX DIAGNOSTIC        "
        .byte 0
rule_text
        .text "----------------------------------------"
        .byte 0
hint_text
        .text "PRESS KEYS. 0 MEANS LINE PULLED LOW.    "
        .byte 0

scan_masks
        .byte $fe, $fd, $fb, $f7, $ef, $df, $bf, $7f
bit_masks
        .byte $01, $02, $04, $08, $10, $20, $40, $80

draw_row
        .byte 0
draw_col
        .byte 0
temp_byte
        .byte 0
row_values
        .fill 8, NO_KEY_MASK
line_buffer
        .text "R0: 00 11111111                        "
        .byte 0
