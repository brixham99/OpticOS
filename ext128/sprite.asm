; =====================================================================
; OpticBASIC 128 extension ROM: masked sprites
; (c) 2026 Optica Technology Design.  Clean-room.
;
;   SPRITE k,x,y    show sprite k (0-63) with its bottom-left at (x,y),
;                   as BOX; if it was showing, its old place is restored
;                   first.  x -16..255, y -16..191; off-screen parts clip.
;   SPRITE k        hide it (put the background back)
; SCREEN 0/1: 16 x 16 pixels, any pixel position.  SCREEN 2: 8 x 8 chunks,
; whole-chunk steps, each chunk its own colour (x -16..127 there).
;
; Sprites live above RAMTOP, below the UDGs: CLEAR 65367-128*n makes room
; for n.  Sprite k is 128 bytes at DPEEK 23730+1+128*k:
;   SCREEN 0/1  +0 image, 16 rows of 2 bytes (left byte first)
;               +32 mask, the same layout; 1 = the sprite covers the pixel
;               +64 saved background (48)
;   SCREEN 2    +0 64 chunk colours, 8 rows of 8 from the top;
;               16 or more = see-through
;               +64 saved background (32, two chunks a byte)
;   both        +112 x (2), +114 top row, +115/+116 shown tag and its
;               complement (anything else = hidden)
; Hide sprites in the reverse order of showing them where they overlap,
; and before CLS or SCREEN.  Leave the data alone while it is showing.
; =====================================================================

RAMTOP  equ $5CB2
SPV     equ $5B62               ; NBUF: free while a statement runs here
SP_OP   equ SPV                 ; 0 restore, 1 draw
SP_CB   equ SPV+1               ; hi-res: first byte column (signed)
SP_SH   equ SPV+2               ;         shift 0-7
SP_ROW  equ SPV+3               ;         screen row (signed)
SP_BUF  equ SPV+4               ;         shifted image (3), mask (3)
SP_I    equ SPV+1               ; chunky: chunk index 0-63
SP_SRC  equ SPV+2               ;         data pointer (2)
SP_SAV  equ SPV+4               ;         save pointer (2)

es_spr: call tr_set
        call sfar
        dw OS_id_skip
        ld b,64
        call arg_lt
        ld h,e
        ld l,0
        srl h
        rr l                    ; HL = 128 k
        ld de,(RAMTOP)
        inc de
        add hl,de
        push hl
        ld de,128
        add hl,de
        ex de,hl
        ld hl,(UDG)
        or a
        sbc hl,de
        jp c,os_rng             ; not inside the reserved area
        pop ix
        ld a,(ix+115)           ; showing (in this kind of screen)? restore
        ld c,a
        xor (ix+116)
        inc a
        jr nz,sp_hid
        call smode
        inc a
        cp c
        ld a,0
        call z,walk
sp_hid: xor a
        ld (ix+115),a
        ld (ix+116),a
        ld hl,(CH_ADD)
        ld a,(hl)
        call sfar
        dw OS_is_end
        jr z,sp_end
        call comma
        call sfar
        dw OS_ev_int
        call sp_rng
        push de
        call comma
        call sfar
        dw OS_ev_int
        call sp_rng
        ld a,d
        or a
        jr nz,sp_y
        ld a,e
        cp 192
        jp nc,os_rng
sp_y:   pop hl
        ld (ix+112),l
        ld (ix+113),h
        call smode
        jr z,sp_hr
        cp 2
        jp nz,os_rng            ; not in SCREEN 3
        ld a,h
        or a
        jr nz,sp_c
        bit 7,l
        jp nz,os_rng
sp_c:   ld a,40                 ; chunky: top row = 47 - 7 - y
        jr sp_t
sp_hr:  ld a,176                ; hi-res: 191 - 15 - y
sp_t:   sub e
        ld (ix+114),a
        ld a,1
        call walk
        call smode
        inc a
        ld (ix+115),a
        cpl
        ld (ix+116),a
sp_end: call smode
        cp 2
        jp nz,back_ok
        call b7_in              ; SCREEN 2: show the changed cells at once
        call auto_show
        call b7_out
        jp back_ok
smode:  ld a,(SMODE)
        and 3
        ret
; sp_rng: DE must be -16..255
sp_rng: ld a,d
        or a
        ret z
        inc a
        jp nz,os_rng
        ld a,e
        cp $F0
        jp c,os_rng
        ret
; walk: A = 0 restore / 1 draw, at the record's place, for this screen
walk:   ld (SP_OP),a
        push ix
        call smode
        call z,hwalk
        call smode
        cp 2
        call z,cwalk
        pop ix
        ret

