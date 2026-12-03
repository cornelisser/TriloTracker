<a href="sccvoice.md">< back</a>

# SCCVoice: getting started
This page gets TTVoice running with SCCVoice samples: the emulator, the cartridge, and the steps from a WAV file to a sample you play in a song.

## What you need
* **openMSX with SCCVoice.** The normal openMSX does not know the SCCVoice cartridge; you need a build with the SCCVoice emulation (see below).
* **TTVOICE.COM** on a disk, with the MSX-DOS 2 system files (`MSXDOS2.SYS`, `COMMAND2.COM`).
* **A sample ROM only for a finished song** (a `.rom` file). To compose you need no ROM: the SCCVoice RAM cartridge (below) takes your samples with **Load PAK**. Composing with a ROM works too: `examples/empty.rom` from the SCCVoice package is a cartridge ROM without samples, you load yours with **Load PAK**. Any ROM made with the PAK tool works as well, for example `examples/sampless.rom` (a few test samples).
* **The PAK tool** (`tracker_pak_gui.py`) to make your own samples: see <a href="sccvoice_samples.md">Making samples</a>. It needs Python 3.10 or newer.

## openMSX with SCCVoice
There are ready-made builds of openMSX 21.0 with SCCVoice for Windows, macOS (Apple Silicon and Intel) and Linux on the releases page of <a href="https://github.com/cornelisser/openMSX">github.com/cornelisser/openMSX</a>.

* **Windows:** unpack the zip and start `openmsx.exe` (or Catapult).
* **macOS:** open the `.dmg` that fits your Mac: `aarch64` for Apple Silicon (M1, M2, ...), `x86_64` for an Intel Mac (Apple menu > About This Mac shows the chip). The build is not signed by Apple, so the first time macOS refuses to open it: right-click the app and choose **Open**. If macOS still blocks it, type in Terminal: `xattr -dr com.apple.quarantine /Applications/openMSX.app`.
* **Linux:** unpack the archive, or build openMSX yourself (below).

openMSX needs the system ROMs of the machine you choose, as always; see the openMSX documentation ("Setting up System ROMs").

You can also build it yourself: take openMSX 21.0 (`git clone --branch RELEASE_21_0 https://github.com/openMSX/openMSX.git`), add SCCVoice with `git apply openmsx_21_0_sccvoice.patch` or `python3 install_sccvoice.py <openMSX folder>` (both in `openmsx/` of the SCCVoice package, see `INSTALL.txt` there), and build as the openMSX compile guide says.

## The cartridge
The SCCVoice cartridge is an SCC+ with two sample voices. openMSX has it in two forms.

**To compose: the RAM cartridge**, the extension `scc_voice`. It has RAM instead of ROM; **Load PAK** loads your samples into it:

```
openmsx -machine Panasonic_FS-A1GT -diska TTDISK -ext scc_voice
```

In **Catapult**: add the extension `scc_voice` to the extension list.

**With a sample ROM: a ROM type.** A sample ROM is not in the openMSX software database, so openMSX cannot tell its mapper from the file: you give the ROM type yourself.

| ROM type | Cartridge |
|---|---|
| `SCCPlusVoiceRAM` | The sample ROM plus 64KB sample RAM: with **Load PAK** in TTVoice you try new samples without making a new ROM. |
| `SCCPlusVoice` | The sample ROM only, as in a released game or demo. |

Start openMSX from the command line (one line):

```
openmsx -machine Panasonic_FS-A1GT -diska TTDISK -cart empty.rom -romtype SCCPlusVoiceRAM
```

`TTDISK` is a folder with `MSXDOS2.SYS`, `COMMAND2.COM`, `TTVOICE.COM` and your songs; openMSX shows the folder as a disk, so files you save in TTVoice appear in it. Or a `.dsk` disk image.

In **Catapult** with a ROM: choose the machine, put the ROM in cartridge slot A, set its type (mapper) to `SCCPlusVoiceRAM`, set disk A to your disk folder or image, and start.

At startup TTVoice looks in all slots for the best sound cartridge: SCCVoice, else SCC+, else SCC. The samples need the SCCVoice cartridge; without it you hear only the PSG and the SCC.

## Your first sample
1. Make a sample set in the PAK tool: drop one or more WAV files on it, check them with **Preview**, and save the set as a `.pak` in your disk folder (`TTDISK`). See <a href="sccvoice_samples.md">Making samples</a>.
2. In TTVoice, open the file dialog `[F5]`, choose **Load PAK** and your `.pak`. TTVoice copies the samples into the cartridge RAM.
3. **As a one-shot** (a drum, a sound effect, speech): put `CA0` in a pattern to play sample 00 once on voice B (`C6y`/`C7y` for voice A). The sample plays at about 8 kHz, its original speed when the PAK tool kept the default length.
4. **As an instrument** (notes): in the instrument editor `[F2]`, move `Wav:` past `1F` to `A00` (sample 00 on voice A) or `B00` (on voice B), and play notes with it on a PSG or SCC track.

See <a href="sccvoice.md">SCCVoice</a> for how sample instruments and the effects behave.

## Working on a song
* **The song does not contain the samples.** A `.TMU` only says which sample number an instrument or effect plays. Keep the `.pak` next to the song, best with the same name (`MYSONG.TMU` and `MYSONG.PAK`), and keep the WAV files as well: you change a sample in the PAK tool from its WAV.
* **After starting TTVoice, load the PAK again.** The cartridge RAM keeps the samples only until you restart TTVoice or load another `.pak`; then the samples of the cartridge ROM are back.
* **Changing samples:** edit the set in the PAK tool, save it, and use **Load PAK** again. The song keeps playing sample numbers, so keep the order of the samples in the PAK tool the same: the place in the list is the sample number (00-1F), and moving a sample with ↑/↓ gives it another number.
* **When the song is finished:** export the set as a ROM (**Export: ROM (TriloTracker)** in the PAK tool). That ROM goes with the song: a listener starts it with `-romtype SCCPlusVoice` (no RAM needed). For a game, the PAK tool also writes the samples for the re-player (**Export: bin + inc (game)**).

## Real hardware
The SCCVoice cartridge does not exist as hardware yet. For now, compose in openMSX.
