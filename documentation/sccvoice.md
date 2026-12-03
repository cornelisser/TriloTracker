<a href="trilotracker.md">< back</a>

# SCCVoice (TTVoice)
TTVoice is TTSCC with additional support for the **SCCVoice** cartridge: an SCC+ with two extra ADPCM/PCM voices that play samples.

The two voices, **A** and **B**, are identical. Each one plays a sample
* as an instrument: it follows the notes of a PSG or SCC track, with pitch, loops, volume, macros and effects; or
* once (one-shot), started by an effect (drums, sound effects): `C6y`/`C7y` on voice A, `CAy`/`CBy` on voice B.

The samples are not loaded into the MSX RAM, so all pattern memory stays available. They are in the SCCVoice cartridge, next to the SCC: in its ROM, or, optionally, in its 64KB sample RAM.

## Where the samples come from
* **The cartridge ROM.** TTVoice reads the sample list (number, names, note offsets) from the ROM at startup. The sample ROM is generated with the PAK tool or supplied by the developer. Without a sample ROM the cartridge works as a normal SCC+.
* **Load PAK.** With the 64KB sample RAM in the cartridge (in openMSX: the RAM cartridge `-ext scc_voice`, or a ROM with `-romtype SCCPlusVoiceRAM`) you don't need a new ROM for every change: open the file dialog `[F5]`, choose **Load PAK** and a `.pak`. TTVoice writes it into the cartridge RAM and plays the samples from there, until you load another one or restart TTVoice (then the samples of the cartridge ROM are back). A cartridge without RAM says "No sample RAM in the SCCVoice cartridge".

A song (`.TMU`) does not contain the samples: keep the `.pak` with it.

## Sample instruments
In the instrument editor `[F2]`, move the `Wav:` value past `1F` to choose a sample: `A00`-`A1F` plays sample 00-1F on voice A, `B00`-`B1F` the same samples on voice B. Instead of the waveform, the editor then shows the sample: voice and number (`A00`-`B1F`), name, start, end, length, loop, format (ADPCM, RAW8 or RAW4) and note offset. To hear a sample, play notes with keyjazz in the instrument editor. The samples themselves are edited in the PAK tool (`tracker_pak_gui.py`); TTVoice itself has no sample editor.

A note on a PSG or SCC track with a sample instrument plays the sample on the instrument's voice:
* The pitch follows the note (Pitch Mode), plus the sample's NOTE_OFFSET. Vibrato, slides, arpeggio and tone macros work as for the SCC. A note sounds at the same pitch on a PSG track as on an SCC track.
* The volume follows the track volume and the volume macro; on a PSG track too with the SCC volume curve (linear, not the PSG one).
* A sample with a loop keeps playing until a rest, a note off, another instrument on that track, or the end of an instrument macro without a loop.
* The PSG or SCC channel itself is silent while it plays a sample instrument; the T (tone) and N (noise) bits in the macro have no effect on the sample playback.
* Per voice **the last note with a sample instrument wins**. Another track with a sample instrument on that voice stays silent until it plays a new note.
* With debug on in the configuration, the register line at the top of the screen shows an `A` or `B` after the period of each channel that plays a voice.

Keyjazz in the instrument editor plays a sample instrument on its voice. With instrument type "All" the PSG plays the note as well; set the type to SCC to hear only the sample.

<red>**note:**</red> Don't use the waveform link (`W`) in the macro of a sample instrument: a waveform 00-1F turns the track back into a normal PSG or SCC channel and stops its voice.

## Volume
The two voices have no volume of their own in the patterns; it depends on how the sample plays:
* **A sample instrument** follows its track, as an SCC channel does: the volume column, the volume effects (volume slides, tremolo), the instrument's volume macro and the SCC balance of the configuration.
* **A one-shot** has the volume of its voice, set with `C5y` (voice A) or `C9y` (voice B): 0-F, default F. It stays until you change it or start playback again, and also changes a one-shot that is playing. The track volume does not change a one-shot.
* `C5y` and `C9y` do not change a sample instrument.

## One-shot effects
| Effect | Meaning |
|---|---|
| `C6y` / `CAy` | Play sample y (0-F) once on voice A / B |
| `C7y` / `CBy` | Play sample 10+y (10-1F) once on voice A / B |
| `C4y` / `C8y` | One-shot rate of voice A / B: a note of the period table (below), default 8 = B3 (about 8 kHz) |
| `C5y` / `C9y` | One-shot volume of voice A / B, 0-F (default F), also while playing |

The rate is a note of the song's period table (A440, A445 Konami, A448 or A432, in the configuration), so a one-shot stays in tune with the song: index 8 is B3, y - 8 semitones from it, 0 is an octave down (B2). Transpose does not change it.

Starting playback (song, pattern or from the cursor) sets the rate and the volume of both voices back to 8 and F, as the re-player does at the start of a song. Put the `C4y`/`C8y` and `C5y`/`C9y` you need at the start of the song. Playing from the middle of a song does not know an earlier `C4y`. Keyjazz and note audition keep the last rate and volume.

| y | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | **8** | 9 | A | B | C | D | E | F |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Note | B2 | E3 | F3 | F#3 | G3 | G#3 | A3 | A#3 | **B3** | C4 | C#4 | D4 | D#4 | E4 | F4 | F#4 |
| A440 (Hz) | 3951 | 5272 | 5584 | 5917 | 6269 | 6641 | 7046 | 7457 | **7902** | 8363 | 8860 | 9395 | 9943 | 10559 | 11186 | 11853 |
| A445 (Hz) | 3995 | 5335 | 5655 | 5986 | 6347 | 6716 | 7116 | 7536 | **7990** | 8462 | 8971 | 9495 | 10083 | 10653 | 11292 | 11972 |

Every rate plays without underruns at 50 and 60 Hz, in RAW8 and ADPCM. The PAK tool makes new one-shots for 8 kHz: at index 8 they play at their original speed, within a quarter tone (with A432 about half a semitone lower).

See <a href="effects.md">Effects</a>. A one-shot plays once and stops by itself; a new sample effect, or a note with a sample instrument on that voice, restarts the voice. Stopping playback stops both voices.

## Limits
* **High notes:** a sample is played faster for higher notes, and the cartridge buffer holds 255 bytes per interrupt. A note above that limit underruns: the sample keeps playing but sounds choppy. How high you can go depends on the sample (its cycle length and NOTE_OFFSET); the PAK tool tells you (see <a href="sccvoice_samples.md#samples-as-instruments">Samples as instruments</a>). See the SCCVoice Technical Reference, section 14.
* Up to 32 samples and 64KB of sample data per ROM.
* Two samples at a time: one per voice, as an instrument or as a one-shot.
* Song compiler / re-player: `tmucompile_pack.py` with the packed re-players assembled with `SCCVOICE` (TT re-player pack project, `doc/sccvoice_pack.md`). The original `tmucompile.py` and re-player do not support SCCVoice.
