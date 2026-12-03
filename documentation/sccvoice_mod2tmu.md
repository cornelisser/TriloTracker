<a href="sccvoice.md">< back</a>

# SCCVoice: converting songs (mod2tmu)
`mod2tmu.py` (folder `mod2tmu/` of the SCCVoice package) converts a tracker module into a TriloTracker song for TTVoice, with its samples. It reads:

* **ScreamTracker 3** `.S3M` (as OpenMPT saves it; convert other formats to S3M in OpenMPT first);
* **FAC Soundtracker 2** `.MUS` (MSX-AUDIO / MSX-MUSIC), with its ADPCM drumkit (`.SM1` + `.SM2`).

The result is a start, not a finished song: it gets the notes, instruments and samples into TT, and you take it from there.

## Running it
It needs the same Python as the PAK tool (Python 3.10+, `numpy`), and the `tools/` folder of the SCCVoice package next to `mod2tmu/`.

* **Windows:** drop the song on `mod2tmu.bat`, or in a console: `mod2tmu.bat SONG.S3M`.
* **macOS / Linux:** `python3 mod2tmu.py SONG.S3M`.

It writes next to the song, under an MSX-DOS name (8 characters, from the song's file name):

| File | Contents |
|---|---|
| `SONG.TMU` | The TriloTracker song: 3 PSG + 5 SCC tracks. |
| `SONG.PAK` | The samples, for **Load PAK** in TTVoice and for the PAK tool. |
| `SONG.ROM` | The same samples as a cartridge ROM (`-romtype SCCPlusVoice`). |
| `SONG.txt` | The report: what went where, and what could not be converted. |
| `SONG.plan.json` | The choices it made, to change and convert again (below). |

Put the `.TMU` and the `.PAK` on your TTVoice disk, load the song, then **Load PAK** the `.PAK`.

## What it does
* **Tracks:** the source channels are put on the 8 TT tracks. Channels that never sound at the same time share a track; channels that play chords together become one track with an arpeggio; the squarest sounds go to the PSG. What does not fit is in the report.
* **Instruments:** every melodic instrument becomes an SCC waveform (one cycle of the sample, or of the FM sound) with a volume macro from its envelope.
* **Sample instruments:** the instruments a waveform holds worst (noisy pads, voices, chord samples) become sample instruments on voice A (`A00`...) or voice B (`B00`...), as long as the tracks on that voice hardly ever sound together and the notes stay below the high-note limit.
* **Drums:** samples played once with `CAy`/`CBy` on voice B, or with `C6y`/`C7y` on voice A when voice A is free, and/or PSG noise instruments.
* **Effects:** volume slides, portamento, tone portamento, vibrato, tremolo, arpeggio, fine slides, note cut and delay, speed, tempo and pattern delay. The rest is counted in the report.

### FAC Soundtracker songs
* The 9 FM channels become instruments with an SCC waveform and a volume macro.
* The ADPCM channel becomes **one-shots on voice B** (`CAy`/`CBy`): every sample the song plays becomes one sample in the set, and its notes are played at the nearest one-shot rate (`C8y`).
* The drumkit is found next to the song (by the song name or its header text); name it with `--drumkit NAME` when it is not found. Without a drumkit the MSX-MUSIC rhythm part is used, with synthesised drums.
* Old disks often have songs packed in LHarc archives (`.LZH`): `unlzh.bat ARCHIVE.LZH FOLDER` (or `python3 unlzh.py ...`) unpacks them.

## Options
| Option | Meaning |
|---|---|
| `--drums voice_b` | Drums on the SCCVoice voices, voice B first (default). |
| `--drums psg` | Drums on PSG noise only: a song for TTSCC, no SCCVoice needed. |
| `--drums both` | SCCVoice, plus PSG noise for a hit no voice is free for. |
| `--voices auto\|a\|off` | Sample instruments on voices A and B, on voice A only, or none (default auto). |
| `--hz 50\|60` | The interrupt rate the speed is calculated for (default 50). |
| `--transpose N` | Semitones added to every note. |
| `--level peak\|loud` | Loudness of the samples, as **Level** in the PAK tool. |
| `--replayer` | Keep vibrato depths at 1-8, for the packed re-player. |
| `--dump` | Add the converted patterns as text to the report. |
| `--drumkit NAME` | FAC: use `NAME.SM1` + `NAME.SM2`. |
| `--fac-drums auto\|adpcm\|rhythm\|both` | FAC: drums from the ADPCM drumkit, the MSX-MUSIC rhythm part, or both. |
| `-o OUT.TMU` | Another name for the output. |

Without arguments `mod2tmu.bat` (or `python3 mod2tmu.py --help`) shows the options.

## Changing the result: the plan
The choices are in `SONG.plan.json`, a text file you can edit: which source channels go to which track, how a track combines its channels (last note, arpeggio, top or root note), the role of every instrument (melodic, sample instrument on voice A or B, drum, one-shot or skipped), transposes and the drum mode. Change it and convert again with the plan:

```
mod2tmu.bat SONG.S3M --plan SONG.plan.json
```

Converting again overwrites the `.TMU`, so do this before you start editing the song in TT.
