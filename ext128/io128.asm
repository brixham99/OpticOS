; =====================================================================
; OpticBASIC 128 extension ROM: AY sound and streams
; (c) 2026 Optica Technology Design.  Clean-room.
;
;   SOUND c,p,v     channel c 1-3 plays tone period p 1-4095 (0 = off) at
;                   volume v 0-15, 16 = follow the envelope
;   NOISE c,n,v     channel c plays noise period n 1-31 (0 = off) instead,
;                   volume v as SOUND (one noise generator, shared)
;   ENVELOPE p,s    envelope period p 0-65535, shape s 0-15 (restarts it)
;   SOUND / NOISE   on their own: all three channels silent
;   OPEN #n,"AI"    n 4-15; "AI" is the only device (LLM link, groundwork)
;   CLOSE #n
;   PRINT #n...     n 0-3: the screen, as PRINT; an open "AI" stream: the
;   INPUT #n...     ai_io hook, which says "Not connected" for now
; Tone frequency = 1773400 / (16 * p) Hz on the 128K (p = 254: about 436 Hz).
; PRINT # and INPUT # arrive from OpticOS's st_print / v_list with CH_ADD
; at the "#"; INPUT also has v_list's pushed in_get on the stack.
; =====================================================================

STRMS   equ $5C10
SN_F    equ LN_X0               ; 0 SOUND, 1 NOISE; 0 PRINT, 1 INPUT
SN_C    equ LN_X0+1             ; channel
SN_P    equ LN_X1               ; period (2)
E_NOCONN equ $18

es_noi: ld a,1
        jr sn_0
es_snd: xor a
sn_0:   ld (SN_F),a
        call tr_set
        call sfar
        dw OS_id_skip
        ld hl,(CH_ADD)
        ld a,(hl)
        call sfar
        dw OS_is_end
        jp z,sn_off
        ld b,4
        call arg_lt
        ld a,e
        dec a                   ; channels 1-3 are AY A-C
        jp m,os_rng
        ld (SN_C),a
        call comma
        call sfar
        dw OS_ev_int
        ld (SN_P),de
        call comma
        ld b,17
        call arg_lt             ; E = volume
        ld hl,(SN_P)
        ld bc,4096
        ld a,(SN_F)
        or a
        jr z,sn_r
        ld bc,32
sn_r:   sbc hl,bc               ; (NC from "or a")
        jp nc,os_rng
        ld hl,(SN_P)
        ld a,h
        or l
        jr nz,sn_v
        ld e,a                  ; period 0: the channel is off, volume 0
sn_v:   ld a,(SN_C)
        add a,8
        call ay_w
        ld a,(SN_F)
        or a
        jr nz,sn_n
        ld a,(SN_C)             ; tone: registers 2c, 2c+1
        add a,a
        ld e,l
        call ay_w
        inc a
        ld e,h
        call ay_w
        jr sn_m
sn_n:   ld a,l
        or a
        jr z,sn_m
        ld e,a
        ld a,6
        call ay_w
sn_m:   ld a,(SN_C)             ; mixer: a channel is tone or noise, not both
        inc a
        ld b,a
        ld a,$80
sn_ms:  rlca
        djnz sn_ms
        ld c,a                  ; tone bit (1 = off)
        rlca
        rlca
        rlca                    ; noise bit
        ld b,a
        or c
        ld e,a                  ; E = both of this channel's bits
        ld a,(SN_F)
        or a
        jr nz,sn_b
        ld b,c                  ; B = the bit to turn on
sn_b:   push bc
        call ay_r7
        pop bc
        or e
        ld d,a
        ld hl,(SN_P)
        ld a,h
        or l
        ld a,d
        jr z,sn_set
        ld a,b
        cpl
        and d
sn_set: ld e,a
        ld a,7
        call ay_w
        jp back_ok
sn_off: ld e,0
        ld a,8
        call ay_w
        inc a
        call ay_w
        inc a
        call ay_w
        call ay_r7
        or $3F
        ld e,a
        ld a,7
        call ay_w
        jp back_ok

es_env: call tr_set
        call sfar
        dw OS_id_skip
        call sfar
        dw OS_ev_int
        push de
        call comma
        ld b,16
        call arg_lt
        pop hl                  ; HL = period, E = shape
        push de
        ld a,11
        ld e,l
        call ay_w               ; 11: period low
        inc a
        ld e,h
        call ay_w               ; 12: period high
        pop de
        inc a
        call ay_w               ; 13: shape (restarts the envelope)
        jp back_ok

