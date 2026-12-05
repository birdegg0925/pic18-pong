; WDG0151 display driver: RD0..7 data; RB0/1 chip selects (active low),
; RB2 D/I, RB3 R/W, RB4 E, RB5 RESET. Delay_Bus is also used for ADC settling.
#include <xc.inc>
#include "pong.inc"

global GLCD_Flush, GLCD_Init, GLCD_DisplayOn, GLCD_WaitReady, GLCD_Clear, Delay_Bus
extrn glcd_fault, draw_x, draw_page, draw_pattern, clear_page, clear_columns, clear_half
extrn bus_value, bus_timeout, delay_inner, delay_outer

psect code
; Compare desired vs last successfully sent image, and send changed bytes.
; Rebuilding in RAM first avoids erasing another object's overlapping pixels.
GLCD_Flush:
    lfsr 0, FB_BASE
    lfsr 1, SHADOW_BASE
    clrf draw_page, A
    clrf draw_x, A
flush_byte_loop:
    movf INDF0, W, A
    cpfseq INDF1, A
    bra flush_changed
    bra flush_next
flush_changed:
    movwf draw_pattern, A
    call GLCD_WriteByteAt
    movf glcd_fault, F, A
    bnz flush_next
    movf draw_pattern, W, A
    movwf INDF1, A
flush_next:
    movf POSTINC0, W, A
    movf POSTINC1, W, A
    incf draw_x, F, A
    movlw 128
    cpfseq draw_x, A
    bra flush_byte_loop
    clrf draw_x, A
    incf draw_page, F, A
    movlw 8
    cpfseq draw_page, A
    bra flush_byte_loop
    return

GLCD_SelectLeft:
    bsf BANKMASK(LATB), GLCD_CS2_BIT, A
    bcf BANKMASK(LATB), GLCD_CS1_BIT, A
    return
GLCD_SelectRight:
    bsf BANKMASK(LATB), GLCD_CS1_BIT, A
    bcf BANKMASK(LATB), GLCD_CS2_BIT, A
    return
GLCD_Deselect:
    bsf BANKMASK(LATB), GLCD_CS1_BIT, A
    bsf BANKMASK(LATB), GLCD_CS2_BIT, A
    return

GLCD_Init:
    call Delay_50ms
    bsf BANKMASK(LATB), GLCD_RST_BIT, A
    call Delay_50ms
    call GLCD_SelectLeft
    movlw 0x3E
    call GLCD_Command
    movlw 0xC0
    call GLCD_Command
    call GLCD_SelectRight
    movlw 0x3E
    call GLCD_Command
    movlw 0xC0
    call GLCD_Command
    call GLCD_Deselect
    return

GLCD_DisplayOn:
    call GLCD_SelectLeft
    movlw 0x3F
    call GLCD_Command
    call GLCD_SelectRight
    movlw 0x3F
    call GLCD_Command
    call GLCD_Deselect
    return

; Exactly one controller selected during reads; both outputs must never
; drive the data bus simultaneously. Bounded retry avoids permanent hang.
; Returns C=1 ready. A timeout latches glcd_fault=1 until reset.
GLCD_WaitReady:
    bcf BANKMASK(LATB), GLCD_E_BIT, A
    bcf BANKMASK(LATB), GLCD_DI_BIT, A
    setf BANKMASK(TRISD), A
    bsf BANKMASK(LATB), GLCD_RW_BIT, A
    movlw 255
    movwf bus_timeout, A
glcd_busy_loop:
    call Delay_Bus
    bsf BANKMASK(LATB), GLCD_E_BIT, A
    call Delay_Bus
    btfss BANKMASK(PORTD), 7, A
    bra glcd_ready
    bcf BANKMASK(LATB), GLCD_E_BIT, A
    call Delay_Bus
    decfsz bus_timeout, F, A
    bra glcd_busy_loop
    movlw 1
    movwf glcd_fault, A
    bcf BANKMASK(LATB), GLCD_RW_BIT, A
    clrf BANKMASK(TRISD), A
    bcf STATUS, 0, A
    return
glcd_ready:
    bcf BANKMASK(LATB), GLCD_E_BIT, A
    call Delay_Bus
    bcf BANKMASK(LATB), GLCD_RW_BIT, A
    clrf BANKMASK(TRISD), A
    bsf STATUS, 0, A
    return

GLCD_Command:
    movwf bus_value, A
    call GLCD_WaitReady
    bnc glcd_write_done
    movf bus_value, W, A
    movwf BANKMASK(LATD), A
    bcf BANKMASK(LATB), GLCD_DI_BIT, A
    bra GLCD_Pulse
GLCD_Data:
    movwf bus_value, A
    call GLCD_WaitReady
    bnc glcd_write_done
    movf bus_value, W, A
    movwf BANKMASK(LATD), A
    bsf BANKMASK(LATB), GLCD_DI_BIT, A
GLCD_Pulse:
    call Delay_Bus
    bsf BANKMASK(LATB), GLCD_E_BIT, A
    call Delay_Bus
    bcf BANKMASK(LATB), GLCD_E_BIT, A
    call Delay_Bus
glcd_write_done:
    return

GLCD_Clear:
    clrf clear_half, A
    call GLCD_SelectLeft
clear_half_loop:
    clrf clear_page, A
clear_page_loop:
    movf clear_page, W, A
    iorlw 0xB8
    call GLCD_Command
    movlw 0x40
    call GLCD_Command
    movlw 64
    movwf clear_columns, A
clear_column_loop:
    movlw 0
    call GLCD_Data
    decfsz clear_columns, F, A
    bra clear_column_loop
    incf clear_page, F, A
    movlw 8
    cpfseq clear_page, A
    bra clear_page_loop
    movf clear_half, F, A
    bnz clear_finished
    incf clear_half, F, A
    call GLCD_SelectRight
    bra clear_half_loop
clear_finished:
    call GLCD_Deselect
    return

GLCD_WriteByteAt:
    btfsc draw_x, 6, A
    bra write_right
    call GLCD_SelectLeft
    bra write_address
write_right:
    call GLCD_SelectRight
write_address:
    movf draw_page, W, A
    iorlw 0xB8
    call GLCD_Command
    movf draw_x, W, A
    andlw 0x3F
    iorlw 0x40
    call GLCD_Command
    movf draw_pattern, W, A
    call GLCD_Data
    call GLCD_Deselect
    return

; With CALL/RETURN about2.7us at64MHz; no clock-sensitive short NOPs.
Delay_Bus:
    movlw 12
    movwf delay_inner, A
delay_bus_loop:
    decfsz delay_inner, F, A
    bra delay_bus_loop
    return

Delay_50us:
    movlw 255
    movwf delay_inner, A
delay_short_loop:
    decfsz delay_inner, F, A
    bra delay_short_loop
    return
Delay_50ms:
    movlw 250
    movwf delay_outer, A
delay_long_loop:
    call Delay_50us
    call Delay_50us
    call Delay_50us
    call Delay_50us
    decfsz delay_outer, F, A
    bra delay_long_loop
    return

end
