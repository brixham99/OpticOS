' PRISM RAIN - an arcade game for OpticBASIC 128, SCREEN 2 chunky sprites.
' (c) 2026 Optica Technology Design.  Needs OpticOS 128 (extension ROM).
' Paint orbs rain down eight lanes.  Change your ship to an orb's colour
' and catch it (50 x level), or shoot it (10 x level).  An orb that lands,
' or one of the wrong colour that hits you, costs a life.
' Keys: O left, P right, Q / A change colour, SPACE fire.
' Sprites: 0-3 ship (one per colour), 4 shot, 5-16 orbs (3 x 4 colours),
' 17 burst.  18 sprites above RAMTOP: CLEAR 65367 - 128 * 18.
CLEAR 63063
hi = 0
setup
REPEAT
title
game
gameover
UNTIL FALSE
'
DEF PROC start
  RUN
ENDPROC
'
' ---- sprites and tables ----
DEF PROC setup
  LOCAL h, i
  a0 = DPEEK 23730 + 1
  DIM hc(3), cl(9), sg(9), ol(2), oy(2), oh(2), oa(2), ok(2), lo(7), pl$(3)
  hc(0) = 2: hc(1) = 4: hc(2) = 5: hc(3) = 6
  cl(1) = 16: cl(4) = 15: cl(5) = 14: cl(6) = 10: cl(7) = 11: cl(8) = 13: cl(9) = 0
  RESTORE segdata
  FOR i = 0 TO 9
    READ sg(i)
  NEXT
  RESTORE paldata
  FOR i = 0 TO 3
    READ pl$(i)
  NEXT
  SCREEN 1: BORDER 0: PAPER 0: INK 6: BRIGHT 1: CLS
  PRINT AT 11, 6; "Mixing the paints...";
  FOR h = 0 TO 3
    cl(2) = hc(h) + 8: cl(3) = hc(h)
    RESTORE shipdata: mk h
    FOR i = 0 TO 2
      RESTORE orbdata: mk 5 + i * 4 + h
    NEXT
  NEXT
  RESTORE shotdata: mk 4
  RESTORE burstdata: mk 17
ENDPROC
'
' sprite k from 8 DATA rows, top first: . clear, B bright hue, b dark hue,
' W white, Y yellow, R red, M magenta, C cyan, K black
DEF PROC mk(k)
  LOCAL r, c, a$, p
  p = a0 + 128 * k
  FOR r = 0 TO 7
    READ a$
    FOR c = 1 TO 8
      POKE p, cl(INSTR(".BbWYRMCK", MID$(a$, c, 1)))
      p = p + 1
    NEXT
  NEXT
ENDPROC
'
' ---- title ----
DEF PROC title
  LOCAL i, t$
  SCREEN 1: BORDER 0: PAPER 0: CLS
  bars 0
  t$ = "P R I S M   R A I N"
  FOR i = 1 TO LEN t$
    INK 1 + (i MOD 6)
    PRINT AT 3, 6 + i; MID$(t$, i, 1);
  NEXT
  INK 7: PRINT AT 5, 4; "Optica Technology Design";
  INK 5: PRINT AT 6, 9; "(c) 2026";
  INK 6: PRINT AT 8, 1; "Paint orbs rain down. Turn your";
  PRINT AT 9, 1; "ship to an orb's colour and";
  PRINT AT 10, 1; "catch it, or shoot it down.";
  PRINT AT 11, 1; "Don't let them land!";
  INK 7: PRINT AT 13, 3; "O / P    move left / right";
  PRINT AT 14, 3; "Q / A    change colour";
  PRINT AT 15, 3; "SPACE    fire";
  INK 4: PRINT AT 17, 3; "Catch your colour  50 x level";
  INK 5: PRINT AT 18, 3; "Shoot any orb      10 x level";
  INK 2: PRINT AT 19, 3; "Wrong colour or a landing:";
  PRINT AT 20, 3; "you lose a life (3 lives)";
  INK 3: PRINT AT 21, 3; "High score "; hi;
  bars 23
  jingle
  INK 7: PRINT AT 22, 5; "Press SPACE to start";
  REPEAT
  UNTIL NOT KEY(" ")
  REPEAT
    INK RND(7): PRINT AT 22, 5; "Press SPACE to start";
    WAIT 4
  UNTIL KEY(" ")
ENDPROC
'
DEF PROC bars(r)
  LOCAL i
  FOR i = 0 TO 31
    PAPER hc(INT(i / 2) MOD 4)
    PRINT AT r, i; " ";
  NEXT
  PAPER 0
ENDPROC
'
DEF PROC jingle
  LOCAL i, p
  RESTORE jingdata
  FOR i = 1 TO 6
    READ p
    SOUND 1, p, 13: SOUND 2, p * 2, 9
    WAIT 6
  NEXT
  SOUND
