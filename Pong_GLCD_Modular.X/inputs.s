; Player controls: P2/J5 = RA1 (AN1), P3/J6 = RF2 (AN7).
; RE0 = Start, RE1 = Restart; active high with pull-downs.
#include <xc.inc>
#include "pong.inc"

global ADC_Init, ADC_Read8, ADC_Map, Inputs_Update, Buttons_Update
extrn Delay_Bus, left_y, right_y, buttons_candidate, buttons_stable, buttons_count
extrn button_edges, buttons_raw, adc_left, adc_right, adc_channel, adc_count, adc_sum_l
extrn adc_sum_h, target_y, temp, temp2

psect code
ADC_Init:
    banksel ANCON0
    movlw 0x82              ; AN1 and AN7 analog; all other AN pins digital.
    movwf BANKMASK(ANCON0), B
    clrf BANKMASK(ANCON1), B
    clrf BANKMASK(ANCON2), B
    movlb 0
    clrf BANKMASK(ADCON1), A ; AVDD/AVSS reference; negative input = AVSS.
    movlw 0x3E              ; Left justified; 20 TAD acquisition; Fosc/64.
    movwf BANKMASK(ADCON2), A
    movlw 0x05
    movwf BANKMASK(ADCON0), A
    return

; WREG=channel control byte (AN1=0x05, AN7=0x1D); returns averaged
; top 8 ADC bits in WREG. Four independent conversions per channel.
; 20 TAD hardware acquisition is included every conversion.
ADC_Read8:
    movwf adc_channel, A
    movwf BANKMASK(ADCON0), A
    call Delay_Bus
    call Delay_Bus          ; >2 TAD recovery plus mux settling.
    clrf adc_sum_l, A
    clrf adc_sum_h, A
    movlw 4
    movwf adc_count, A
adc_sample_loop:
    bsf BANKMASK(ADCON0), 1, A
adc_wait:
    btfsc BANKMASK(ADCON0), 1, A
    bra adc_wait
    movf BANKMASK(ADRESH), W, A
    addwf adc_sum_l, F, A
    movlw 0
    addwfc adc_sum_h, F, A
    call Delay_Bus
    call Delay_Bus
    decfsz adc_count, F, A
    bra adc_sample_loop
    bcf STATUS, 0, A
    rrcf adc_sum_h, F, A
    rrcf adc_sum_l, F, A
    bcf STATUS, 0, A
    rrcf adc_sum_h, F, A
    rrcf adc_sum_l, W, A
    return

; Exact range endpoints: ADC byte 0 -> y10; 255 -> y51.
ADC_Map:
    mullw 42
    movf PRODH, W, A
    addlw PADDLE_MIN
    return

Inputs_Update:
    movlw 0x05
    call ADC_Read8
    movwf adc_left, A
    call ADC_Map
    movwf target_y, A
    movf left_y, W, A
    call Paddle_Filter
    movwf left_y, A
    movlw 0x1D
    call ADC_Read8
    movwf adc_right, A
    call ADC_Map
    movwf target_y, A
    movf right_y, W, A
    call Paddle_Filter
    movwf right_y, A
    return

; WREG=previous top. Ignore one-pixel changes to suppress boundary chatter;
; always accept either endpoint, so full travel remains reachable.
Paddle_Filter:
    movwf temp, A
    movlw PADDLE_MIN
    cpfseq target_y, A
    bra filter_check_max
    bra filter_accept
filter_check_max:
    movlw PADDLE_MAX
    cpfseq target_y, A
    bra filter_difference
    bra filter_accept
filter_difference:
    movf temp, W, A
    subwf target_y, W, A
    movwf temp2, A
    btfsc temp2, 7, A
    negf temp2, A
    movlw 1
    cpfsgt temp2, A
    bra filter_keep
filter_accept:
    movf target_y, W, A
    return
filter_keep:
    movf temp, W, A
    return

; Sampled once per20ms. Two identical samples accept a state change.
; Only rising edges trigger actions; holding a button never auto-repeats.
Buttons_Update:
    clrf button_edges, A
    movf BANKMASK(PORTE), W, A
    andlw 0x03
    movwf buttons_raw, A
    cpfseq buttons_candidate, A
    bra buttons_new_candidate
    movlw 2
    cpfseq buttons_count, A
    incf buttons_count, F, A
    movlw 2
    cpfseq buttons_count, A
    return
    comf buttons_stable, W, A
    andwf buttons_raw, W, A
    movwf button_edges, A
    movff buttons_raw, buttons_stable
    return
buttons_new_candidate:
    movff buttons_raw, buttons_candidate
    movlw 1
    movwf buttons_count, A
    return

end
