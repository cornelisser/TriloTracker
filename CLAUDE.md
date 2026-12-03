# CLAUDE.md — TriloTracker met SCCVoice (TTVoice)

Dit repo is TriloTracker (TTSCC, TTFM, TTSMS, TTMM) met de SCCVoice-variant **TTVoice**. De testmuziek
(`testmusic/`, niet in git) staat hier ook.

**SCCVoice zelf staat in een eigen repo: `C:\msx\SCCVoice`** (sinds 27-10-2026): de guide
(`docs/SCCVoice_Technical_Reference_and_Programming_Guide.md`), de openMSX-emulatie (`openmsx/`), de
sample-toolchain met de PAK-tool (`tools/`), `mod2tmu` (S3M / FAC Soundtracker naar TMU, `mod2tmu/`) en
voorbeelden (`examples/`). Zijn CLAUDE.md bevat de vaste
beslissingen, de werkwijze voor openMSX en de status. **Bij een conflict wint de guide; lees de relevante
paragraaf voordat je iets aan TTVoice wijzigt.** De re-player staat in `C:\msx\Trilotracker Re-Player SCC`.

## Taal

Nederlands met mij, tenzij ik anders vraag. Code en commentaar in het Engels.

## Werkwijze

- Verander geen gedrag in bestaande bestanden zonder dat ik erom vraag. Bij "kijk alleen": niets aanpassen.
- TTVoice bouwen zoals `compile/makeVOICE.bat` (vanuit `compile/`: `sjasm -s ..\ttrackerVOICE.asm ttvoice.com`,
  dan naar `compile/bin/TTVOICE.COM` en `..\TTEmulicious\DiskB\TTVOICE.COM`). TTSCC moet byte-identiek blijven
  bij TTVoice-wijzigingen; `FREE_REPLAY` moet ≥ 0 blijven.
- mod2tmu staat sinds 27-10-2026 in het SCCVoice-repo (`mod2tmu/`); de geconverteerde songs gaan naar
  `testmusic/` hier.

## TriloTracker-integratie (TTVoice) — zoals gebouwd

TTVoice = TTSCC + `DEFINE TTVOICE` (`ttrackerVoice.asm`); alle SCCVoice-code staat onder
`IFDEF TTVOICE`, TTSCC en TTFM bouwen uit dezelfde bron. Gebruikersdocumentatie:
`documentation/sccvoice.md`.

- **Samples in de cartridge-ROM** (niet in machine-RAM): `pak_to_rom.py --header --window both
  --mode plus` (guide §8.4, in `tools/` van het SCCVoice-repo). TT leest bij het opstarten de header (aantal, namen, base bank,
  NOTE_OFFSETs); de records blijven in ROM. Patterns/RAM-indeling ongewijzigd.
- **Fill engine** voor beide voices, venster `0x8000`–`0xBFFF` (pagina 4+5, SCC+-modus); elke
  fill mapt eerst zijn eigen banks en wacht tot `FILL_BUSY` (STATUS bit 6) 0 is. Geen I/O-poorten.
- **Voices A en B** (identiek, één driverroutine, record `sccv_voice_a`/`_b`): instrument-golfvorm 32–63 =
  sample 0–31 op voice A, 64–95 op voice B; noot op een PSG- of SCC-kanaal → de periode van dat kanaal (PSG: periode − 1, dus dezelfde toonhoogte als op de SCC) en zijn volume
  (PSG: opnieuw berekend met de SCC-tabel, lineair); dat kanaal stil; laatste noot per voice wint; instrument met `HOLD`. `sccv_capture`
  draait aan het begin van `replay_route`, vóór de AY-write.
- **One-shots:** `C6y`/`C7y` voice A, `CAy`/`CBy` voice B (sample 0–31); `C4y`/`C8y` rate-index = een noot uit de
  periodetabel van de song (index 8 = B3, `SCCV_RATE_NOTE`, niet getransponeerd; guide §7.7), `C5y`/`C9y` volume;
  zonder `HOLD`.
- **Geen sample editor** (verwijderd 27-10-2026): samples bewerken in de PAK-tool. Een .PAK laden in het
  sample-RAM: **Load PAK** in de song-file-dialog (in TTVoice i.p.v. Load Backup; code `code/elements/filepak.asm`
  in het SWAP_FILE-blok). De instrument editor toont bij golfvorm 32–95 de sample-info (voice + nummer, naam,
  start/end, loop, formaat, NOTE_OFFSET) i.p.v. de golfvorm.
- **Detectie** (`code/sound/sccdetect.asm`): alle slots, SCCVoice > SCC+ > SCC; Voice-test met
  5 bytes op `0xB8EE` (guide §7.1).
- Code: `code/sound/sccvoice.asm` (header, records), `sccv_*`/`sv_*` in `code/replayerSCC.asm`.