ENDPROC
'
' ---- the game ----
' Each pass of the loop reads the keys, moves the shot, and lets the orbs
' fall by adding the level's rate to a budget (fb): every whole unit moves
' the next orb down one chunk.  Sounds run on and are stopped by timers.
DEF PROC game
  LOCAL i, k, mv, qk
  SCREEN 2: BORDER 0: PAPER 0: CLS
  sc = 0: lives = 3: lv = 1: cnt = 0: hue = 0: pn = 3: py = 2
  nc = 0: nh = 0: nw = 0: nl = 0: sv = 0: sa = 0: bt = 0: bl = 0: sl = 0: sy = 0
  t1 = 0: t3 = 0: tm = 0: na = 0: fb = 0: fo = 0: old$ = "     "
  FOR i = 0 TO 2
    oa(i) = 0
  NEXT
  FOR i = 0 TO 7
    lo(i) = 0
  NEXT
  scene
  hud
  ship
  f0 = FRAMES: lp = 0
  REPEAT
    lp = lp + 1
    ' O and P move a lane a pass; Q and A change colour once a press
    mv = KEY("o") - KEY("p")
    IF mv THEN steer mv
    k = -KEY("q") - 3 * KEY("a")
    IF k <> qk THEN qk = k: IF k THEN paint k
    IF KEY(" ") AND sa = 0 THEN fire
    IF sa THEN rise
    fb = fb + rate
    IF fb >= 1 THEN fall
    IF na < mx AND RND < pr THEN spawn
    IF tm THEN timers
  UNTIL lives = 0
  fr = FRAMES - f0
  hideall
  SOUND
ENDPROC
'
DEF PROC steer(d)
  IF pn + d >= 0 AND pn + d <= 7
    pn = pn + d
    IF bt > 0 AND bl = pn THEN SPRITE 17: bt = 0
    touch
    IF lives > 0 THEN ship
  ENDIF
ENDPROC
'
DEF PROC paint(k)
  SPRITE hue: sv = 0: hue = (hue + k) MOD 4: ship
  SOUND 3, 40 + 20 * hue, 10: t3 = 2: tm = 1
ENDPROC
'
DEF PROC fire
  IF bt > 0 THEN SPRITE 17: bt = 0
  sa = 1: sl = pn: sy = py + 8
  SOUND 1, 30, 13: t1 = 5: tm = 1
  shothit
  IF sa THEN SPRITE 4, sl * 8, sy
ENDPROC
'
' the shot rises three chunks a pass
DEF PROC rise
  sy = sy + 3
  IF sy > 39
    SPRITE 4: sa = 0
  ELSE
    shothit
    IF sa THEN SPRITE 4, sl * 8, sy
  ENDIF
ENDPROC
'
' each whole unit of the budget moves every orb down a chunk; one may hit the ship, the ground or the shot
DEF PROC fall
  LOCAL i
  fb = fb - 1
  FOR i = 0 TO 2
    IF oa(i) THEN drop i
  NEXT
ENDPROC
'
DEF PROC drop(i)
  LOCAL ny
  ny = oy(i) - 1
  IF ol(i) = pn AND ny < py + 8
    oy(i) = ny: hit i
  ELSEIF ny < 2
    gone i: nl = nl + 1
    lose
  ELSEIF sa AND ol(i) = sl AND ABS(ny - sy) < 8
    oy(i) = ny: boom i
  ELSE
    oy(i) = ny: SPRITE ok(i), ol(i) * 8, ny
  ENDIF
ENDPROC
'
DEF PROC timers
  IF bt > 0
    bt = bt - 1
    IF bt = 0 THEN SPRITE 17
  ENDIF
  IF t1 > 0
    t1 = t1 - 1
    IF t1 = 0 THEN SOUND 1, 0, 0 ELSE SOUND 1, 30 + (5 - t1) * 25, 13 - t1
  ENDIF
  IF t3 > 0
    t3 = t3 - 1
    IF t3 = 0 THEN SOUND 3, 0, 0
  ENDIF
  IF bt + t1 + t3 = 0 THEN tm = 0
ENDPROC
'
' level settings: how fast the orbs fall, how many at once, how often new ones come
DEF PROC speed
  rate = 0.5 + 0.1 * lv
  IF rate > 1 THEN rate = 1
  mx = 1 + INT((lv + 1) / 2)
  IF mx > 3 THEN mx = 3
  pr = 0.08 + 0.02 * lv
