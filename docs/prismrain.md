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
| O / P | glide left / right: a new press moves one chunk; held, after 10 frames, 2 chunks every 6 frames (a lane is 8 chunks) |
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
- **Ship movement.** The ship is a SCREEN 2 sprite, and sprites move in whole chunks, so the ship glides one chunk at a time (`sx`, 0–56) instead of jumping a lane (8 chunks). A new press of O or P moves it one chunk, so a tap is precise; while the key is held, after 10 frames, it moves 2 chunks every 6 frames. The speed does not depend on how long a loop pass takes. The orbs still live in the eight lanes: the ship and the shot are tested against the lanes their sprite covers (`lo()` lane table, `touch`/`shothit`), so catching and shooting work between lanes. No machine code was needed.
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
- **Speed.** The loop is paced by `FRAMES`, not by passes. When a pass takes longer than a step interval, the steps that came due are run in that pass (catch-up), at most a few: 3 ship steps, 4 shot steps, 4 orb steps, 3 sound-timer steps. A step that is still overdue after that is dropped, so a stall (a lost life) does not make everything jump afterwards.

  | | before | now |
  |---|---|---|
  | ship | 1 chunk every 6 frames while held | a new press: 1 chunk; held, after 10 frames: 2 chunks every 6 frames (1 chunk per 3 frames) |
  | shot | 3 chunks every 7 frames | 3 chunks every 4 frames |
  | orbs, level 1 | 1 chunk every 15 frames (about 6.6 s to reach the ship) | 1 chunk every 9 frames (about 4 s) |
  | orbs, per level | `90 DIV (5 + level)`: 15, 12, 11, 10, 9 … | `11 - 2 * level`, at least 3: 9, 7, 5, 3, 3 … |
  | new orbs | wait of 1 to `18 / pr` frames (level 1: 1–180) | wait of 1 to `130 - 20 * level` frames, at least 30 (level 1: 1–110) |
  | sound timers | one step every 8 frames | unchanged, now caught up too |

  The shot's hit test covers the whole distance it rose in a step (`sy0` to `sy`), so an orb cannot be jumped over. The ship is 8 chunks wide, so a 2-chunk step cannot jump over an orb's lane.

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
