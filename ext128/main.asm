; OpticOS 128 extension ROM: screen modes, graphics, UDGs, and a SAY stub.
; (c) 2026 Optica Technology Design.  The speech engine lives on the
; OpticVoice tape (bank 4), not in this ROM.
;
;   SAY "text" / SAY a$     speak (engine must be loaded)
;   SAY PITCH n             24-56, 37 normal
;   SAY VOICE AY            the AY chip (128K)
;   SAY TUNE 0|1            monotone / intonation
;   SAY LOAD                load CODE "bank4" (engine), "bank6", "bank1",
;                           "bank3" into those RAM banks
; Until SAY LOAD has succeeded: "Speech not loaded".
        include "os.inc"
CH_ADD  equ $5C5D
ERR_NR  equ $5C3A
ERR_SP  equ $5C3D
VEND    equ $5BD8
HP      equ $5BD4
EMSGN   equ $5D49
EMBUF   equ $5DD0
FRAMES  equ $5C78
E_NODATA equ $16

WS      equ $BA00
TEXTPTR equ WS
LISTPTR equ WS+2
STOPPED equ WS+4
PITCH   equ WS+5
INTON   equ WS+6
VARIANTS equ WS+7
DEVICE  equ WS+8
BANKM   equ WS+9
savsp   equ WS+10
TRAMP   equ WS+16
TR_T    equ TRAMP+15
ESTUB   equ WS+52
textbuf equ WS+256
wbuf0   equ textbuf+256
wbuf    equ wbuf0+4
allbuf  equ wbuf+260
bufend  equ allbuf+512
WSTK    equ $C000
SETS    equ $FFF0
ENG_SAY equ $C008               ; bank 4 jump table (see OpticVoice engine header)

        org $0000
        di
        ld bc,$7FFD
        xor a
        ld de,$FFFF
        jp OS_boot-2
        org $0038               ; IM 1 while this ROM is paged: count FRAMES
        push af
        push hl
        ld hl,FRAMES
        inc (hl)
        jr nz,im_x
        inc l
        inc (hl)
        jr nz,im_x
        inc l
        inc (hl)
im_x:   pop hl
        pop af
        ei
        ret
        org OS_boot-2
        out (c),a
        org OS_xgo+10
ret_x:  out (c),a
        jp ext_x
        org OS_x_rst+5
        ret
        org OS_ext_back-2
        out (c),a
        jp ext_main
ext_main:
        ld hl,(CH_ADD)
        ld a,(hl)
        cp '#'
        jp z,es_hash
        inc hl
        inc hl
        inc hl
        ld de,n_screen
        call namecmp
        jp z,es_scr
        ld de,n_box
        call namecmp
        jp z,es_box
        ld de,n_circle
        call namecmp
        jp z,es_circ
        ld de,n_say
        call namecmp
        jp z,em_say
        ld de,n_sound
        call namecmp
        jp z,es_snd
        ld de,n_noise
        call namecmp
        jp z,es_noi
        ld de,n_env
        call namecmp
        jp z,es_env
        ld de,n_open
        call namecmp
        jp z,es_open
        ld de,n_close
        call namecmp
        jp z,es_close
        ld de,n_sprite
        call namecmp
        jp z,es_spr
not_ours:
        ld bc,$7FFD
        xor a
        scf
        jp OS_ext_back-2

em_say: ld hl,(VEND)
        ld de,WS
        scf
        sbc hl,de
        jp nc,no_room
        ld hl,(HP)
        ld de,WSTK
        or a
        sbc hl,de
        jp c,no_room
        ld hl,tr_code
        ld de,TRAMP
        ld bc,tr_end-tr_code
        ldir
        ld hl,textbuf
        ld (TEXTPTR),hl
        ld hl,allbuf
        ld (LISTPTR),hl
        ld a,$10
        ld (BANKM),a
        xor a
        ld (STOPPED),a
        ld (savsp),sp
        ld sp,WSTK
        call far
        dw OS_id_skip
        ld hl,(CH_ADD)
        ld a,(hl)
        cp OS_T_LOAD
        jp z,em_load
        call get_sets
        ld hl,(CH_ADD)
        ld a,(hl)
        cp 1
        jp nz,em_text
        inc hl
        inc hl
        inc hl
        ld de,n_pitch
        call namecmp
        jp z,em_pitch
        ld de,n_voice
        call namecmp
        jp z,em_voice
        ld de,n_tune
        call namecmp
        jp z,em_tune
em_text: call far
        dw OS_ev_expr
        call far
        dw OS_ev_pop
        ld a,(hl)
        inc hl
        or a
        jp nz,em_type
        ld a,(hl)
        inc hl
        cp 1
        jp nz,em_type
        ld a,(hl)
        inc hl
        cp 251
        jr c,em_l
        ld a,250
em_l:   ld c,a
        ld b,0
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld de,textbuf
        ld a,c
        or a
        jr z,em_z
        ldir
em_z:   xor a
        ld (de),a
        call eng_call
done:   ld sp,(savsp)
        ld bc,$7FFD
        xor a
        jp OS_ext_back-2
em_type: call far
        dw OS_err_type
em_pitch: call far
        dw OS_id_skip
        call far
        dw OS_ev_int
        ld a,d
        or a
        jp nz,em_arg
        ld a,e
        cp 24
        jp c,em_arg
        cp 57
        jp nc,em_arg
        ld (PITCH),a
        jp put_sets
em_arg: call far
        dw OS_err_arg
em_tune: call far
        dw OS_id_skip
        call far
        dw OS_ev_int
        ld a,d
        or a
        jp nz,em_arg
        ld a,e
        cp 2
        jp nc,em_arg
        ld (INTON),a
        jp put_sets
