# OpticOS v1.2

OpticOS v1.2 adds AY sound, masked sprites and I/O streams to the 128K extension ROM, and makes SAY tape-only. The 48K edition is unchanged apart from the boot banner and two small hooks.

## What is new

- The boot banner now reads `OpticBASIC v1.2`.
- **`SOUND c,p,v`, `NOISE c,n,v` and `ENVELOPE p,s`** (128K extension ROM): three-channel AY sound. Tone period 1–4095, noise period 1–31, volume 0–15 (or 16 to follow the envelope), envelope period 0–65535 and shape 0–15. `SOUND` or `NOISE` on their own silence all channels.
- **`SPRITE k,x,y` and `SPRITE k`**: 64 masked sprites. In `SCREEN 0` and `SCREEN 1` they are 16×16 pixels at any pixel position and clip at every edge; in `SCREEN 2` they are 8×8 chunks with a colour each. The saved background is put back when a sprite moves or is hidden. The new `sprite128` demo tape shows both.
- **Streams:** `OPEN #n,"AI"`, `CLOSE #n`, `PRINT #n` and `INPUT #n`. Streams 0–3 are the screen and keyboard. The `"AI"` device reports `Not connected`; it is groundwork for the LLM link.
- **SAY is tape-only.** The speech engine has left the extension ROM, which keeps a small `SAY` stub that reports `Speech not loaded` until the OpticVoice tape has loaded the engine into bank 4. The tapes are built and released by [OpticVoice](https://github.com/brixham99/OpticVoice), so no `say128` tape is attached to this release. The `say128` tape on the v1.1 release belongs to the v1.1 extension ROM.
- Prism Rain, which was developed on this branch, now has its own repository: <https://github.com/brixham99/Prism-Rain>. It needs these ROMs.

## ROM space

Main ROM: **16,291** of 16,384 bytes placed, **93 free** (102 in v1.1). The nine bytes pay for the `PRINT #` and `INPUT #` hooks. All locked hook addresses are unchanged. The 128K extension ROM has **6,840** bytes free (1,204 in v1.1), because the speech engine has moved to tape.

## Files for the release

The Sinclair `48.rom`, the Sinclair 128K ROMs, snapshots and memory dumps are **not** included.

| File | Edition | Notes |
|---|---|---|
| `opticos.rom` | 48K, and slot 0 of 128K | 16,384 bytes |
| `opticos128ext.rom` | 128K, slot 1 | 16,384 bytes |
| `opticos_examples.tap` / `.tzx` | 48K | The manual's example tape |
| `flags128.tap` / `.tzx` | 128K | Flag demo, modes 0, 2 and 3 |
| `circles128.tap` / `.tzx` | 128K | Circles in modes 0–3 |
| `udg128.tap` / `.tzx` | 128K | UDG demo in mode 1 |
| `sprite128.tap` / `.tzx` | 128K | Masked sprites in `SCREEN 1` and `SCREEN 2` (load it, then `RUN`) |

The user manual (`OpticOS_User_Manual.pdf`) and the specification (`spec.pdf`) show v1.2 in their title lines.

## Tests run on this branch

- Clean-room similarity check (`tools/similarity_check.py`) against the Sinclair 48K ROM, supplied outside the tree: pass for `opticos.rom`, and for `opticos128ext.rom` with `skip=1CB6-1FB6` for its 8×8 font.
- Headless rigs: `test_autoload` (boot text is `OpticBASIC v1.2`), `test_new`, `test_listpage`, `test_phase3`, `test_phase4`, `test_phase5`, `test_screen_gfx` (92 tests), `test_udg` (22/22) and `test_maths`. All passed.
- `test_phase1` still needs the pre-existing missing file `/workspace/mire-mare-repo/build/miremare.tap`; its other checks pass, and the boot-text check expects `OpticBASIC v1.2`.
- Fuse checks on the built ROMs: the 48K boot screen shows `OpticBASIC v1.2`; the 128K boot shows the same banner; `SOUND`, `NOISE` and `ENVELOPE` run and play sound; the `sprite128` demo draws and clips sprites; and Prism Rain loads, shows its title and plays with sound, with no "older extension ROM" message.

## Documentation

The README describes the new statements and links to Prism Rain. The 128K screen note, `docs/opticbasic128-screen.md`, has the sound, stream and sprite reference, and `docs/say128/plan.md` records the tape-only SAY plan.