; ay_w: AY register A = E (A, DE kept); ay_r7: A = the mixer register
ay_w:   ld bc,$FFFD
        out (c),a
        ld b,$BF
        out (c),e
        ret
ay_r7:  ld a,7
        ld bc,$FFFD
        out (c),a
        in a,(c)
        ret
; arg_lt: a number below B -> E (else "out of range"); comma: expect ","
arg_lt: push bc
        call sfar
        dw OS_ev_int
        pop bc
        ld a,d
        or a
        jp nz,os_rng
        ld a,e
        cp b
        jp nc,os_rng
        ret
comma:  ld a,','
        jp expect

; ---------------------------------------------------------------- streams
es_open: call tr_set
        call sfar
        dw OS_id_skip
        call strm_n
        jp c,os_rng
        push hl
        call comma
        call sfar
        dw OS_ev_expr
        call sfar
        dw OS_ev_pop
        ld a,(hl)
        inc hl
        or a
        jr nz,op_ty
        ld a,(hl)
        inc hl
        dec a
        jr nz,op_ty
        ld a,(hl)
        inc hl
        cp 2
        jr nz,op_bad
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld a,(de)
        and $DF
        cp 'A'
        jr nz,op_bad
        inc de
        ld a,(de)
        and $DF
        cp 'I'
        jr nz,op_bad
        pop hl
        ld (hl),6               ; non-zero = open on "AI" (6 is channel S, so
        jr cl_hi                ; old code that opens the stream gets the screen)
op_ty:  call sfar
        dw OS_err_type
op_bad: call sfar
        dw OS_err_arg
es_close: call tr_set
        call sfar
        dw OS_id_skip
        call strm_n
        jp c,os_rng
        ld (hl),0
cl_hi:  inc hl
        ld (hl),0
        jp back_ok

; es_hash: PRINT #n / INPUT #n (READ # is a syntax error)
es_hash: call tr_set
        pop hl
        push hl
        ld de,OS_in_get
        or a
        sbc hl,de
        ld a,1
        jr z,eh_in
        ld de,OS_rd_get-OS_in_get
        and a
        sbc hl,de
        jp z,os_syn
        xor a
        jr eh_0
eh_in:  pop hl                  ; v_list's in_get: INPUT # finishes here
eh_0:   ld (SN_F),a
        call strm_n
        jr c,eh_scr
        ld a,(hl)
        inc hl
        or (hl)
        jr nz,ai_io
        ld a,$FF                ; not open: "No such stream"
        ld (EMSGN),a
        ld a,$17
        jr eh_err
eh_scr: ld hl,(CH_ADD)          ; streams 0-3: the screen, as PRINT / INPUT
        ld a,(hl)
        cp ';'
        jr z,eh_sep
        cp ','
        jr nz,eh_go
eh_sep: inc hl
        ld (CH_ADD),hl
eh_go:  ld a,(SN_F)
        or a
        jr nz,eh_inp
        call sfar
        dw OS_st_print
        jp back_ok
eh_inp: call sfar
        dw OS_st_input
        jp back_ok
; ai_io: the LLM-link hook (docs/llm-link/plan.md); SN_F = 0 PRINT, 1 INPUT.
; Groundwork only: no RS-232 yet, so it reports "Not connected".
ai_io:  ld hl,m_nocon
        ld de,EMBUF
        ld bc,m_nocon_e-m_nocon
        ldir
        ld a,E_NOCONN
        ld (EMSGN),a
eh_err: call sfar
        dw OS_err_a
; strm_n: "#" and a stream 0-15 -> E = n, HL = its STRMS entry, C if n < 4
strm_n: ld a,'#'
        call expect
        ld b,16
        call arg_lt
        ld a,e
        add a,3
        add a,a
        ld l,a
        ld h,0
        ld bc,STRMS
        add hl,bc
        ld a,e
        cp 4
        ret

n_sound: db 5, "sound"
n_noise: db 5, "noise"
n_env:  db 8, "envelope"
n_open: db 4, "open"
n_close: db 5, "close"
m_nocon: db "Not connecte", 'd'+128
m_nocon_e:
