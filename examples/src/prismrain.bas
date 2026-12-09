' PRISM RAIN - an arcade game for OpticBASIC 128, SCREEN 2 chunky sprites.
' (c) 2026 Optica Technology Design.  Needs OpticOS 128 (extension ROM).
' Paint orbs rain down eight lanes.  Change your ship to an orb's colour
' and catch it (50 x level), or shoot it (10 x level).  An orb that lands,
' or one of the wrong colour that hits you, costs a life.
' Keys: O left, P right (a tap moves one chunk; held, 2 chunks every 6 frames), Q / A change colour, SPACE fire.
' Sprites: 0-3 ship (one per colour), 4 shot, 5-16 orbs (3 x 4 colours),
' 17 burst.  18 sprites above RAMTOP: CLEAR 65367 - 128 * 18.
CLEAR 63063
hi = 0
probe
IF nok THEN norom: END
setup
REPEAT
title
game
gameover
UNTIL FALSE
'
'
' ---- the game ----
' Each pass of the loop reads the keys and runs whatever is due.  Everything is
' paced by FRAMES, not by passes: a new press moves the ship one chunk and while held
' it moves 2 chunks every 6 frames, the shot rises 3 chunks every 4, the orbs fall a
' chunk every 11 - 2 * level frames (at least 3) and the sound timers tick every 8.
' A long pass catches up the steps that came due, a few at most.  A pass with nothing due is short (about a frame
' and a half), so keys are read often.  Hot PROCs come first: PROC lookup is a
' linear search in program order.
DEF PROC game
  LOCAL i, k, mv, qk
  SCREEN 2: BORDER 0: PAPER 0: CLS
  sc = 0: lives = 3: lv = 1: cnt = 0: hue = 0: sx = 24: py = 2: la = 3: lb = 8: pm = 0
  nc = 0: nh = 0: nw = 0: nl = 0: sv = 0: sa = 0: bt = 0: bl = 0: sl = 0: sy = 0: s1 = 0: s2 = 8
  t1 = 0: te = 0: tp = 0: tc = 0: jn = 0: jf = 0: cp = 100: tm = 0: bi = 0: bd = 16: sq = 24: na = 0
  FOR i = 0 TO 2
    oa(i) = 0
  NEXT
  FOR i = 0 TO 7
    lo(i) = 0
  NEXT
  lo(8) = 0
  scene
  hud
  ship
  rearm
  nf = 0: tf = 0: bf = FRAMES + 16
  REPEAT
    ' O and P: a new press moves the ship one chunk; while held, after a short delay,
    ' it moves 2 chunks every 6 frames.  Steps that came due during a long pass are
    ' caught up, at most 3 steps a pass
    mv = KEY("o") - KEY("p")
    IF mv
      IF mv <> pm
        steer mv: mf = FRAMES + 10: pm = mv
      ELSEIF FRAMES >= mf
        rp = 0
        REPEAT
          steer 2 * mv: mf = mf + 6: rp = rp + 1
        UNTIL FRAMES < mf OR rp = 3
        IF FRAMES >= mf THEN mf = FRAMES
      ENDIF
    ELSE
      pm = 0
    ENDIF
    k = -KEY("q") - 3 * KEY("a")
    IF k <> qk THEN qk = k: IF k THEN paint k
    IF sa
      rp = 0
      REPEAT
        IF FRAMES < nf OR sa = 0 THEN EXIT REPEAT
        rise: nf = nf + 4: rp = rp + 1
      UNTIL rp = 4
      IF FRAMES >= nf THEN nf = FRAMES
    ELSE
      IF KEY(" ") THEN fire
    ENDIF
    IF na
      IF FRAMES >= fq
      rp = 0
      REPEAT
        IF FRAMES < fq OR na = 0 THEN EXIT REPEAT
        fall: fq = fq + og: rp = rp + 1
      UNTIL rp = 4
      IF FRAMES >= fq THEN fq = FRAMES
      ENDIF
    ENDIF
    IF na < mx THEN IF FRAMES >= sf THEN spawn: IF FRAMES >= sf THEN sf = FRAMES + 1
    IF tm
      IF FRAMES >= tf
      rp = 0
      REPEAT
        IF FRAMES < tf OR tm = 0 THEN EXIT REPEAT
        timers: IF jn > 0 THEN tf = jf ELSE tf = tf + 8
        rp = rp + 1
      UNTIL rp = 3
      IF FRAMES >= tf THEN tf = FRAMES
      ENDIF
    ENDIF
    IF FRAMES >= bf
      bi = (bi + 1) AND 7
      IF jn + tp + tc + te + t1 = 0 THEN SOUND 3, bs(bi), 5
      bf = FRAMES + bd
    ENDIF
  UNTIL lives = 0
  hideall
  SOUND
