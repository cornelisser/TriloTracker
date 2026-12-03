<a href="sccvoice.md">< back</a>

# SCCVoice: making samples (PAK tool)
The samples are made outside TTVoice, in the PAK tool `tracker_pak_gui.py` (folder `tools/` of the SCCVoice package). It turns WAV files into a **sample set**, a `.pak` file: up to 32 samples, up to 64KB together. TTVoice loads the `.pak` into the cartridge RAM (**Load PAK**), and the tool also makes the cartridge ROM from it.

## Starting the tool
The tool needs Python 3.10 or newer and two packages:

```
pip install numpy tkinterdnd2
```

* **Windows:** double-click `tracker_pak_gui.bat`.
* **macOS / Linux:** `python3 tracker_pak_gui.py` in the `tools` folder.

Without `tkinterdnd2` the tool works too, only without drag & drop: use **Add WAV files...**.

## A sample set
* **Add WAV files...** or drag WAV files onto the window. Every WAV becomes one sample. Any sample rate, mono or stereo, 8, 16, 24 or 32 bit PCM (not floating point).
* **The place in the list is the sample number**: the first sample is 00, the second 01, up to 1F. ↑ and ↓ move a sample, **Remove** takes it out. A song plays sample numbers, so keep the order once a song uses the set.
* **Save .pak** / **Save .pak as...** writes the set; **Open .pak...** opens one again.
* The bottom line shows the number of samples and the total bytes of the set (at most 65536).

**Keep your WAV files.** A sample from an opened `.pak` keeps its sound data: you can change its name and note offset, but not its length, format or loop. To change those, remove it and add its WAV again at the same place.

## The settings of a sample
| Setting | What it does |
|---|---|
| **Name** | Up to 8 characters; TTVoice shows it in the instrument editor. |
| **Format** | `ADPCM`, `RAW8` or `RAW4` (below). |
| **Level** | `Peak`: the loudest point becomes full scale. `Loud`: also raises the softer parts (towards the loudness of an SCC channel at volume 15) and rounds off the peaks. Use Loud when a sample sounds too soft next to the SCC. |
| **Length (samples)** | The number of samples the whole WAV is turned into. A new WAV starts at the length that plays it at 8 kHz (a very short WAV, a single-cycle waveform, at 32). More samples = better sound and more bytes. |
| **Loop** | Off = a one-shot, it plays once. On = after the end the sample continues at the loop start, until a rest or note off. **Use loop from file** takes the loop from the WAV (see below); otherwise **Loop start** sets it as a percentage of the sample (0 = loop the whole sample). |
| **Recorded on note** | The note the WAV was recorded on (its root note), so that a note in TT sounds at its own pitch. Default C; taken from the WAV when it has one. |
| **Preview period** | Empty plays the sample at its original speed; a number plays it at that pitch period. |

**Preview** plays the sample as the cartridge will (**Stop** or `Esc` stops it; **Preview max (s)** limits how long a loop keeps playing). The line next to the settings tells how many bytes the sample takes and, for a looped sample, how high it can be played.

## Choosing the format
* **ADPCM** (4 bits per sample): the normal choice. Half the bytes of RAW8, good for drums, speech, effects and long instrument samples.
* **RAW8** (8 bits): the best sound, twice the bytes. For a few short sounds that must be clean, for example a kick or a snare, when the set has room.
* **RAW4** (4 bits, not compressed): for single-cycle waveforms you make by hand: exact control over every value.

*Note: ADPCM is advised for most samples. RAW8 and RAW4 are extras for special needs.*

For a single-cycle waveform, use ADPCM or RAW4 with 32 steps. It plays as high as 16 steps of RAW8 and sounds richer. See the SCCVoice Technical Reference, section 13.

## Loops and root notes from your sample editor
The tool reads the loop and the root note from the WAV, when your sample editor wrote them (the `smpl` chunk): OpenMPT, Audacity and most sample editors do. Set the loop and the root note there, export as WAV, and the tool picks them up; the row shows what it found ("file: ...").

## Samples as instruments
A sample instrument plays the notes of a track: its pitch follows the note, plus the sample's **note offset**. The tool calculates the note offset from the root note and, for a looped single-cycle waveform, from its length:

* A **one-shot or a long sample** (a recorded guitar note, a pad, a voice): set **Recorded on note** to the note the WAV was recorded on. A loop over the sustain part keeps the note sounding.
* A **single-cycle waveform** (one period, looped): use a length of 32, or 4, 8, 16, 64, 128 ... (32 times a power of two). Those lengths are tuned to the octave; other lengths are only tuned by the root note.

**High notes:** a higher note plays the sample faster, and the cartridge can deliver 255 bytes per interrupt. Above that a note sounds choppy. The limit depends on the bytes per loop cycle: with 16 bytes per cycle (32 samples ADPCM) you reach about G5 at 50 Hz. For high melodies, make a shorter version of the sample (fewer bytes per cycle) for the high register. When you export a ROM the tool lists the highest clean note of every sample, at 60 and 50 Hz.

## Samples as one-shots
The effects `C6y`/`C7y` (voice A) and `CAy`/`CBy` (voice B) play a sample once at a rate: about 8 kHz by default, up to 7 semitones higher or lower, or an octave down, with `C4y`/`C8y` (see <a href="sccvoice.md#one-shot-effects">One-shot effects</a>). The rate is a note of the song's period table, so a one-shot stays in tune with the song. A new WAV starts at the length for 8 kHz, so it plays at its original speed with the default rate (within a quarter tone; with A432 about half a semitone lower). Make drums and effects one-shots (Loop off).

## Exports
* **Export: ROM (TriloTracker)...** writes the cartridge ROM for TTVoice, with the sample list in its header. That is the ROM you give with a finished song (openMSX: `-romtype SCCPlusVoice`, or `SCCPlusVoiceRAM` to compose with). Most sets fit; the tool warns when a sample cannot be used in the ROM.
* **Export: bin + inc (game)...** writes only the sample data and an include file, for a game with the TriloTracker re-player (see the re-player documentation, `doc/sccvoice_pack.md`).

From the command line: `python sample_export.py SET.pak` lists the samples and how high each one can be played; `python sample_export.py SET.pak --rom SET.rom` writes the ROM.
