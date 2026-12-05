; Access RAM variables, the two screen buffers, and initial software state.
#include <xc.inc>
#include "pong.inc"

global tick_div, frame_pending, frame_overruns, frame_counter, render_busy, glcd_fault
global game_state, ball_x, ball_y, dir_x, dir_y, left_y, right_y, score_l, score_r
global serve_dir, buttons_candidate, buttons_stable, buttons_count, button_edges
global buttons_raw, adc_left, adc_right, adc_channel, adc_count, adc_sum_l, adc_sum_h
global target_y, temp, temp2, draw_x, draw_page, draw_pattern, clear_page, clear_columns
global clear_half, bus_value, bus_timeout, delay_inner, delay_outer, mem_blocks, mem_count
global pixel_x, pixel_y, pixel_mask, pixel_shift, rect_x, rect_y, rect_w, rect_h, rect_col
global rect_row, text_x, glyph_count, framebuffer, display_shadow, Variables_Init

; All these variables fit in the 96-byte Access RAM region.
psect udata_acs
tick_div:        ds 1
frame_pending:   ds 1
frame_overruns:  ds 1
frame_counter:   ds 1
render_busy:     ds 1
glcd_fault:      ds 1
game_state:      ds 1
ball_x:          ds 1
ball_y:          ds 1
dir_x:           ds 1
dir_y:           ds 1
left_y:          ds 1
right_y:         ds 1
score_l:         ds 1
score_r:         ds 1
serve_dir:       ds 1
buttons_candidate: ds 1
buttons_stable:  ds 1
buttons_count:   ds 1
button_edges:    ds 1
buttons_raw:     ds 1
adc_left:        ds 1
adc_right:       ds 1
adc_channel:     ds 1
adc_count:       ds 1
adc_sum_l:       ds 1
adc_sum_h:       ds 1
target_y:        ds 1
temp:            ds 1
temp2:           ds 1
draw_x:          ds 1
draw_page:       ds 1
draw_pattern:    ds 1
clear_page:      ds 1
clear_columns:   ds 1
clear_half:      ds 1
bus_value:       ds 1
bus_timeout:     ds 1
delay_inner:     ds 1
delay_outer:     ds 1
mem_blocks:      ds 1
mem_count:       ds 1
pixel_x:         ds 1
pixel_y:         ds 1
pixel_mask:      ds 1
pixel_shift:     ds 1
rect_x:          ds 1
rect_y:          ds 1
rect_w:          ds 1
rect_h:          ds 1
rect_col:        ds 1
rect_row:        ds 1
text_x:          ds 1
glyph_index:     ds 1
glyph_count:     ds 1

; Explicit contiguous storage, away from Access RAM and the SFR region.
; These two buffers are a desired image and a last-sent image, NOT game
; states. Main owns both; the ISR never touches either buffer.
psect frame_data,class=RAM,space=1,noexec,abs
    org FB_BASE
framebuffer:     ds 1024
display_shadow:  ds 1024

psect code
Variables_Init:
    lfsr 0, tick_div
    movlw low(glyph_count+1)
variables_clear_loop:
    clrf POSTINC0, A
    cpfseq FSR0L, A
    bra variables_clear_loop
    movlw 30
    movwf left_y, A
    movwf right_y, A
    return

end