ENDPROC
'
DEF PROC steer(d)
  LOCAL nx
  nx = sx + d
  IF nx < 0 THEN nx = 0
  IF nx > 56 THEN nx = 56
  IF nx <> sx
    ' the burst is drawn over the ship's place, so it goes first
    IF bt > 0
      IF ABS(bl * 8 - sx) < 8 OR ABS(bl * 8 - nx) < 8 THEN SPRITE 17: bt = 0
    ENDIF
    sx = nx: la = sx >> 3: lb = 8
    IF sx > la * 8 THEN lb = la + 1
    sv = 2
    IF na THEN touch
    ' a lost life redraws the ship itself (sv = 1), or the game is over (sv = 0)
    IF sv = 2 THEN SPRITE hue, sx, py: sv = 1
  ENDIF
ENDPROC
'
' an orb reaches the ship in the lanes its sprite covers (before it is drawn over it)
DEF PROC touch
  jq = lo(la)
  IF jq THEN IF oy(jq - 1) < 10 THEN hit jq - 1
  jq = lo(lb)
  IF jq THEN IF oy(jq - 1) < 10 THEN hit jq - 1
ENDPROC
'
' each whole unit of the budget moves every orb down a chunk; one may hit the ship, the ground or the shot
DEF PROC fall
  IF oa(0)
    fy = oy(0) - 1
    IF fy > 9
      oy(0) = fy
      IF sa
        IF ABS(ox(0) - sl) < 8 AND ABS(fy - sy) < 8 THEN boom 0: fy = 0
      ENDIF
      IF fy THEN SPRITE ok(0), ox(0), fy
    ELSE
      drop 0
    ENDIF
  ENDIF
  IF oa(1)
    fy = oy(1) - 1
    IF fy > 9
      oy(1) = fy
      IF sa
        IF ABS(ox(1) - sl) < 8 AND ABS(fy - sy) < 8 THEN boom 1: fy = 0
      ENDIF
      IF fy THEN SPRITE ok(1), ox(1), fy
    ELSE
      drop 1
    ENDIF
  ENDIF
  IF oa(2)
    fy = oy(2) - 1
    IF fy > 9
      oy(2) = fy
      IF sa
        IF ABS(ox(2) - sl) < 8 AND ABS(fy - sy) < 8 THEN boom 2: fy = 0
      ENDIF
      IF fy THEN SPRITE ok(2), ox(2), fy
    ELSE
      drop 2
    ENDIF
  ENDIF
ENDPROC
'
DEF PROC drop(i)
  LOCAL ny
  ny = oy(i) - 1
  IF ny < py + 8 AND ABS(ol(i) * 8 - sx) < 8
    oy(i) = ny: hit i
  ELSEIF ny < 2
    gone i: nl = nl + 1
    lose 0
  ELSEIF sa AND ABS(ol(i) * 8 - sl) < 8 AND ABS(ny - sy) < 8
    oy(i) = ny: boom i
  ELSE
    oy(i) = ny: SPRITE ok(i), ol(i) * 8, ny
  ENDIF
ENDPROC
'
' the shot rises three chunks a pass
DEF PROC rise
  sy0 = sy
  sy = sy + 3
  IF sy > 39
    SPRITE 4: sa = 0
  ELSE
    IF na THEN shothit
    IF sa THEN SPRITE 4, sl, sy
  ENDIF
