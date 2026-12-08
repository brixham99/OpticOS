# Prism Rain

An original arcade game for OpticBASIC on OpticOS 128, written to show off SCREEN 2 chunky sprites, the lessened colour clash and the SOUND, NOISE and ENVELOPE commands.

- Tape: `examples/prismrain.tap` (and `.tzx`). `LOAD ""` on a 128K machine with the OpticOS and extension ROMs; it starts by itself (`SAVE "prismrain" AUTO start`).
- Source: `examples/src/prismrain.bas` (no line numbers, about 12.5 KB). Rebuild the tape with `python3 examples/mktape_prismrain.py`.
- Brand: Optica Technology Design.

![Title](prismrain/title.png)

## How to play

Coloured paint orbs rain down eight lanes. Your ship can be red, green, cyan or yellow.

| Key | Action |
|---|---|
| O / P | move one lane left / right (hold to keep going) |
| Q / A | next / previous ship colour |
| SPACE | fire |

- Move under an orb and be **the same colour**: you catch it, **50 × level** points and a rising arpeggio.
- **Shoot** any orb: **10 × level** points, a burst and an explosion.
- An orb of another colour that reaches you, or any orb that lands, costs a life. You have three.
- Every 8 orbs cleared is a new level: orbs fall faster, up to three are in the air at once, they come more often, the sky changes palette and a jingle plays. After game over, SPACE plays again; the best score is kept.

![Level 1](prismrain/gameplay_1.png) ![Level 2](prismrain/gameplay_2.png)

![Game over](prismrain/gameover.png)

![Gameplay](prismrain/prismrain_gameplay.gif)

## How it is built

- **SCREEN 2 sprites.** 18 sprites of 8 × 8 chunks, each chunk its own colour: 4 ships (one per colour; changing colour hides one and shows the next), 1 shot, 12 orbs (3 slots × 4 colours) and 1 burst. They are built at start-up from DATA picture rows (`mk`), using bright and dark shades of the hue plus white, yellow, red and magenta details; `.` is see-through. `CLEAR 63063` (65367 − 128 × 18) leaves room for them.
- **No attribute clash.** Sprites sit on bands of blue, cyan, magenta and green, with differently coloured lane markers on the ground and a rainbow rule under the score, and still show all their own colours. The sky palette changes each level.
- **Sprite rules.** Orbs live in fixed lanes, so sprites never overlap each other; collisions are decided before drawing. A sprite is hidden before it is changed, and every sprite is hidden (highest number first) before SCREEN 1 is used for the title and game-over screens or CLS is called.
- **HUD.** PRINT in SCREEN 2 would switch the display to text, so the score (seven-segment digits), level and lives are drawn with BOX and PLOT, redrawing only digits that changed.
- **Sound.** The loop never waits for sound. The shot is a falling tone on channel 1 and the colour-change blip a tone on channel 3, each switched off by a small frame timer in the loop; the catch arpeggio, explosion (`NOISE 2,12,16` with `ENVELOPE 1500,0`), death sweep and level-up jingle run only at moments where a short pause is fine. The title jingle and game-over fanfare use SOUND on channels 1 and 2.
- **Speed.** Orbs fall by adding a per-level rate to a budget; each whole unit moves every orb one chunk. Measured in Fuse 128K over a whole game (death and level-up pauses included), a pass of the main loop averages 8–9 frames, so about 6 passes a second. Orbs cross the screen in about 6–7 seconds on level 1.

## Notes on OpticOS

- Variables must be given a value before they are read ("No such variable"), so the game sets everything at the start of each round.
- PRINT in SCREEN 2 returns the display to text, so any text in the game screens uses SCREEN 1; this is why the title and game-over screens are in SCREEN 1.
- Block IF takes no THEN; REPEAT and UNTIL go on lines of their own.
