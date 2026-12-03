<a href="sccvoice.md">< back</a>

# About SCCVoice
SCCVoice (SCCボイス) is a sound cartridge for the MSX: a Konami SCC+ with two extra voices that play samples. With TTVoice you compose for 3 PSG channels, 5 SCC channels and 2 sample voices, **A** and **B**, at the same time.

## Why
The SCC is the sound of Konami's MSX games: five channels that each loop a 32-byte waveform. That is perfect for leads, basses and pads, but a 32-byte waveform cannot hold a real drum, a voice or a recorded instrument. Konami brought samples to the MSX with the Konami Synthesizer cartridge, but its high CPU load made it hard to use as a real music resource. SCCVoice adds exactly that to the SCC cartridge, without taking anything away: the five SCC channels work as before, and software that knows nothing about SCCVoice sees a normal SCC+.

## The idea: simple hardware, intelligent software
The cartridge does only what must happen in real time: read sample bytes, decode them and play them at the right speed. Everything that can be worked out beforehand is done on the PC, once:

* **The PAK tool** turns WAV files into samples the cartridge can play, works out the loops and the tuning, and packs them into a sample set.
* **The voices count pitch like an SCC channel.** A note on a sample voice uses the same period as the same note on the SCC, so TriloTracker plays samples with its normal note tables, vibrato and slides.
* **The samples stay in the cartridge.** The cartridge reads them from its own ROM (or sample RAM) by itself, so the MSX RAM stays free for your song and the CPU hardly notices the samples playing.

## The hardware in short
| | Each voice (A and B) |
|---|---|
| Formats | ADPCM (4 bits per sample, compressed), RAW8 (8 bits), RAW4 (4 bits) |
| Speed | 3579545 / (period + 1) samples per second, the period counter of an SCC channel; one-shots default to about 8 kHz |
| Loops | Click-free loops, also very short ones (single-cycle waveforms) |
| Volume | 0-15, like an SCC channel; a voice is mixed at twice the level of one SCC channel |
| Sound | A low-pass filter at about 3.5 kHz: a warm, typical 8-bit sample sound |
| Buffer | 255 bytes, refilled by the cartridge every interrupt; this sets how high a sample can be played |

The cartridge holds the samples in its ROM or (optional) RAM.

## The project
| Part | Status |
|---|---|
| SCCVoice Technical Reference & Programming Guide | The leading description of the hardware, the sample format and the drivers |
| openMSX emulation | Ready: openMSX 21.0 with the SCCVoice cartridge (Windows, macOS, Linux) |
| PAK tool | Ready: builds sample sets from WAV files; used in every project |
| mod2tmu | Ready: converts S3M and FAC Soundtracker songs to TTVoice (TMU and PAK) |
| TTVoice (TriloTracker) | Ready: sample instruments and one-shots on both voices |
| TriloTracker re-player | Ready: songs with samples in games and demos |
| Hardware (FPGA cartridge) | In development; not available yet |

The technical details are in the SCCVoice Technical Reference & Programming Guide (`docs/` of the SCCVoice package).

Next: <a href="sccvoice_setup.md">Getting started</a>.