ENDPROC
'
DEF PROC fire
  IF bt > 0 THEN SPRITE 17: bt = 0
  sa = 1: sl = sx: sy = py + 8: sy0 = sy: nf = FRAMES + 4
  s1 = sl >> 3: s2 = 8
  IF sl > s1 * 8 THEN s2 = s1 + 1
  sq = 24
  SOUND 1, 24, 14: SOUND 2, 25, 14
  t1 = 6: tm = 1: tf = FRAMES + 8
  IF na THEN shothit
  IF sa THEN SPRITE 4, sl, sy
ENDPROC
'
' the shot meets an orb in the lanes its sprite covers
DEF PROC shothit
  jq = lo(s1)
  IF jq THEN IF oy(jq - 1) > sy0 - 8 AND oy(jq - 1) < sy + 8 THEN boom jq - 1
  jq = lo(s2)
  IF jq AND sa THEN IF oy(jq - 1) > sy0 - 8 AND oy(jq - 1) < sy + 8 THEN boom jq - 1
ENDPROC
'
DEF PROC boom(i)
  gone i
  IF sa THEN SPRITE 4: sa = 0
  bl = ol(i): bt = 3: tm = 1: tf = FRAMES + 8
  SPRITE 17, bl * 8, INT(oy(i))
  snd_boom
  sc = sc + 10 * lv: nh = nh + 1
  score
  tally
ENDPROC
'
DEF PROC hit(i)
  gone i
  IF oh(i) = hue
    sc = sc + 50 * lv: nc = nc + 1
    snd_catch hue
    score
    tally
  ELSE
    nw = nw + 1
    lose 1
  ENDIF
ENDPROC
'
' orb i is caught, shot or lands: hide it and free its lane
DEF PROC gone(i)
  SPRITE ok(i): oa(i) = 0: lo(ol(i)) = 0: na = na - 1: sf = FRAMES + RND(sn)
ENDPROC
'
DEF PROC timers
  IF jn > 0
    IF FRAMES >= jf THEN jstep
    IF jn > 0 THEN tf = jf
  ENDIF
  IF bt > 0
    bt = bt - 1
    IF bt = 0 THEN SPRITE 17
  ENDIF
  IF t1 > 0
    t1 = t1 - 1
    IF t1 = 0
      SOUND 1, 0, 0: SOUND 2, 0, 0
    ELSE
      sq = sq * 1.6
      SOUND 1, INT(sq), 14 - (6 - t1): SOUND 2, INT(sq) + 1, 14 - (6 - t1)
    ENDIF
  ENDIF
  IF te > 0
    te = te - 1
    IF te = 2 THEN NOISE 2, 14, 16: SOUND 1, 640, 16: SOUND 3, 1500, 16
    IF te = 1 THEN NOISE 2, 27, 16: SOUND 1, 900, 16: SOUND 3, 2100, 16
    IF te = 0 THEN SOUND 1, 0, 0: SOUND 3, 0, 0: NOISE 2, 0, 0
  ENDIF
  IF tp > 0
    tp = tp - 1
    IF tp = 2 THEN SOUND 1, INT(cp / 2), 16
    IF tp = 1 THEN SOUND 2, INT(cp * 0.4), 16
    IF tp = 0 THEN SOUND 1, 0, 0: SOUND 2, 0, 0: SOUND 3, 0, 0
  ENDIF
  IF tc > 0
    tc = tc - 1
    IF tc = 1 THEN SOUND 2, INT(cp * 0.8), 8: SOUND 3, INT(cp * 0.53), 8
    IF tc = 0 THEN SOUND 2, 0, 0: SOUND 3, 0, 0
  ENDIF
  IF bt + t1 + te + tp + tc + jn = 0 THEN tm = 0
