# Remodel SAY128 — tape-only engine, higher-quality AY, freed ROM (RC-3)

Design only. No ROM code in this phase. British English.

Nathan, 2 December 2026: remove SAY from the extension ROM and make it tape-only; recreate the sounds at higher quality to make full use of the AY; spend the freed ROM on new sound commands and on `OPEN` file channels, so the later ZX LLM link has somewhere to land. A further note the same day: all SAY material moves to the OpticVoice repository, which will maintain 48K and 128K engines; OpticVoice is to be productised (manual, graphics, utilities), starting with a UK-spelling program for children.

This is the **OpticOS-side** plan (stub, freed ROM, sound and stream commands, the interface the engine must honour, and how releases link). The matching OpticVoice plan — engines, tapes, productisation and the spelling program — lives in that repo on the same branch name, `say128-remodel` (`docs/say128/plan.md` in [brixham99/OpticVoice](https://github.com/brixham99/OpticVoice)). Ask before opening any new repository or publishing a release.

This document is based on the current main build map (`build/opticos128ext.sym` and `build/opticos128ext.rom`, v1.1), the OpticVoice work in `/workspace/opticos-speech`, and the LLM-link design in `docs/llm-link/plan.md` on branch `llm-link-design`. OpticBASIC programs have no line numbers; examples here are unnumbered.

## 1. Tape-only SAY

Today the extension ROM in slot 1 holds the SAY parser, the text-to-speech engine (NRL rules, converter, beeper and AY players, directories) and a 768-byte AY volume table at `$3D00`. The speech *data* already lives on `say128.tzx` and is loaded once per session by `SAY LOAD` (or `LOAD ""`, which runs it) into RAM banks 4, 6, 1 and 3. Until that load, SAY reports `No speech data in bank 4`.

After the remodel, **all of the engine and its tables leave the ROM**. What stays is a **minimal stub** in the extension, on the existing 14-byte main-ROM hook:

- `SAY`, `SAY PITCH`, `SAY VOICE`, `SAY TUNE` still parse.
- If the engine is not in RAM, SAY reports **`Speech not loaded`** (a clearer message than the current bank-4 text).
- `SAY LOAD` loads the **engine plus** the sound data, then later SAY forms jump into the engine.
- A 128K with OpticOS in both slots (no extension) is unchanged: `SAY` is still `No such PROC or FN`.
- 48K has no slot-1 ROM, so the extension stub never runs there. **48K SAY is called with `USR`.**

### Where the engine lives

The engine is about 7K (see the map below) and will not fit in the leftover gaps of the current data banks, or in the `$BA00–$BFFF` workspace (only 1.5K). Putting it below `$C000` would mean a `CLEAR` and a resident block in BASIC's memory, which the 128K design was written to avoid. Bank 7 is wanted for `SCREEN FLIP`. Bank 0 holds OpticOS's stacks.

**Bank 4 at `$C000` becomes the engine bank.** `SAY LOAD` pages bank 4 and loads a CODE block (working name `engine`, or `bank4`) containing the converter, players, directories, the AY volume table (on a 256-byte boundary) and the settings currently kept at bank 4 `$FFF0`. AY allophones stay in banks **6, 1 and 3**. The short `$BA00–$BFFF` workspace in bank 2 is still borrowed for the duration of a SAY, with the same "No room" check. Nothing is left resident in BASIC's memory between calls, and no `CLEAR` is required.

The beeper allophones that now occupy bank 4 (12,943 bytes) have to move or go. The recommendation in §2 is to drop a full beeper set from the default tape and, if a fallback is still wanted, keep a reduced beeper in whatever is left of bank 4 after the engine (~9K). The default voice is the AY.

`SAY LOAD` therefore reads, in order, four CODE blocks at 49152: `engine` (bank 4), `bank6`, `bank1`, `bank3`. Each image still starts with an `SPKD` header (or a small engine signature derived from it) so a missing or mismatched tape is a clean error, not a crash.

### Exact bytes in the current map

Measured from the v1.1 extension image and symbols, not guessed:

| Region | Addresses | Bytes |
|---|---|---:|
| Parser, `SAY LOAD`, messages (`em_say`…`speak`) | `$0DDE–$111E` | **832** |
| Engine: converter, rules, players, directories (`speak`…`codeend`) | `$111E–$28A6` | **6,024** |
| AY volume table `aytab` (3 × 256) | `$3D00–$3FFF` | **768** |
| **SAY total in the ROM today** |  | **7,624** |
| Already-free gaps (964 before TA2 at `$3B00`, plus 240 after the 16-byte TA2) | `$373C–$3AFF`, `$3B10–$3BFF` | **1,204** |

The 832-byte parser is replaced by the stub, estimated at **about 400 bytes** (parse, load, signature check, the new message, a jump into the engine). The implemented size will be measured again when it is built.

After the screen, graphics, UDG and 8×8 font (`codeend`…last used byte `$373B`, 3,734 bytes) are slid down next to the stub, the vacated space is usable as one region (plus `$3D00–$3FFF` once `aytab` has moved to tape):

| | Bytes |
|---|---:|
| Engine moved to tape | 6,024 |
| AY table moved to tape | 768 |
| Parser shrink (832 − 400) | 432 |
| **Newly freed** | **7,224** |
| Already free | 1,204 |
| **New total free (after compacting)** | **about 8,428** |

Those figures assume a 400-byte stub. Every extra 50 bytes of stub reduces the new total by 50.

### Current tape, and the new tape

Current `say128.tap` is **57,822** bytes (`say128.tzx` 57,862): a 1,054-byte auto-running program, then `bank4` 12,943 (beeper), `bank6` 16,171, `bank1` 16,287, `bank3` 11,242. In Fuse 128 with the v1.1 ROMs and `--no-traps`, that tape loaded in **about 267 seconds** (4 minutes 27 seconds) — Fuse's 128K tape traps act on slot 1, not on OpticOS in slot 0, so this is essentially real tape speed (~217 bytes/s of the `.tap`).

Under the §2 recommendation (engine in bank 4, no full beeper bank, AY data re-encoded and slightly larger, any leftover of bank 4 used for extra quality):

- New `.tap` about **62–70K** (engine ~6,800–8,000 including the volume table and directories, plus the three AY banks, plus a short BASIC loader).
- Load time in the same Fuse setup about **4 minutes 45 seconds to 5 minutes 30 seconds**.

If the AY data stayed the same size and the beeper bank were simply swapped for the engine, the tape would shrink by about 6K and load a little *faster*. The recommendation spends that slack on quality instead.

## 2. Higher-quality AY speech

The present 128K voice already uses the AY more seriously than a single square-wave channel. Mixer register 7 is `$3F` (tone and noise off). Each sample is a 4-bit volume on all three channels (registers 8, 9, 10), looked up in the 256-entry `aytab` of (A, B, C) triples ordered by the chip's logarithmic DAC, giving about eight bits of level. The player writes three volumes every **259 T-states**, **13.5 kHz** at 3.5 MHz, 128 samples per pitch period — the same period structure as the beeper voice. The sounds themselves are **formant-synthesised** (five-formant cascade, glottal pulses locked to period starts, pre-emphasis 0.7, error-feedback quantisation), not recorded samples and not a copy of a General Instrument SP0256 ROM. Allophone *numbering* follows the SP0256-AL2 only for familiarity.

That is already "three channels as a DAC". It does **not** yet use the AY's **noise generator**, its **tone generators**, or its hardware **envelope**, and the allophones were built to a size that would fit the three data banks.

### What "fully use the AY" should mean here

| Idea | Benefit | Cost |
|---|---|---|
| Keep the 3-channel volume DAC at 13.5 kHz | Already clear; above telephone bandwidth | — |
| A rebuilt volume table (better use of the log DAC, perhaps slightly stronger dither / error feedback) | Less grain, cleaner vowels | A few hundred bytes in the engine bank |
| Recreate the allophones from the same formant synthesiser at higher internal quality (smoother transitions, retuned pre-emphasis, more care on stops and liquids) | The main intelligibility gain | Some growth in banks 6, 1, 3; bank 3 has **5,142 bytes** spare today |
| Turn **noise** on for fricatives (`s`, `f`, `sh`, `th`, …) | Uses the rest of the chip; should help the consonants that the beeper lost and that the AY already improved a little | A more complex player; a little data for noise periods |
| More samples per period (192 or 256) or a much higher playback rate | Finer waveform | Data grows by 1.5–2× and will not fit in three banks; 13.5 kHz is already high for this CPU budget |
| Tone generators as "formants" | Cheap | Already tried; three coarse tones do not make a formant shape. Not recommended as the main voice |
| Raw PCM instead of period-framed allophones | Simpler player | Poor pitch control, much larger tape |
| Diphones / extra transitions in the ~9K left in bank 4 after the engine | Better joins between sounds | Fills the engine bank; no room for a full beeper set |

Pushing the sample rate well above 13.5 kHz, or doubling samples per period, is a poor trade: the tape and the banks run out before the ear gains much. Using the **noise** generator, rebuilding the **table**, and **re-synthesising** the allophones is the way to "fully use the AY" without a new hardware model.

### Recommendation (Q1)

1. Keep 13.5 kHz, 128 samples per period, three volume channels.
2. Rebuild `aytab` and re-render every allophone from the existing clean-room formant synthesiser at higher quality.
3. Mix in the AY noise generator for fricatives.
4. Spend the spare 5,142 bytes in bank 3, and the ~9K left in bank 4 after the engine, on better transitions and a small diphone or extra-fricative set if they earn their keep.
5. Do not ship a beeper bank on the 128K tape. `SAY VOICE BUZZER` is not offered.

### Source material and licence

Stay with the OpticVoice rules already documented:

- Letter-to-sound rules from Elovitz et al., NRL, 1976 — public domain.
- Allophone names and numbers after the GI SP0256-AL2 **for familiarity only**. All waveforms are newly synthesised. Do not use, dump or copy a SP0256 ROM, a Sinclair or Amstrad ROM, or anyone else's recorded allophones.
- OpticVoice code is MIT; its documents and demo audio are CC BY 4.0. The remodel stays original, clean-room work under the same terms.

## 3. Freed-ROM budget

About **8,428 bytes** will be free in the extension after compacting (7,224 newly freed plus the 1,204 already free). The main ROM still has only 102 bytes free, and `CHAN-OPEN` (`$1601`) is a stub, so new keywords live in the extension behind the existing hook. Estimates are deliberately a little wide.

### New sound commands

Lean register-level control of the AY, in OpticBASIC, with no line numbers. A string `PLAY` language can wait; it is the expensive part. As built (step 3):

```
SOUND 1,254,15        tone on channel A, about 436 Hz, full volume
NOISE 2,8,12          noise on channel B
ENVELOPE 600,14       envelope period and shape; volume 16 follows it
SOUND 3,200,16
WAIT 100: SOUND       SOUND or NOISE alone silences all three channels
```

`SOUND c,p,v`: channel 1–3, AY tone period 1–4095 (0 = off; frequency 1773400 / (16 × p) Hz), volume 0–15 or 16 for the envelope. `NOISE c,n,v`: the same channel plays the one noise generator, period 1–31 (0 = off), instead of a tone. `ENVELOPE p,s`: period 0–65535, shape 0–15; writing it restarts the envelope. A channel is tone or noise, not both (mix them on two channels). There is no duration argument; use `WAIT`. Bad values give `Value outside range`. Clean-room and smaller than the Sinclair 128 `PLAY`.

### Streams and the AI hook

Groundwork for the ZX LLM link (`docs/llm-link/plan.md` on `llm-link-design`), and generally useful on its own:

```
OPEN #4,"AI"
PRINT #4;"What is a Spectrum?"
INPUT #4;a$
CLOSE #4
```

As built (step 3): `OPEN #n,"AI"` for n 4–15 marks the stream open in `STRMS` (the value is channel S's offset, so old code that opens the stream reaches the screen). `"AI"` is the only device (any case); others give `Bad argument`, and n 0–3 give `Value outside range`. `CLOSE #n` clears it. `PRINT #n` and `INPUT #n` for n 0–3 are the screen and keyboard as plain `PRINT` / `INPUT` (one `;` or `,` after the number is skipped). On an open `"AI"` stream they call `ai_io`, the hook for the LLM-link body, which reports `Not connected` (error 24, own message) for now. A stream that is not open gives `No such stream`. `READ #` is a syntax error. On a 48K, or with no extension ROM, `PRINT #` / `INPUT #` give `No such PROC or FN`.

`ASK "…";a$` stays in the LLM-link plan. It can be added here as a thin wrapper once the `"AI"` channel exists, or with the serial code in that later phase.

### Budget (measured 2 December 2026, after step 3)

Extension ROM (`ext128/build.py`): 8,054 bytes free before step 3 (code to `$1F7A`, plus `$3B10–$3BFF` and `$3D00–$3FFF`); **7,431 free** after. The holes below `$0DAC` between the fixed hook addresses (about 3.3K) are not counted; they are fine for tables, but code there must avoid Fuse's tape-trap addresses in ROM 1.

Main ROM: section-end slack was 14 bytes (J1 6, K 3, H 3, I 2). The stream hooks cost 11 (`st_print` 6, `in_hash` 5); two `jp`→`jr` in section K paid 2 back. J1 and K are now full; 5 bytes of slack are left (H 3, I 2). Fixed addresses are unchanged.

| Item | Bytes | Notes |
|---|---:|---|
| `SOUND` / `NOISE` / `ENVELOPE` | 315 + 27 dispatch | built; includes the shared AY and argument helpers |
| `OPEN` / `CLOSE` / `PRINT #` / `INPUT #`, `"AI"` hook, message | 257 + 24 dispatch | built; hook body 21 bytes |
| **Step 3 total** | **623** | 7,431 left |
| Masked sprite (estimate, design with Nathan) | 450–750 hi-res only; 650–1,000 with SCREEN 2/3 | parse ~60, masked blit with shift ~150–200, clipping ~80–150, save-under ~80–120, definitions ~60–100; no main-ROM bytes (statement via `ext_hook`, a function via the existing `xfn` hook) |
| `PLAY` string parser (optional, later) | 400–800 | |
| `ASK` + IF1 serial I/O (LLM-link, fills `ai_io`) | 600–1,200 | streams already done |

Everything fits, with at least about 4.5K to spare even at the top of every range. Nothing has to give. Sprite data and save-under buffers need RAM outside bank 7 (SCREEN FLIP) and banks 4, 6, 1, 3 (speech), for example above RAMTOP as the UDGs are.

## 4. Repo split

All SAY *material* moves out of OpticOS into **OpticVoice** ([brixham99/OpticVoice](https://github.com/brixham99/OpticVoice), local `/workspace/opticos-speech`). That repo already holds the engine source, allophones, build tools and the `say128` / `opticvoice` tapes. After the split it is the home of both maintained engines:

| | 48K OpticVoice | 128K OpticVoice |
|---|---|---|
| Machine | Plain 48K (OpticOS, and the existing standard-ROM build) | 128K with OpticOS in slot 0 and the extension in slot 1 |
| Output | Beeper only | AY (Q1, §2); optional reduced beeper |
| Memory | One `CLEAR` block, no paged banks | Engine in bank 4; data in 6, 1, 3; no `CLEAR` |
| Keyword | `USR` / PROC today; `SAY` only if the hook question in §5 is agreed | `SAY` / `SAY LOAD` via the ROM stub |

**OpticOS keeps only** the 14-byte main-ROM hook, the extension stub (parse, `Speech not loaded`, `SAY LOAD`), this interface note, and a short mention in the README and release notes. It does not keep engine source, sound data, `say128` tapes, or speech docs.

The OpticOS `ext128` build must stop pulling `/workspace/opticos-speech/src/ext128.asm` into the extension image. Screen, graphics, UDGs and the stub stay in OpticOS.

No third repository. Ask before creating one, and before publishing a release of either project.

## 5. Stub-to-engine interface

A short contract, so the two repos can move independently. Version the header; a mismatch is `Speech not loaded` (or a more specific `Wrong speech engine`), not a crash.

**128K engine** (loaded by `SAY LOAD` into bank 4 at `$C000`):

- Header at `$C000`: `SPKD` (or a tight engine signature derived from it), format version, device (AY = 1), bank id, jump table. Settings stay at bank 4 `$FFF0` (signature `"SK"`, pitch, intonation, variants, voice), as now.
- Published jumps: speak a text buffer, speak an allophone list, convert only. The stub points `CH_ADD` / a copied string at the engine and calls the first of these.
- The stub, not the engine, pages banks and calls OpticOS `LD_BYTES`. After a successful load it checks the header before any jump.
- `BANKM` (the last value written to `$7FFD`) stays in the engine's header and must be kept in sync, as in the current 128K player.
- Workspace remains `$BA00–$BFFF` for the duration of a call, with the same "No room" test.

**48K engine** (resident above RAMTOP after `CLEAR 45055` on OpticOS; the standard-ROM build stays at 46080):

- No banks and no AY on a plain 48K, so the engine is one CODE block: converter, 1-bit allophones and the beeper player, about 18K today (18,231 bytes from 45056, plus 1,032 of buffers; `FREE` was 13,541 at `Say?` on OpticOS v1.0.4).
- Signature `"SP"` and a version byte at the documented base (today 45073 / 45079 on OpticOS). Same three entry points at base+0 / +3 / +6 as the current API.
- Detection: if bank 4 does not present a 128K header, the extension stub must not jump into it. On 48K the extension stub never runs. A 128K tape must be rejected on 48K, and a 48K image rejected by `SAY LOAD` on 128K.
- **Quality limits.** The 48K voice cannot use the three-channel DAC, the noise generator, or `aytab`. It remains 1-bit beeper at the shared period structure (37 bytes / 296 bits per period). Fricatives and quiet consonants stay weaker; the earlier listening tests already showed the beeper behind the AY. A modest re-synthesis of the beeper allophones is possible, but it comes out of the 13.5K of `FREE` and must not force a lower RAMTOP that games and the spelling program will miss. Q1 in §2 is a 128K-only aim.
- **Hook (optional).** To make `SAY` a keyword on 48K OpticOS, the main-ROM hook would first test a documented RAM vector / `"SP"` signature and jump to the 48K engine if present, else page slot 1 as now. That costs extra bytes in a ROM with a 102-byte margin. Default assumption: do **not** do this in the first cut; 48K stays `USR` / PROC. Confirm with Nathan.

## 6. Release packaging

OpticVoice **releases the tapes** (48K `opticvoice`, 128K `say128`, later the spelling program and the manual PDF) from its own GitHub releases. OpticOS **does not** attach those tapes to later OpticOS releases. The OpticOS README, the 128K section, and `docs/release-notes-v*.md` **link** to the matching OpticVoice release instead.

The `say128` files already on the OpticOS v1.1 release can stay there as a historical snapshot; new quality and engine-on-tape builds are OpticVoice's to publish. No Sinclair or OpticOS ROM is ever an OpticVoice asset.

Productisation of OpticVoice (manual, branding, README grabs, the spelling program) is described in the OpticVoice plan, not here.

## 7. Phases and a Fuse test plan

1. **Tape-only, same sounds.** Stub in the ROM; current engine and volume table moved to bank 4; current AY banks unchanged; no full beeper bank (or keep one only as a temporary compatibility tape). Prove `Speech not loaded`, `SAY LOAD`, and `SAY "HELLO NATHAN"`. Measure the stub and the new tape size.
2. **Higher-quality AY.** Rebuild the table and allophones; add noise for fricatives; listen in Fuse and, if useful, rerun the OpticVoice Whisper/vosk comparisons. Freeze the tape format.
3. **Sound commands.** `SOUND`, `NOISE`, `ENVELOPE` in the freed ROM. Check they do not clash with SAY's own mixer use (SAY should save and restore AY registers it needs).
4. **Streams.** Channel table and `OPEN` / `CLOSE` / `PRINT #` / `INPUT #`, with an `"AI"` hook that fails cleanly. Align names and errors with the LLM-link plan.
5. **Repo split.** OpticVoice becomes the only tree that builds engines and tapes; OpticOS builds the stubbed extension only. Release notes on a future OpticOS version link to the OpticVoice tapes; they are not attached here. No new repository, and no release, until Nathan asks.
6. Later, on the LLM-link branch: fill in the `"AI"` body and `ASK`. Optional `PLAY`.

Fuse (128K, v1.1 `opticos.rom` + the rebuilt extension, then the new `say128.tzx`):

- Cold start: `SAY "HELLO"` → `Speech not loaded`. Screen, UDGs, G-mode and graphics still work.
- `LOAD ""` / `SAY LOAD` fills banks 4, 6, 1, 3; `SAY "HELLO NATHAN"` and `SAY "Speech is ready."` speak; `SAY PITCH` / `VOICE AY` / `TUNE` still take effect.
- 48K, same main ROM, no speech tape: `SAY` → `No such PROC or FN`. The 48K OpticVoice tape still `LOAD`s and speaks through the beeper (`USR` / PROC). A 48K tape must not be accepted by 128K `SAY LOAD`, and vice versa.
- After phase 3: a short unnumbered snippet that uses `SOUND` and `ENVELOPE` is audible; after a SAY the AY is left in a known state.
- After phase 4: `OPEN #4,"AI"` then `PRINT #4;"hi"` reports the defined not-connected error; `CLOSE #4` is clean.
- `tools/similarity_check.py` against `/workspace/ultimate/roms/48.rom` on both the main ROM (if touched at all) and the extension (with `skip=` for the extension's 8×8 font, which `ext128/build.py` prints). No Sinclair ROM, no IF1 ROM, no dumps committed.

## 8. Agreed (2 December 2026)

Nathan confirmed:

- Branding is **Optica Technology Design** throughout, in the form `Optica Technology Design · © 2026 - Made in England`. Not Anderson Family - Gaming Creations.
- No cassette inlay, and no box sleeve unless a later plan really needs one (skip both).
- Drop 128K beeper speech. Default voice is the AY. `SAY VOICE BUZZER` is not offered on 128K.
- **Q1** sound quality as planned (done on the matching OpticVoice `say128-remodel` branch; rate and period kept, tape 65,436 bytes).
- 48K SAY is called with **`USR`**, not a keyword hook.
- The UK spelling program goes on the **same tape** as the speech data.
- No new repositories; use the existing OpticOS and OpticVoice repos.
- `SOUND` / `NOISE` / `ENVELOPE` and the stream/`"AI"` hook land in the **same release** as tape-only SAY. A string `PLAY` stays later.
- Keep the wording **`Speech not loaded`**.

Build step 1 moved the then-current engine onto tape and put the stub in the extension ROM. A Q1 rebuild was tried on the matching OpticVoice branch; live Fuse showed it harsher than released v1.1, so the tape-only build keeps the v1.1 sound data and player (`say128.tap` 61,300 bytes). Step 3 added `SOUND` / `NOISE` / `ENVELOPE` and the streams with the `"AI"` hook (§3); the main ROM gained only the two `#` hooks. `PLAY` and the masked sprite later.

## 9. Remaining questions

None that block. The masked sprite's design is Nathan's (budget in §3). Optional later: a reduced 48K beeper refresh, and whether a numbered Sinclair-BASIC spelling program is wanted in a following cut.