ENDPROC
'
DEF PROC spawn
  LOCAL i, j, l, ok2
  i = -1
  FOR j = 0 TO 2
    IF oa(j) = 0 THEN i = j
  NEXT
  IF i >= 0
    ' a lane with no orb, not the burst's lane, and not just above the shot
    REPEAT
      l = RND(8) - 1: ok2 = 1
      IF lo(l) THEN ok2 = 0
      IF bt > 0 AND bl = l THEN ok2 = 0
      IF sa AND sl = l AND sy > 23 THEN ok2 = 0
    UNTIL ok2
    oa(i) = 1: ol(i) = l: lo(l) = i + 1: oy(i) = 32: oh(i) = RND(4) - 1
    ok(i) = 5 + i * 4 + oh(i): na = na + 1
    SPRITE ok(i), l * 8, 32
  ENDIF
ENDPROC
'
' orb i is caught, shot or lands: hide it and free its lane
DEF PROC gone(i)
  SPRITE ok(i): oa(i) = 0: lo(ol(i)) = 0: na = na - 1
ENDPROC
'
' an orb reaches the ship in its lane (before it is drawn over it)
DEF PROC touch
  LOCAL j
  j = lo(pn)
  IF j
    IF oy(j - 1) < py + 8 THEN hit j - 1
  ENDIF
ENDPROC
'
DEF PROC hit(i)
  gone i
  IF oh(i) = hue
    sc = sc + 50 * lv: nc = nc + 1
    SOUND 3, 142, 13: WAIT 2: SOUND 3, 113, 13: WAIT 2: SOUND 3, 95, 13: t3 = 3: tm = 1
    score
    tally
  ELSE
    nw = nw + 1
    lose
  ENDIF
ENDPROC
'
' the shot meets an orb in its lane
DEF PROC shothit
  LOCAL j
  j = lo(sl)
  IF j
    IF ABS(oy(j - 1) - sy) < 8 THEN boom j - 1
  ENDIF
ENDPROC
'
DEF PROC boom(i)
  gone i
  IF sa THEN SPRITE 4: sa = 0
  bl = ol(i): bt = 3: tm = 1
  SPRITE 17, bl * 8, INT(oy(i))
  NOISE 2, 12, 16: ENVELOPE 1500, 0
  sc = sc + 10 * lv: nh = nh + 1
  score
  tally
ENDPROC
'
DEF PROC tally
  cnt = cnt + 1
  IF cnt >= 8 THEN levelup
ENDPROC
'
DEF PROC levelup
  LOCAL i
  cnt = 0: lv = lv + 1
  hideall
  RESTORE updata
  FOR i = 1 TO 5
    READ p
    SOUND 1, p, 14: SOUND 3, p / 2, 10
    BORDER hc(i MOD 4)
    WAIT 4
  NEXT
  SOUND: BORDER 0
  scene
  hud
  ship
ENDPROC
'
DEF PROC lose
  LOCAL i
  hideall
  t1 = 0: t3 = 0: tm = 0
  NOISE 2, 25, 16: ENVELOPE 6000, 0
  FOR i = 1 TO 12
    SOUND 1, 200 + 60 * i, 14
    BORDER 2 * (i MOD 2)
    WAIT 2
  NEXT
  SOUND: BORDER 0
  lives = lives - 1
  hud
  IF lives > 0
    WAIT 25
    ship
  ENDIF
ENDPROC
'
' hide every sprite that is showing, highest number first
DEF PROC hideall
  LOCAL i
  IF bt > 0 THEN SPRITE 17: bt = 0
  FOR i = 2 TO 0 STEP -1
    IF oa(i) THEN gone i
  NEXT
  na = 0
  IF sa THEN SPRITE 4: sa = 0
  IF sv THEN SPRITE hue: sv = 0
ENDPROC
'
DEF PROC ship
  SPRITE hue, pn * 8, py: sv = 1
ENDPROC
'
' ---- the picture: bands of colour (a new palette each level), stars, ground ----
DEF PROC scene
  LOCAL i, p$, x, y, c
  speed
  p$ = pl$((lv - 1) MOD 4)
  FOR i = 0 TO 17
    BOX 0, 38 - 2 * i, 64, 2, INSTR("0123456789ABCDEF", MID$(p$, i + 1, 1)) - 1
  NEXT
  RESTORE stardata
  FOR i = 1 TO 12
    READ x, y, c
    PLOT x, y, c
  NEXT
  BOX 0, 0, 64, 4, 4
  FOR i = 0 TO 7
    BOX i * 8, 2, 4, 2, 12
    BOX i * 8 + 4, 0, 4, 2, 12
    PLOT i * 8 + 3, 1, hc(i MOD 4) + 8: PLOT i * 8 + 4, 1, hc(i MOD 4) + 8
  NEXT