ENDPROC
'
DEF PROC jstep
  LOCAL s
  s = jn - 1
  IF s <= 6
    SOUND 1, jm(s), 14
  ELSE
    SOUND 1, 0, 0
  ENDIF
  IF s >= 1 AND s <= 7 THEN SOUND 2, jm(s - 1), 9
  IF s >= 2 AND s <= 8 THEN SOUND 3, jm(s - 2), 5
  BORDER hc(s MOD 4)
  IF s = 9
    ENVELOPE 4000, 0
    SOUND 1, 212, 16: SOUND 2, 168, 16: SOUND 3, 141, 16
  ENDIF
  IF s = 14 THEN SOUND: BORDER 0: jn = -1
  jn = jn + 1: jf = jf + 7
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
      IF sa AND ABS(l * 8 - sl) < 8 AND sy > 23 THEN ok2 = 0
    UNTIL ok2
    IF na = 0 THEN fq = FRAMES + og
    sf = FRAMES + RND(sn)
    oa(i) = 1: ol(i) = l: ox(i) = l * 8: lo(l) = i + 1: oy(i) = 32: oh(i) = RND(4) - 1
    ok(i) = 5 + i * 4 + oh(i): na = na + 1
    SPRITE ok(i), ox(i), 32
  ENDIF
ENDPROC
'
DEF PROC paint(k)
  SPRITE hue: sv = 0: hue = (hue + k) MOD 4: ship
  snd_paint
ENDPROC
'
DEF PROC ship
  SPRITE hue, sx, py: sv = 1
ENDPROC
'
DEF PROC rearm
  fq = FRAMES + og: sf = FRAMES + RND(sn): mf = 0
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
DEF PROC lose(k)
  hideall
  snd_lose k
  lives = lives - 1
  BOX 61 - 4 * lives, 43, 3, 4, 0
  IF lives > 0
    WAIT 25
    ship
    rearm
  ENDIF
ENDPROC
'
DEF PROC tally
  cnt = cnt + 1
  IF cnt >= 8 THEN levelup
ENDPROC
'
DEF PROC levelup
  cnt = 0: lv = lv + 1
  hideall
  scene
  hud
  ship
  rearm
  snd_level
ENDPROC
'
DEF PROC score
  LOCAL i, t, e
  t = sc DIV 10
  FOR i = 3 TO 0 STEP -1
    e = t MOD 10: t = t DIV 10
    IF e <> od(i)
      od(i) = e: digit 1 + 4 * i, e, 14
    ELSEIF t = 0
      EXIT FOR
    ENDIF
  NEXT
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
' an orb shot: a crack of noise that darkens to a rumble (channel 2) over a
' falling tone (channel 1) and a low thump (channel 3), all on one decay
DEF PROC snd_boom
  ENVELOPE 2400, 0
  NOISE 2, 4, 16: SOUND 1, 420, 16: SOUND 3, 1000, 16
  t1 = 0: te = 3: tm = 1: tf = FRAMES + 8
ENDPROC
'
' an orb caught: a major chord on the three channels (root, third, fifth),
' a different note for each colour, with an octave sparkle on top
DEF PROC snd_catch(h)
  cp = INT(hp(h) / 2)
  ENVELOPE 2600, 0
  SOUND 1, cp, 16: SOUND 2, INT(cp * 0.8), 16: SOUND 3, INT(cp * 0.67), 16
  tp = 3: tm = 1: tf = FRAMES + 8
ENDPROC
'
' a colour change: that colour's note and a fifth above it, then up a third
DEF PROC snd_paint
  cp = hp(hue)
  SOUND 2, cp, 8: SOUND 3, INT(cp * 0.67), 8
  tc = 2: tm = 1: tf = FRAMES + 8
ENDPROC
'
' level-up jingle, played from the loop: a rising C major arpeggio on channel 1
' with echoes one and two steps later on channels 2 and 3, then a ringing chord
DEF PROC snd_level
  jn = 1: jf = FRAMES: tm = 1: tf = FRAMES
