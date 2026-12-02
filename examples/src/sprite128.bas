' Masked sprites in SCREEN 1 (16 x 16 pixels) and SCREEN 2 (8 x 8 chunks).
' Five sprites above RAMTOP: CLEAR 65367 - 128 * 5.  Press a key at each pause.
CLEAR 64727
a = DPEEK 23730 + 1
SCREEN 1: BORDER 1: PAPER 1: INK 7: CLS
FOR i = 1 TO 22
PRINT "Sprites over busy text: OpticOS ";
NEXT i
FOR x = 0 TO 255 STEP 16
PLOT x, 0: DRAW TO 255 - x, 175
NEXT x
FOR r = 0 TO 15
m = 0: v = 0
FOR c = 0 TO 15
q = (c - 7.5) ^ 2 + (r - 7.5) ^ 2
b = INT(2 ^ (15 - c) + 0.5)
IF q < 60 THEN m = m + b
IF q < 60 AND (q > 30 OR (c + r) MOD 4 = 0) THEN v = v + b
NEXT c
POKE a + 2 * r, INT(v / 256): POKE a + 2 * r + 1, v - 256 * INT(v / 256)
POKE a + 32 + 2 * r, INT(m / 256): POKE a + 33 + 2 * r, m - 256 * INT(m / 256)
NEXT r
copy
gate
SPRITE 0, -8, 100: SPRITE 1, 248, 60: SPRITE 2, 120, -8
SPRITE 3, 60, 184: SPRITE 4, 100, 120
gate
FOR x = -16 TO 255 STEP 3
SPRITE 4, x, 96 - x / 4
WAIT 1
NEXT x
gate
SPRITE 4: SPRITE 3: SPRITE 2: SPRITE 1: SPRITE 0
gate
SCREEN 2: PAPER 0: CLS
FOR i = 0 TO 7
BOX i * 8, 0, 4, 48, i + 8
BOX 0, i * 6, 64, 2, 7 - i
NEXT i
FOR r = 0 TO 7: FOR c = 0 TO 7
q = (c - 3.5) ^ 2 + (r - 3.5) ^ 2
v = 16
IF q < 15 THEN v = 14
IF q < 6 THEN v = 10
IF r = 2 AND (c = 2 OR c = 5) THEN v = 0
POKE a + 8 * r + c, v
NEXT c: NEXT r
copy
gate
SPRITE 0, -4, 20: SPRITE 1, 60, 10: SPRITE 2, 30, -4
SPRITE 3, 12, 44: SPRITE 4, 24, 22
gate
FOR x = -8 TO 63
SPRITE 4, x, 20 + 10 * SIN(x / 6)
WAIT 2
NEXT x
gate
SPRITE 4: SPRITE 3: SPRITE 2: SPRITE 1: SPRITE 0
gate
SCREEN 1
END
DEF copy
FOR k = 1 TO 4: FOR i = 0 TO 63: POKE a + 128 * k + i, PEEK(a + i): NEXT i: NEXT k
ENDPROC
DEF gate
REPEAT
UNTIL INKEY$ <> ""
REPEAT
UNTIL INKEY$ = ""
ENDPROC
