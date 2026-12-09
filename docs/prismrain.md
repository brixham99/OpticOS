# Prism Rain

An original arcade game for OpticBASIC on OpticOS 128, written to show off SCREEN 2 chunky sprites, the lessened colour clash and the SOUND, NOISE and ENVELOPE commands.

- Tape: `examples/prismrain.tap` (and `.tzx`). `LOAD ""` on a 128K machine with the OpticOS and extension ROMs; it starts by itself (`SAVE "prismrain" AUTO start`).
- **ROMs:** the 128K `say128-remodel` ROMs (`build/opticos.rom` and `build/opticos128ext.rom` of that branch). They add `SOUND`, `NOISE`, `ENVELOPE` and `SPRITE`. The v1.1 release ROMs do not have them: on those the game stops before the title tune with "No such PROC or FN". The game tests for `SOUND` at start-up (one `TRY`) and, if it is missing, shows a message saying which ROMs it needs instead of failing.
- Source: `examples/src/prismrain.bas` (no line numbers, about 12.5 KB). Rebuild the tape with `python3 examples/mktape_prismrain.py`.
- Brand: Optica Technology Design.

![Title](prismrain/title.png)

## How to play

Coloured paint orbs rain down eight lanes. Your ship can be red, green, cyan or yellow.

| Key | Action |
|---|---|
| O / P | glide left / right: one chunk every 6 frames (120 ms) while held (a lane is 8 chunks) |
| Q / A | next / previous ship colour |
| SPACE | fire |

- Move under an orb and be **the same colour**: you catch it, **50 × level** points and a rising arpeggio.
- **Shoot** any orb: **10 × level** points, a burst and an explosion.
- An orb of another colour that reaches you, or any orb that lands, costs a life. You have three.
- Every 8 orbs cleared is a new level: orbs fall faster, up to three are in the air at once, they come more often, the sky changes palette and a jingle plays. After game over, SPACE plays again; the best score is kept.

![Level 1](prismrain/gameplay_1.png) ![Level 2](prismrain/gameplay_2.png)

![Game over](prismrain/gameover.png)

![The ship between lanes](prismrain/glide.png)

![Gameplay](prismrain/prismrain_gameplay.gif)

## How it is built

- **SCREEN 2 sprites.** 18 sprites of 8 × 8 chunks, each chunk its own colour: 4 ships (one per colour; changing colour hides one and shows the next), 1 shot, 12 orbs (3 slots × 4 colours) and 1 burst. They are built at start-up from DATA picture rows (`mk`), using bright and dark shades of the hue plus white, yellow, red and magenta details; `.` is see-through. `CLEAR 63063` (65367 − 128 × 18) leaves room for them.
- **No attribute clash.** Sprites sit on bands of blue, cyan, magenta and green, with differently coloured lane markers on the ground and a rainbow rule under the score, and still show all their own colours. The sky palette changes each level.
- **Sprite rules.** Orbs live in fixed lanes, so sprites never overlap each other; collisions are decided before drawing. A sprite is hidden before it is changed, and every sprite is hidden (highest number first) before SCREEN 1 is used for the title and game-over screens or CLS is called.
- **HUD.** PRINT in SCREEN 2 would switch the display to text, so the score (seven-segment digits), level and lives are drawn with BOX and PLOT, redrawing only digits that changed.
- **Ship movement.** The ship is a SCREEN 2 sprite, and sprites move in whole chunks, so the ship glides one chunk at a time (`sx`, 0–56) instead of jumping a lane (8 chunks). While O or P is held it steps one chunk every 6 frames, so its speed does not depend on how long a loop pass takes. The orbs still live in the eight lanes: the ship and the shot are tested against the lanes their sprite covers (`lo()` lane table, `touch`/`shothit`), so catching and shooting work between lanes. No machine code was needed.
- **Sound.** All effects are AY: chords and harmonies on the three channels, detuned pairs, envelope decays and the loop-driven timers below. Nothing in the loop waits for a sound; the running effects are moved on one step every 8 frames (`timers`, bass inline in the loop).
  - *Shot*: two tones a few Hz apart on channels 1 and 2 (a chorus beat) start high and fall (period × 1.6) and fade step by step over about 5 passes: a laser "pew".
  - *Orb shot*: a crack of noise on channel 2 that darkens to a rumble, over a falling tone on channel 1 and a low thump on channel 3, all on one envelope decay (`ENVELOPE 2400,0`).
  - *Catch*: a major chord (root, third, fifth) on the three channels, a different note for each colour, with an octave sparkle on top.
  - *Colour change*: that colour's note with a fifth above it, then up a third.
  - *Death (landing)*: noise crash with two clashing tones sliding down. *Death (wrong colour)*: a growl made by running the envelope as a 77 Hz sawtooth in the volume of two clashing tones, sliding down.
  - *Level up*: a rising C major arpeggio on channel 1 with echoes one and two steps later on channels 2 and 3, then a ringing chord, played from the loop so play does not stop.
  - *Title*: a short tune with the melody on channel 1, the same melody two steps later on channel 2 as an echo, and a bass on channel 3; it loops until SPACE.
  - *Background*: a quiet bass line on channel 3 during play, one note every few frames, quicker at higher levels; it steps aside while an effect uses channel 3.
  - *Game over*: six chords stepping down, then a low chord that rings out on a long decay.
- **Speed.** The loop is paced by `FRAMES`, not by passes: the ship steps a chunk every 6 frames, the shot rises 3 chunks every 7, an orb falls a chunk every `90 DIV (5 + level)` frames, new orbs come after a random wait of up to about `18 / pr` frames, and the sound timers tick every 8 frames. A pass with nothing due only reads the keys and a few frame comparisons, so it is short (about 3.5 frames) and keys are read often. Other savings: `fall` has the three orbs unrolled and only calls `drop` for an orb near the ship or the ground; `touch` and `shothit` test the two lanes the sprite covers without a PROC call each; the score is worked out with `DIV`/`MOD` instead of `STR$`; losing a life clears one heart instead of redrawing the strip; `bass` and `stimers` are gone as separate PROCs; and the hot PROCs are placed first in the program, because PROC lookup is a linear search in program order.
  Frames per loop pass in Fuse 128K (test build, 500 passes, time lost in the death and level-up pauses taken out):

  | | before | after |
  |---|---:|---:|
  | no keys | 8.34 | 3.53 |
  | ship moving | 14.13 | 6.83 |
  | moving and firing | 22.91 | 18.77 |

## Notes on OpticOS

- Variables must be given a value before they are read ("No such variable"), so the game sets everything at the start of each round.
- PRINT in SCREEN 2 returns the display to text, so any text in the game screens uses SCREEN 1; this is why the title and game-over screens are in SCREEN 1.
- Block IF takes no THEN; REPEAT and UNTIL go on lines of their own.