ENDPROC
'
' a landing or a wrong colour costs a life: k = 0 noise crash with two
' clashing tones sliding down, k = 1 a growl (the envelope as a 77 Hz saw
' wave in the volume of two clashing tones) sliding down
DEF PROC snd_lose(k)
  LOCAL i, p
  t1 = 0: te = 0: tp = 0: tc = 0: jn = 0: tm = 0
  IF k
    ENVELOPE 90, 8
    SOUND 1, 380, 16: SOUND 3, 401, 16
  ELSE
    NOISE 2, 6, 16: ENVELOPE 6000, 0
  ENDIF
  FOR i = 1 TO 12
    p = 200 + 45 * i
    IF k THEN SOUND 1, 380 + 40 * i, 16: SOUND 3, 401 + 43 * i, 16 ELSE SOUND 1, p, 14: SOUND 3, INT(p * 1.06), 11
    BORDER 2 * (i MOD 2)
    WAIT 2
  NEXT
  SOUND: BORDER 0
ENDPROC
'
' level settings: how fast the orbs fall, how many at once, how often new ones come
DEF PROC speed
  og = 11 - 2 * lv
  IF og < 3 THEN og = 3
  bd = 16 - 2 * lv
  IF bd < 8 THEN bd = 8
  mx = 1 + INT((lv + 1) / 2)
  IF mx > 3 THEN mx = 3
  pr = 0.08 + 0.02 * lv
  sn = 130 - 20 * lv
  IF sn < 30 THEN sn = 30
ENDPROC
'
' ---- score, level and lives in the top strip ----
DEF PROC hud
  LOCAL i
  BOX 0, 42, 64, 6, 0
  FOR i = 0 TO 7
    BOX i * 8, 40, 8, 2, hc(i MOD 4) + 8
  NEXT
  FOR i = 0 TO 3
    od(i) = -1
  NEXT
  digit 17, 0, 14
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
' SOUND, NOISE, ENVELOPE and SPRITE come from the say128-remodel 128K
' extension ROM.  On an older extension ROM (v1.1 release) SOUND is "No such
' PROC or FN", so test it once, caught by TRY, before anything else.
DEF PROC probe
  nok = 0
  TRY
    SOUND
  CATCH
    nok = 1
  ENDTRY
ENDPROC
'
DEF PROC norom
  SCREEN 1: BORDER 0: PAPER 0: CLS
  INK 6: BRIGHT 1: PRINT AT 4, 8; "P R I S M   R A I N";
  INK 7: PRINT AT 6, 4; "Optica Technology Design";
  INK 2: PRINT AT 9, 0; "This game needs the say128-";
  PRINT AT 10, 0; "remodel OpticOS 128 ROMs, which";
  PRINT AT 11, 0; "add the SOUND, NOISE, ENVELOPE";
  PRINT AT 12, 0; "and SPRITE commands.";
  INK 5: PRINT AT 15, 0; "This ROM does not have them.";
  PRINT AT 16, 0; "It is older, like the v1.1";
  PRINT AT 17, 0; "release ROMs.";
  INK 7: PRINT AT 20, 0; "Use the say128-remodel ROMs,";
  PRINT AT 21, 0; "then load this tape again.";
ENDPROC
'
DEF PROC start
  RUN
ENDPROC
'
' ---- sprites and tables ----
DEF PROC setup
  LOCAL h, i
  a0 = DPEEK 23730 + 1
  DIM ox(2), od(3)
  DIM hc(3), cl(9), sg(9), ol(2), oy(2), oh(2), oa(2), ok(2), lo(8), pl$(3), hp(3), bs(7), jm(6), tm1(15), tb(15), ov(17)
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
  RESTORE hpdata: FOR i = 0 TO 3: READ hp(i): NEXT
  RESTORE bsdata: FOR i = 0 TO 7: READ bs(i): NEXT
  RESTORE jmdata: FOR i = 0 TO 6: READ jm(i): NEXT
  RESTORE tunedata: FOR i = 0 TO 15: READ tm1(i): NEXT
  FOR i = 0 TO 15: READ tb(i): NEXT
  RESTORE overdata: FOR i = 0 TO 17: READ ov(i): NEXT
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
  INK 7: PRINT AT 22, 5; "Press SPACE to start";
  REPEAT
  UNTIL NOT KEY(" ")
  tune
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
' title tune: melody on channel 1, the same melody two steps later on
' channel 2 as an echo, and a bass line on channel 3.  It loops until SPACE.
DEF PROC tune
  LOCAL i, j, go
  go = 0
  REPEAT
    FOR i = 0 TO 15
      SOUND 1, tm1(i), 13
      j = (i + 14) MOD 16
      SOUND 2, tm1(j), 6
      SOUND 3, tb(i), 8
      INK 1 + (i MOD 6): PRINT AT 22, 5; "Press SPACE to start";
      WAIT 7
      IF KEY(" ") THEN go = 1: EXIT FOR
    NEXT
  UNTIL go
  SOUND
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
  fanfare
  INK 7: PRINT AT 22, 6; "SPACE to play again";
  REPEAT
  UNTIL NOT KEY(" ")
  REPEAT
  UNTIL KEY(" ")
