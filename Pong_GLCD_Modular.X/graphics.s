; Compose the 128 x 64 image in RAM: court, paddles, ball, score, and status.
#include <xc.inc>
#include "pong.inc"

global Display_Update, Buffers_Clear, Frame_Render
extrn GLCD_Flush, frame_counter, render_busy, game_state, ball_x, ball_y, left_y, right_y
extrn score_l, score_r, mem_blocks, mem_count, pixel_x, pixel_y, pixel_mask, pixel_shift
extrn rect_x, rect_y, rect_w, rect_h, rect_col, rect_row, text_x, glyph_count

psect code
; Draw the next image and transfer the changed bytes, then mark the frame complete.
Display_Update:
    movlw 1
    movwf render_busy, A
    call Frame_Render
    call GLCD_Flush
    clrf render_busy, A
    incf frame_counter, F, A
    return

Buffers_Clear:
    lfsr 0, FB_BASE
    movlw 8                 ; 8x256 = both1024-byte buffers.
    bra buffer_clear_blocks
Frame_Clear:
    lfsr 0, FB_BASE
    movlw 4
buffer_clear_blocks:
    movwf mem_blocks, A
    clrf mem_count, A
buffer_clear_byte:
    clrf POSTINC0, A
    decfsz mem_count, F, A
    bra buffer_clear_byte
    decfsz mem_blocks, F, A
    bra buffer_clear_byte
    return

; OR a pixel into desired framebuffer. Valid x0..127,y0..63 only.
Draw_Pixel:
    movff pixel_x, FSR0L
    btfsc pixel_y, 3, A
    bsf FSR0L, 7, A
    swapf pixel_y, W, A
    andlw 0x03
    addlw 1
    movwf FSR0H, A
    movf pixel_y, W, A
    andlw 0x07
    movwf pixel_shift, A
    movlw 1
    movwf pixel_mask, A
    movf pixel_shift, F, A
    bz pixel_apply
pixel_shift_loop:
    rlncf pixel_mask, F, A
    decfsz pixel_shift, F, A
    bra pixel_shift_loop
pixel_apply:
    movf pixel_mask, W, A
    iorwf INDF0, F, A
    return

Draw_Rect:
    movff rect_y, pixel_y
    movff rect_h, rect_row
rect_row_loop:
    movff rect_x, pixel_x
    movff rect_w, rect_col
rect_col_loop:
    call Draw_Pixel
    incf pixel_x, F, A
    decfsz rect_col, F, A
    bra rect_col_loop
    incf pixel_y, F, A
    decfsz rect_row, F, A
    bra rect_row_loop
    return

; Glyph is six columns including one blank. Only top UI page is used.
; WREG=glyph index, text_x=first column; text_x advances by six.
Draw_Glyph:
    mullw 6
    movlw low(font_data)
    addwf PRODL, W, A
    movwf TBLPTRL, A
    movlw high(font_data)
    addwfc PRODH, W, A
    movwf TBLPTRH, A
    movlw low highword(font_data)
    movwf TBLPTRU, A
    movlw 6
    movwf glyph_count, A
    movlw 1
    movwf FSR0H, A
    movff text_x, FSR0L
glyph_loop:
    tblrd*+
    movf TABLAT, W, A
    movwf POSTINC0, A
    incf text_x, F, A
    decfsz glyph_count, F, A
    bra glyph_loop
    return

Frame_Render:
    call Frame_Clear
    ; Horizontal lines at y9 and y63, not an oscillating screen clear.
    lfsr 0, 0x180
    lfsr 1, 0x480
    movlw 128
    movwf mem_count, A
frame_border_loop:
    movlw 0x02
    movwf POSTINC0, A
    movlw 0x80
    movwf POSTINC1, A
    decfsz mem_count, F, A
    bra frame_border_loop
    movlw 6
    movwf rect_x, A
    movff left_y, rect_y
    movlw 3
    movwf rect_w, A
    movlw 12
    movwf rect_h, A
    call Draw_Rect
    movlw 119
    movwf rect_x, A
    movff right_y, rect_y
    call Draw_Rect
    movff ball_x, rect_x
    movff ball_y, rect_y
    movlw 3
    movwf rect_w, A
    movwf rect_h, A
    call Draw_Rect
    movlw 4
    movwf text_x, A
    movlw 10                ; L
    call Draw_Glyph
    movlw 16
    movwf text_x, A
    movf score_l, W, A
    call Draw_Glyph
    movlw 100
    movwf text_x, A
    movlw 11                ; R
    call Draw_Glyph
    movlw 112
    movwf text_x, A
    movf score_r, W, A
    call Draw_Glyph
    movlw 46
    movwf text_x, A
    movf game_state, F, A
    bz text_ready
    movlw STATE_PLAY
    cpfseq game_state, A
    bra text_win
    movlw 16                ; PLAY
    call Draw_Glyph
    movlw 10
    call Draw_Glyph
    movlw 12
    call Draw_Glyph
    movlw 15
    goto Draw_Glyph
text_ready:
    movlw 11                ; READY
    call Draw_Glyph
    movlw 13
    call Draw_Glyph
    movlw 12
    call Draw_Glyph
    movlw 14
    call Draw_Glyph
    movlw 15
    goto Draw_Glyph
text_win:
    movlw STATE_LWIN
    cpfseq game_state, A
    bra text_right_win
    movlw 10
    bra text_win_suffix
text_right_win:
    movlw 11
text_win_suffix:
    call Draw_Glyph
    movlw 20
    call Draw_Glyph
    movlw 17
    call Draw_Glyph
    movlw 18
    call Draw_Glyph
    movlw 19
    goto Draw_Glyph

; 5x7 glyphs, least significant bit is top row. Six bytes each (even).
; 0..9, L,R,A,E,D,Y,P,W,I,N,blank.
font_data:
    db 0x3E,0x51,0x49,0x45,0x3E,0
    db 0,0x42,0x7F,0x40,0,0
    db 0x42,0x61,0x51,0x49,0x46,0
    db 0x21,0x41,0x45,0x4B,0x31,0
    db 0x18,0x14,0x12,0x7F,0x10,0
    db 0x27,0x45,0x45,0x45,0x39,0
    db 0x3C,0x4A,0x49,0x49,0x30,0
    db 0x01,0x71,0x09,0x05,0x03,0
    db 0x36,0x49,0x49,0x49,0x36,0
    db 0x06,0x49,0x49,0x29,0x1E,0
    db 0x7F,0x40,0x40,0x40,0x40,0
    db 0x7F,0x09,0x19,0x29,0x46,0
    db 0x7E,0x11,0x11,0x11,0x7E,0
    db 0x7F,0x49,0x49,0x49,0x41,0
    db 0x7F,0x41,0x41,0x22,0x1C,0
    db 0x07,0x08,0x70,0x08,0x07,0
    db 0x7F,0x09,0x09,0x09,0x06,0
    db 0x3F,0x40,0x38,0x40,0x3F,0
    db 0,0x41,0x7F,0x41,0,0
    db 0x7F,0x02,0x04,0x08,0x7F,0
    db 0,0,0,0,0,0

end
