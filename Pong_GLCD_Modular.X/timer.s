; Timer2: a 1 ms interrupt produces one game update request every 20 ms.
#include <xc.inc>

global Timer_ISR, Timer_Init, Wait_For_Frame
extrn tick_div, frame_pending, frame_overruns

psect code
; 16 MHz instruction clock /16 prescaler /250 /4 postscaler = 1 kHz.
; WREG/STATUS/BSR are hardware-saved and restored by RETFIE FAST.
; No FSR, multiplication or table-pointer registers used by this ISR.
Timer_ISR:
    btfss BANKMASK(PIR1), 1, A
    retfie 1
    bcf BANKMASK(PIR1), 1, A
    incf tick_div, F, A
    movlw 20
    cpfseq tick_div, A
    retfie 1
    clrf tick_div, A
    movf frame_pending, F, A
    bz timer_set_pending
    movlw 255
    cpfseq frame_overruns, A
    incf frame_overruns, F, A
timer_set_pending:
    movlw 1
    movwf frame_pending, A
    retfie 1

Timer_Init:
    clrf tick_div, A
    clrf frame_pending, A
    clrf BANKMASK(T2CON), A
    clrf BANKMASK(TMR2), A
    movlw 249
    movwf BANKMASK(PR2), A
    bcf BANKMASK(PIR1), 1, A
    bsf BANKMASK(PIE1), 1, A
    movlw 0x1E
    movwf BANKMASK(T2CON), A
    bsf BANKMASK(INTCON), 6, A
    bsf BANKMASK(INTCON), 7, A
    return

; Wait for the next 20 ms request and acknowledge it before doing game work.
Wait_For_Frame:
    movf frame_pending, F, A
    bz Wait_For_Frame
    ; Atomic consume: an interrupt just after re-enabling is retained.
    bcf BANKMASK(INTCON), 7, A
    clrf frame_pending, A
    bsf BANKMASK(INTCON), 7, A
    return

end
