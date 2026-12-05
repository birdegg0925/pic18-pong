; EasyPIC PRO v7: configure peripheral pin directions and disable unused functions.
#include <xc.inc>

global IO_Init

psect code
IO_Init:
    clrf BANKMASK(INTCON), A
    bcf BANKMASK(RCON), 7, A ; IPEN=0: only one interrupt level.
    bcf BANKMASK(OSCCON), 0, A
    bcf BANKMASK(OSCCON), 1, A
    clrf BANKMASK(ADCON0), A
    banksel ANCON0
    clrf BANKMASK(ANCON0), B
    clrf BANKMASK(ANCON1), B
    clrf BANKMASK(ANCON2), B
    clrf BANKMASK(CM1CON), B ; No comparator output may claim RF2.
    clrf BANKMASK(CM2CON), B
    clrf BANKMASK(CM3CON), B
    banksel MEMCON
    bsf BANKMASK(MEMCON), 7, B
    movlb 0
    clrf BANKMASK(PSPCON), A
    clrf BANKMASK(LATD), A
    movlw 0x03
    movwf BANKMASK(LATB), A
    clrf BANKMASK(TRISD), A
    movlw 0xC0
    movwf BANKMASK(TRISB), A
    bsf BANKMASK(TRISA), 1, A
    bsf BANKMASK(TRISF), 2, A
    bsf BANKMASK(TRISE), 0, A
    bsf BANKMASK(TRISE), 1, A
    return

end