em_voice: call far
        dw OS_id_skip
        ld hl,(CH_ADD)
        ld a,(hl)
        cp 1
        jp nz,ev_num
        inc hl
        inc hl
        inc hl
        ld de,n_ay
        call namecmp
        jp z,ev_ay
        jp em_syn
ev_ay:  call far
        dw OS_id_skip
        ld a,1
        jp ev_st
ev_num: call far
        dw OS_ev_int
        ld a,d
        or a
        jp nz,em_arg
        ld a,e
        cp 2
        jp nc,em_arg
        or a
        jp z,em_arg            ; 0 was beeper; 128K is AY only
ev_st:  ld (DEVICE),a
put_sets:
        ld bc,$7FFD
        ld a,$14
        out (c),a
        ld hl,PITCH
        ld de,SETS+2
        ld bc,4
        ldir
        ld bc,$7FFD
        ld a,$10
        out (c),a
        jp done
em_syn: call far
        dw OS_err_syn
no_room: call far
        dw OS_err_nomem

; Check bank 4 is the version-4 engine, and banks 6,1,3 hold AY data.
get_sets:
        ld a,4
        ld de,engsig
        call chk_hdr
        jp nz,gs_bad
        ld hl,databanks
gs_lp:  ld a,(hl)
        or a
        jp z,gs_ok
        inc hl
        push hl
        ld de,datsig
        call chk_hdr
        pop hl
        jp nz,gs_bad
        jp gs_lp
gs_bad: ld bc,$7FFD
        ld a,$10
        out (c),a
        ld hl,m_noload
        ld de,EMBUF
        ld bc,m_noload_e-m_noload
        ldir
        ld a,E_NODATA
        ld (EMSGN),a
        jp os_err2
os_err: ld (ERR_NR),a
        ld a,$FF
        ld (EMSGN),a
        ld a,(ERR_NR)
os_err2: ld (ERR_NR),a
        ld sp,(ERR_SP)
        ld bc,$7FFD
        xor a
        jp ESTUB
gs_ok:  ld bc,$7FFD
        ld a,$14
        out (c),a
        ld hl,(SETS)
        ld de,'S'+256*'K'
        or a
        sbc hl,de
        jp z,gs_have
        ld (SETS),de
        ld hl,defaults
        ld de,SETS+2
        ld bc,4
        ldir
gs_have: ld hl,SETS+2
        ld de,PITCH
        ld bc,4
        ldir
        ld a,1
        ld (DEVICE),a
        ld bc,$7FFD
        ld a,$10
        out (c),a
        ret

; A = bank, DE = 6-byte prefix (SPKD, version, device).
; Z if the prefix matches and the header's bank byte ($C006) equals A.
chk_hdr:
        push bc
        push af
        or $10
        ld bc,$7FFD
        out (c),a
        pop af
        ld c,a
        ld hl,$C000
        ld b,6
ch_lp:  ld a,(de)
        cp (hl)
        jr nz,ch_x
        inc de
        inc hl
        djnz ch_lp
        ld a,c
        cp (hl)
ch_x:   pop bc
        ret

em_load:
        ld hl,(CH_ADD)
        inc hl
        ld (CH_ADD),hl
        ld b,4
el_lp:  push bc
        ld ix,textbuf
        ld de,17
        xor a
        scf
        call far
        dw OS_LD_BYTES
        jp nc,el_err
        ld a,(textbuf)
        cp 3
        jp nz,el_err
        ld a,(textbuf+5)
        sub '0'
        cp 8
        jp nc,el_err
        or $10
        ld (BANKM),a
        ld de,(textbuf+11)
        ld ix,$C000
        ld a,$FF
        scf
        call far
        dw OS_LD_BYTES
        push af
        ld a,$10
        ld (BANKM),a
        ld bc,$7FFD
        out (c),a
        pop af
        jp nc,el_err
        pop bc
        djnz el_lp
        jp done
el_err: ld a,$10
        ld (BANKM),a
        ld a,OS_ERR_TAPE
        jp os_err

; Page bank 4 and call the engine's say_text. Home bank 0 afterwards
; before the OpticOS stack at $C000 is switched back in.
eng_call:
        ld a,$14
        ld (BANKM),a
        ld bc,$7FFD
        out (c),a
        call ENG_SAY
        ld a,$10
        ld (BANKM),a
        ld bc,$7FFD
        out (c),a
        ret

namecmp: push hl
        push bc
        ld a,(de)
        ld b,a
        inc b
nc_lp:  ld a,(de)
        cp (hl)
        jr nz,nc_x
        inc de
        inc hl
        djnz nc_lp
nc_x:   pop bc
        pop hl
        ret

far:    ex (sp),hl
        push de
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld (TR_T),de
        pop de
        ex (sp),hl
        jp TRAMP
tr_code:
        push af
        push bc
        ld bc,$7FFD
        ld a,(BANKM)
        and $EF
        out (c),a
        pop bc
        pop af
        call 0
        push af
        push bc
        ld bc,$7FFD
        ld a,(BANKM)
        out (c),a
        pop bc
        pop af
        ret
        ds ESTUB-TRAMP-($-tr_code)
        out (c),a
        ret
tr_end:

databanks: db 6, 1, 3, 0
engsig: db "SPKD", 4, 1
datsig: db "SPKD", 3, 1
defaults: db 37, 1, 1, 1
n_say:  db 3, "say"
n_pitch: db 5, "pitch"
n_voice: db 5, "voice"
n_tune: db 4, "tune"
n_ay:   db 2, "ay"
m_noload: db "Speech not loade", 'd'+128
m_noload_e:

        include "screen.asm"
