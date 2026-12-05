; Pong rules: serve, ball motion, wall and paddle collisions, points, and first to nine.
#include <xc.inc>
#include "pong.inc"

global Game_Reset, Game_Tick, Ball_Step, Paddle_Overlap
extrn game_state, ball_x, ball_y, dir_x, dir_y, left_y, right_y, score_l, score_r, serve_dir
extrn button_edges, temp, temp2

psect code
Game_Reset:
    clrf score_l, A
    clrf score_r, A
    movlw 1
    movwf serve_dir, A
    call Serve_Reset
    ; Preserve actual knob-controlled paddle positions when restarting.
    return

Serve_Reset:
    clrf game_state, A
    movlw 62
    movwf ball_x, A
    movlw 34
    movwf ball_y, A
    movff serve_dir, dir_x
    movlw 1
    movwf dir_y, A
    return

Game_Tick:
    btfsc button_edges, 1, A
    goto Game_Reset          ; Restart has priority over Start.
    movlw STATE_PLAY
    cpfseq game_state, A
    bra game_not_playing
    goto Ball_Step
game_not_playing:
    movf game_state, F, A
    bnz game_tick_done       ; Winning screen needs Restart.
    btfss button_edges, 0, A
    return
    movlw STATE_PLAY
    movwf game_state, A
game_tick_done:
    return

; Unit pixel steps avoid tunnelling. Coordinates describe top-left pixel.
; Vertical update first; paddle overlap uses that updated ball y and the
; latest two paddle positions sampled by this same main-loop iteration.
Ball_Step:
    movf dir_y, F, A
    bz ball_up
    movlw BALL_MAX_Y
    cpfseq ball_y, A
    bra ball_down_step
    clrf dir_y, A
    decf ball_y, F, A
    bra ball_horizontal
ball_down_step:
    incf ball_y, F, A
    bra ball_horizontal
ball_up:
    movlw BALL_MIN_Y
    cpfseq ball_y, A
    bra ball_up_step
    movlw 1
    movwf dir_y, A
    incf ball_y, F, A
    bra ball_horizontal
ball_up_step:
    decf ball_y, F, A
ball_horizontal:
    movf dir_x, F, A
    bz ball_left
    movlw 125
    cpfseq ball_x, A
    bra ball_right_step
    goto Score_Left
ball_right_step:
    incf ball_x, F, A
    movlw 117               ; ball right edge now touches right paddle.
    cpfseq ball_x, A
    return
    movf right_y, W, A
    call Paddle_Overlap
    bnc ball_step_done
    clrf dir_x, A
    movlw 116
    movwf ball_x, A
    return
ball_left:
    movf ball_x, F, A
    bnz ball_left_step
    goto Score_Right
ball_left_step:
    decf ball_x, F, A
    movlw 8                 ; ball left edge now touches left paddle.
    cpfseq ball_x, A
    return
    movf left_y, W, A
    call Paddle_Overlap
    bnc ball_step_done
    movlw 1
    movwf dir_x, A
    movlw 9
    movwf ball_x, A
ball_step_done:
    return

; WREG=paddle top; returns C=1 iff inclusive vertical intervals intersect.
Paddle_Overlap:
    movwf temp, A
    movf ball_y, W, A
    addlw 2
    movwf temp2, A
    movf temp, W, A
    subwf temp2, W, A
    bnc overlap_miss
    movf temp, W, A
    addlw 11
    cpfsgt ball_y, A
    bra overlap_hit
overlap_miss:
    bcf STATUS, 0, A
    return
overlap_hit:
    bsf STATUS, 0, A
    return

Score_Left:
    incf score_l, F, A
    movlw 1                 ; Next serve travels toward player who missed.
    movwf serve_dir, A
    call Serve_Reset
    movlw 9
    cpfseq score_l, A
    return
    movlw STATE_LWIN
    movwf game_state, A
    return
Score_Right:
    incf score_r, F, A
    clrf serve_dir, A
    call Serve_Reset
    movlw 9
    cpfseq score_r, A
    return
    movlw STATE_RWIN
    movwf game_state, A
    return

end