ENDPROC
'
' ---- score, level and lives in the top strip ----
DEF PROC hud
  LOCAL i
  BOX 0, 42, 64, 6, 0
  FOR i = 0 TO 7
    BOX i * 8, 40, 8, 2, hc(i MOD 4) + 8
  NEXT
  old$ = "     "
  score
  digit 32, lv, 13
  FOR i = 0 TO 2
    IF i < lives
      BOX 61 - 4 * i, 44, 3, 2, 10: PLOT 61 - 4 * i, 46, 10: PLOT 63 - 4 * i, 46, 10
      PLOT 62 - 4 * i, 43, 10
    ENDIF
  NEXT
  IF sc > hi THEN hi = sc
ENDPROC
'
DEF PROC score
  LOCAL i, s$, d
  s$ = RIGHT$("00000" + STR$ sc, 5)
  FOR i = 1 TO 5
    IF MID$(s$, i, 1) <> MID$(old$, i, 1) THEN digit 1 + 4 * (i - 1), VAL MID$(s$, i, 1), 14
  NEXT
  old$ = s$
  IF sc > hi THEN hi = sc
ENDPROC
'
' a 3 x 5 seven-segment digit with its bottom-left corner at (x, 43)
DEF PROC digit(x, d, c)
  LOCAL m
  m = sg(d)
  BOX x, 43, 3, 5, 0
  IF m AND 1 THEN BOX x, 47, 3, 1, c
  IF m AND 2 THEN BOX x + 2, 45, 1, 3, c
  IF m AND 4 THEN BOX x + 2, 43, 1, 3, c
  IF m AND 8 THEN BOX x, 43, 3, 1, c
  IF m AND 16 THEN BOX x, 43, 1, 3, c
  IF m AND 32 THEN BOX x, 45, 1, 3, c
  IF m AND 64 THEN BOX x, 45, 3, 1, c
ENDPROC
'
' ---- game over ----
DEF PROC gameover
  LOCAL i
  SCREEN 1: BORDER 0: PAPER 0: CLS
  bars 0
  t$ = "G A M E   O V E R"
  FOR i = 1 TO LEN t$
    INK 2 + (i MOD 5)
    PRINT AT 4, 7 + i; MID$(t$, i, 1);
  NEXT
  INK 7: PRINT AT 8, 9; "Score   "; sc;
  INK 6: PRINT AT 10, 9; "Level   "; lv;
  INK 5: PRINT AT 12, 9; "Best    "; hi;
  INK 4: PRINT AT 14, 9; "Caught  "; nc;
  INK 3: PRINT AT 16, 9; "Shot    "; nh;
  IF sc >= hi AND sc > 0 THEN INK 6: PRINT AT 18, 8; "A new high score!";
  INK 7: PRINT AT 20, 4; "Optica Technology Design";
  bars 23
  NOISE 2, 31, 16: ENVELOPE 9000, 0: SOUND 1, 1200, 12: WAIT 20: SOUND 1, 1600, 10: WAIT 30: SOUND
  INK 7: PRINT AT 22, 6; "SPACE to play again";
  REPEAT
  UNTIL NOT KEY(" ")
  REPEAT
  UNTIL KEY(" ")
ENDPROC
'
' ---- data ----
DEF PROC shipdata
DATA "...WW...", "...WW...", "..bBBb..", "..BCCB..", ".bBBBBb.", "bBBBBBBb", "B.YRRY.B", "...RR..."
ENDPROC
DEF PROC orbdata
DATA "..bbbb..", ".bBBBBb.", "bBWBBBBb", "bBWBBBBb", "bBBBBBBb", ".bBBBBb.", "..bbbb..", "........"
ENDPROC
DEF PROC shotdata
DATA "........", "........", "........", "........", "........", "...WW...", "...YY...", "...MM..."
ENDPROC
DEF PROC burstdata
DATA "W..Y...W", ".M..C.Y.", "..YWWM..", "Y.WWWW.C", "C.WWWW.Y", "..MWWY..", ".Y.C..M.", "W...Y..W"
ENDPROC
' seven-segment patterns for 0-9 (a=1 top, b=2, c=4, d=8 bottom, e=16, f=32, g=64)
DEF PROC segdata
DATA 63, 6, 91, 79, 102, 109, 125, 7, 127, 111
ENDPROC
' sky bands, top to bottom, one hex colour (0-F) per two rows, for levels 1-4 (then
' again); the lowest bands, behind the ship, avoid the four ship colours
DEF PROC paldata
DATA "0000011119933BB311", "000001111559955311", "1111003399BB22B333", "000004400550011999"
ENDPROC
DEF PROC stardata
DATA 5, 39, 15, 13, 36, 14, 22, 37, 13, 30, 35, 15, 41, 38, 14, 50, 36, 15
DATA 58, 34, 13, 9, 30, 15, 36, 28, 14, 46, 31, 13, 26, 24, 15, 55, 26, 14
ENDPROC
DEF PROC jingdata
DATA 254, 190, 151, 127, 151, 95
ENDPROC
DEF PROC updata
DATA 190, 151, 127, 95, 63
ENDPROC