ENDPROC
'
' game-over fanfare: six minor-ish chords stepping down, then a low chord that
' rings out on a long decay
DEF PROC fanfare
  LOCAL i
  FOR i = 0 TO 5
    SOUND 1, ov(3 * i), 13: SOUND 2, ov(3 * i + 1), 10: SOUND 3, ov(3 * i + 2), 8
    WAIT 9
  NEXT
  ENVELOPE 9000, 0
  SOUND 1, 504, 16: SOUND 2, 672, 16: SOUND 3, 1008, 16
  WAIT 70
  SOUND
ENDPROC
'
' ---- data ----
DEF PROC shipdata
DATA "...WW...", "...WW...", "..bBBb..", "..BCCB..", ".bBBBBb.", "bBBBBBBb", "B.YRRY.B", "...RR..."
ENDPROC
'
DEF PROC orbdata
DATA "..bbbb..", ".bBBBBb.", "bBWBBBBb", "bBWBBBBb", "bBBBBBBb", ".bBBBBb.", "..bbbb..", "........"
ENDPROC
'
DEF PROC shotdata
DATA "........", "........", "........", "........", "........", "...WW...", "...YY...", "...MM..."
ENDPROC
'
DEF PROC burstdata
DATA "W..Y...W", ".M..C.Y.", "..YWWM..", "Y.WWWW.C", "C.WWWW.Y", "..MWWY..", ".Y.C..M.", "W...Y..W"
ENDPROC
'
' seven-segment patterns for 0-9 (a=1 top, b=2, c=4, d=8 bottom, e=16, f=32, g=64)
DEF PROC segdata
DATA 63, 6, 91, 79, 102, 109, 125, 7, 127, 111
ENDPROC
'
' sky bands, top to bottom, one hex colour (0-F) per two rows, for levels 1-4 (then
' again); the lowest bands, behind the ship, avoid the four ship colours
DEF PROC paldata
DATA "0000011119933BB311", "000001111559955311", "1111003399BB22B333", "000004400550011999"
ENDPROC
'
DEF PROC stardata
DATA 5, 39, 15, 13, 36, 14, 22, 37, 13, 30, 35, 15, 41, 38, 14, 50, 36, 15
DATA 58, 34, 13, 9, 30, 15, 36, 28, 14, 46, 31, 13, 26, 24, 15, 55, 26, 14
ENDPROC
'
' sound data: a note for each colour (period), the bass line, the level-up
' arpeggio, the title tune (melody then bass; 0 = rest) and the game-over chords
DEF PROC hpdata
DATA 254, 190, 151, 127
ENDPROC
'
DEF PROC bsdata
DATA 1008, 1008, 846, 1008, 1008, 672, 846, 1131
ENDPROC
'
DEF PROC jmdata
DATA 424, 336, 283, 212, 168, 141, 106
ENDPROC
'
DEF PROC tunedata
DATA 252, 0, 212, 252, 189, 0, 168, 0, 141, 168, 189, 212, 168, 189, 252, 0
DATA 1008, 0, 1008, 1008, 754, 0, 754, 754, 846, 0, 846, 846, 672, 0, 672, 0
ENDPROC
'
DEF PROC overdata
DATA 168, 212, 252, 189, 252, 283, 212, 283, 336, 252, 336, 423, 283, 377, 566, 336, 423, 672
ENDPROC