; hwalk: SCREEN 0/1, straight onto screen 5
hwalk:  ld l,(ix+112)
        ld h,(ix+113)
        ld a,l
        and 7
        ld (SP_SH),a
        sra h
        rr l
        sra h
        rr l
        sra h
        rr l
        ld a,l
        ld (SP_CB),a
        ld a,(ix+114)
        ld (SP_ROW),a
        push ix
        pop hl
        ld de,64
        add hl,de
        ex de,hl                ; DE = saved background
        ld b,16
hw_row: push bc
        ld a,(SP_ROW)
        cp 192
        jr nc,hw_off
        ld b,a
        ld c,0
        call pix0               ; HL = the row's first byte
        ld a,(SP_OP)
        or a
        call nz,hshift
        ld a,(SP_CB)
        ld c,a
        ld b,3
        push ix
        ld ix,SP_BUF
hw_col: ld a,c
        cp 32
        jr nc,hw_cn
        push hl
        or l
        ld l,a
        ld a,(SP_OP)
        or a
        ld a,(de)
        jr z,hw_put
        ld a,(hl)
        ld (de),a
        ld a,(ix+3)
        cpl
        and (hl)
        or (ix+0)
hw_put: ld (hl),a
        pop hl
hw_cn:  inc de
        inc ix
        inc c
        djnz hw_col
        pop ix
        jr hw_nx
hw_off: inc de
        inc de
        inc de
hw_nx:  ld hl,SP_ROW
        inc (hl)
        inc ix
        inc ix
        pop bc
        djnz hw_row
        ret
; hshift: this row's image and mask, shifted right SP_SH, -> SP_BUF
hshift: push hl
        push de
        ld h,(ix+0)
        ld l,(ix+1)
        ld d,(ix+32)
        ld e,(ix+33)
        ld a,(SP_SH)
        ld b,a
        inc b
        xor a
        ld c,a
        jr hs_t
hs_l:   srl h
        rr l
        rra
        srl d
        rr e
        rr c
hs_t:   djnz hs_l
        ld (SP_BUF+2),a
        ld a,c
        ld (SP_BUF+5),a
        ld a,h
        ld (SP_BUF),a
        ld a,l
        ld (SP_BUF+1),a
        ld a,d
        ld (SP_BUF+3),a
        ld a,e
        ld (SP_BUF+4),a
        pop de
        pop hl
        ret

; cwalk: SCREEN 2, through the framebuffer in bank 7 (one chunk at a time,
; so the record itself is only read with bank 0 in)
cwalk:  push ix
        pop hl
        ld (SP_SRC),hl
        ld de,64
        add hl,de
        ld (SP_SAV),hl
        xor a
        ld (SP_I),a
cw_lp:  ld a,(SP_I)
        and 7
        add a,(ix+112)
        cp 64
        jr nc,cw_nx
        ld b,a                  ; B = x
        ld a,(SP_I)
        rrca
        rrca
        rrca
        and 7
        add a,(ix+114)
        cp 48
        jr nc,cw_nx
        ld c,a                  ; C = row from the top
        ld hl,(SP_SAV)
        ld a,(SP_OP)
        or a
        jr nz,cw_dr
        ld a,(SP_I)             ; restore: the saved nibble
        rra
        ld a,(hl)
        jr nc,cw_lo
        rrca
        rrca
        rrca
        rrca
cw_lo:  and 15
        ld d,a
        call cpix
        jr cw_nx
cw_dr:  ld hl,(SP_SRC)
        ld d,(hl)
        call cpix
        ld hl,(SP_SAV)
        ld a,(SP_I)
        rra
        ld a,e
        jr nc,cw_ev
        rlca
        rlca
        rlca
        rlca
        ld e,a
        ld a,(hl)
        and 15
        or e
cw_ev:  ld (hl),a
cw_nx:  ld hl,(SP_SRC)
        inc hl
        ld (SP_SRC),hl
        ld hl,SP_I
        ld a,(hl)
        inc (hl)
        rra
        jr nc,cw_n2
        ld hl,(SP_SAV)
        inc hl
        ld (SP_SAV),hl
cw_n2:  ld a,(SP_I)
        cp 64
        jr nz,cw_lp
        ret
; cpix: B = x, C = row, D = colour (16+ = leave it) -> E = the old colour
cpix:   push ix                 ; (b7_in uses IX)
        call b7_in
        call pix_addr
        ld e,(hl)
        ld a,d
        cp 16
        jr nc,cp_x
        push de
        call plot
        pop de
cp_x:   call b7_out
        pop ix
        ret

n_sprite: db 6, "sprite"
