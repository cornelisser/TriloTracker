;------------------------------------------------------------
; SCCVoice cartridge (TTVOICE only)
;
; The samples live in a ROM image in the SCCVoice cartridge, made with
; pak_to_rom.py --header --window both --mode plus (in tools/ of the
; SCCVoice repository). Bank 0 holds a
; ROM header (guide §8.4) with the sample count, the names and the bank
; of the records. TT reads it once at startup; the records stay in ROM.
; A cartridge with the optional sample RAM (guide §6.3) can instead get a
; .PAK from disk (sample editor, F5): its data goes into RAM banks 0-7 and
; the samples play from there, with mode register bit 6 (RAM window) set.
;------------------------------------------------------------

SCCV_HEADER_BANK	equ 0			; bank with the ROM header
SCCV_HEADER_ADDR	equ 0x8000		; header address with its bank on page 4
SCCV_PAGE4_BANKREG	equ 0x9000		; page 4 bank register (uncoupled in SCC+ mode)
SCCV_SCCPLUS_MODE	equ 0x20		; mode register value: SCC+ mode
SCCV_MODE_RAM_WINDOW	equ 0x40		; mode register bit 6: pages 4+5 show the sample RAM (guide §2.4)
SCCV_MODE_PAGE4_WRITE	equ 0x04		; mode register bit 2: page 4 RAM writable (in SCC+ mode)
SCCV_RAM_BANKS	equ 8			; 64KB of sample RAM in 8KB banks
SCCV_RAM_BANK_MASK	equ 0x1f		; offset high byte -> address inside an 8KB bank
SCCV_RAM_TEST_A	equ 0x55		; test bytes of sccv_ram_detect
SCCV_RAM_TEST_B	equ 0xaa
SCCV_RAM_CHUNK	equ 2048		; bytes read from disk at a time (the DOS transfer buffer)
SCCV_MODE_REG	equ 0xbffe		; SCC+ mode register
SCCV_PAGE5_BANKREG	equ 0xb000		; page 5 bank register (bit 7 = SCC+ enable)
SCCV_PAGE5_SCCPLUS	equ 0x80		; page 5 bank value bit that keeps SCC+ enabled

; sample window: pages 4+5 (0x8000-0xBFFF), even blocks on page 4, odd on page 5
SCCV_WINDOW		equ 0x8000		; CPU address of the 16KB window
SCCV_WINDOW_HI	equ 0x80		; high byte of SCCV_WINDOW
SCCV_WINDOW_MASK	equ 0x3f		; offset high byte -> address inside the window
SCCV_PAIR_MASK	equ 0xc0		; offset high byte -> block pair (16KB) part
SCCV_PAIR_SIZE_HI	equ 0x40		; high byte of a block pair size (16KB)

;-- voice registers in the SCC+ register window (guide 2.2): both voices have the same
;-- layout, voice A from 0xb8e0, voice B from 0xb8f0; a register = SV_BASE + offset
SCCV_REG_HI		equ 0xb8		; high byte of the SCC+ register window
SCCV_BASE_A		equ 0xe0		; low byte of the first voice A register
SCCV_BASE_B		equ 0xf0		; low byte of the first voice B register
SCCV_R_FILL		equ 0x00		; W: fill the FIFO to this level, R: bytes still needed
SCCV_R_CTRL		equ 0x01		; W: CTRL, R: STATUS
SCCV_R_PITCH	equ 0x02		; PITCH L/H: the period
SCCV_R_VOLUME	equ 0x04		; 0-15
SCCV_R_START	equ 0x05		; ROM_START_ADDR L/H
SCCV_R_END		equ 0x07		; ROM_END_ADDR L/H, exclusive
SCCV_R_REPEAT	equ 0x09		; ROM_REPEAT_ADDR L/H (= END: no loop)
SCCV_R_STEP		equ 0x0b		; loop override: STEP_INDEX, PREDICTOR_L, PREDICTOR_H (last)
SCCV_R_DATA		equ 0x0e		; W: DATA, R: LEVEL
SCCV_OVERRIDE_LEN	equ 3			; STEP_INDEX, PREDICTOR_L, PREDICTOR_H

; voice state record (sccv_voice_a, sccv_voice_b in replayerSCCRAM.asm)
SV_ACTIVE		equ 0			; SV_IDLE / SV_FILLING / SV_DRAINING
SV_LAST		equ 1			; 1 = the current segment ends at the sample END
SV_FORMAT		equ 2			; ADPCM_CTRL format bits of the sample
SV_POS		equ 3			; 2: offset where the next segment starts
SV_END		equ 5			; 2: sample END offset (exclusive)
SV_REPEAT		equ 7			; 2: loop start offset (= SV_END: no loop)
SV_BANK_LO		equ 9			; page 4 bank value of the current segment
SV_BANK_HI		equ 10			; page 5 bank value (0x80|bank)
SV_BASE		equ 11			; low byte of the voice's first register (SCCV_BASE_A/B)
SV_CTRL_ON		equ 12			; CTRL value that started the voice (restart after an underrun)
SV_REQUEST		equ 13			; sample to start, SCCV_REQ_STOP or SCCV_REQ_NONE
SV_ONESHOT		equ 14			; 1: started by an effect (fixed rate, effect volume, no HOLD)
SV_OWNER		equ 15			; 2: TRACK record of the channel that plays it as an instrument (0 = none)
SV_PITCH		equ 17			; 2: period of the owner channel (this interrupt)
SV_VOLUME		equ 19			; volume of the owner channel (this interrupt)
SV_FX_VOLUME	equ 20			; effect volume 0-15 (C5y / C9y)
SV_FX_RATE		equ 21			; effect rate index 0-15 (C4y / C8y), a note of the period table
SV_MARK		equ 22			; letter in the register debug line ("A"/"B")
SV_REC_SIZE		equ 23

SV_IDLE		equ 0			; nothing playing
SV_FILLING		equ 1			; the FIFO is filled each interrupt
SV_DRAINING		equ 2			; sample END reached, stop when the FIFO is empty

; driver
SCCV_FILL_TARGET	equ 255			; FIFO level to fill to each interrupt: the full FIFO (guide 9.4)
SCCV_FILL_TIMEOUT	equ 24			; FILL_BUSY polls before giving up (a full fill takes ~31 us = a few polls)
SCCV_STATUS_FILLBUSY	equ 6			; status bit: the fill engine is still working (guide 3.2)
SCCV_WAVE_SAMPLE	equ 32			; instrument waveform 32-63 = sample 0-31 on voice A ...
SCCV_WAVE_VOICE_B	equ 64			; ... 64-95 = sample 0-31 on voice B (bits 5-6 = target, guide 10)
SCCV_WAVE_END	equ 96			; first waveform value after the samples
SCCV_WAVE_INDEX	equ 0x1f		; waveform bits 0-4: waveform or sample number
SCCV_WAVE_B_BIT	equ 6			; waveform bit 6: the sample plays on voice B
SCCV_RATES		equ 16			; rate indexes 0-15 (guide 7.7)
SCCV_RATE_DEFAULT	equ 8			; the default rate index: SCCV_RATE_NOTE
SCCV_RATE_NOTE	equ 36			; B3, the note of index 8 (7990 Hz with A445, 7902 Hz with A440)
SCCV_SCC_CHANNELS	equ 5			; TRACK_Chan4..TRACK_Chan8
SCCV_PSG_CHANNELS	equ 3			; TRACK_Chan1..TRACK_Chan3
SCCV_CHANNELS	equ SCCV_PSG_CHANNELS+SCCV_SCC_CHANNELS	; all channels that can play a voice
SCCV_NOTE_MAX	equ 96			; highest note in the tone table (97 = rest)
SCCV_REQ_NONE	equ 255			; SV_REQUEST: nothing to do
SCCV_REQ_STOP	equ 254			; SV_REQUEST: stop the voice
SCCV_VOLUME_MAX	equ 15

; header fields (offsets from SCCV_HEADER_ADDR)
SCCV_HDR_MAGIC	equ 0x00		; 8 bytes "SCCVOICE"
SCCV_HDR_VERSION	equ 0x08
SCCV_HDR_COUNT	equ 0x09		; sample count
SCCV_HDR_TOTAL_BLOCKS	equ 0x0a		; number of sample banks
SCCV_HDR_BASE_BANK	equ 0x0b		; bank of sample block 0 (the records)
SCCV_HDR_WINDOW	equ 0x0c		; window used by the driver
SCCV_HDR_FLAGS	equ 0x0d
SCCV_HDR_NAMES	equ 0x10		; count x 8 bytes names

SCCV_HDR_VERSION_1	equ 1			; header version TT understands
SCCV_HDR_MAGIC_LEN	equ 8
SCCV_WINDOW_BOTH	equ 45			; pages 4+5 as one 16KB window
SCCV_FLAG_PLUS	equ 0x01		; driver runs in SCC+ mode
SCCV_FLAG_BIT7_IGN	equ 0x02		; bank = value & 0x7F
SCCV_FLAGS_TT	equ SCCV_FLAG_PLUS|SCCV_FLAG_BIT7_IGN	; flags TT needs

_SCCV_MAGIC:
	db	"SCCVOICE"


;===========================================================
; --- sccv_copy_offsets
; The SCCVoice in page 2, its mode register set: the NOTE_OFFSET of every
; sample (byte 0 of its record, records from sample_base_bank on 0x8000)
; -> sccv_note_offset. Changes AF, B, DE, HL.
;===========================================================
sccv_copy_offsets:
	ld	a,(sample_count)
	and	a
	ret	z				; no samples
	ld	b,a
	ld	a,(sample_base_bank)
	ld	(SCCV_PAGE4_BANKREG),a	; records on 0x8000
	ld	hl,SCCV_WINDOW+SCCV_REC_NOTEOFFSET
	ld	de,sccv_note_offset
.offsetLoop:				; copy byte 0 of each record (B = records left)
	ld	a,(hl)
	ld	(de),a
	inc	de
	ld	a,l
	add	a,SCCV_REC_SIZE
	ld	l,a
	jr	nc,99f
	inc	h
99:
	djnz	.offsetLoop
	ret


;===========================================================
; --- sccv_read_header
; Reads the ROM header of the SCCVoice cartridge -> sample_count,
; sample_total_blocks, sample_base_bank, sample_names. sample_count = 0
; when there is no SCCVoice in SCC_slot or no valid header.
; Restores page 2 to the mapper slot. Changes all.
;===========================================================
sccv_read_header:
	ld	a,SCCV_SCCPLUS_MODE
	ld	(sccv_mode),a			; samples from ROM (a loaded .PAK is gone)
	xor	a
	ld	(sample_count),a
	ld	hl,sample_names
	ld	de,sample_names+1
	ld	bc,MAX_SAMPLES*8-1
	ld	(hl)," "
	ldir					; no names yet: all spaces
	ld	a,(SCC_voice_found)
	and	a
	ret	z				; no SCCVoice found -> no samples
	ld	a,(SCC_slot_found)
	ld	b,a
	ld	a,(SCC_slot)
	cp	b
	ret	nz				; other slot set in the config -> no samples

	ld	h,0x80
	call	enaslt			; SCCVoice in page 2 (interrupts off)
	ld	a,SCCV_SCCPLUS_MODE
	ld	(SCCV_MODE_REG),a
	ld	a,SCCV_HEADER_BANK
	ld	(SCCV_PAGE4_BANKREG),a	; header bank on 0x8000

	;--- check the magic
	ld	hl,SCCV_HEADER_ADDR+SCCV_HDR_MAGIC
	ld	de,_SCCV_MAGIC
	ld	b,SCCV_HDR_MAGIC_LEN
.magicLoop:					; compare the magic (B = bytes left)
	ld	a,(de)
	cp	(hl)
	jr	nz,.done			; no header -> no samples
	inc	hl
	inc	de
	djnz	.magicLoop

	;--- check version, window and flags
	ld	a,(SCCV_HEADER_ADDR+SCCV_HDR_VERSION)
	cp	SCCV_HDR_VERSION_1
	jr	nz,.done			; unknown version -> no samples
	ld	a,(SCCV_HEADER_ADDR+SCCV_HDR_WINDOW)
	cp	SCCV_WINDOW_BOTH
	jr	nz,.done			; not built for TT -> no samples
	ld	a,(SCCV_HEADER_ADDR+SCCV_HDR_FLAGS)
	and	SCCV_FLAGS_TT
	cp	SCCV_FLAGS_TT
	jr	nz,.done			; not built for TT -> no samples
	ld	a,(SCCV_HEADER_ADDR+SCCV_HDR_COUNT)
	cp	MAX_SAMPLES+1
	jr	nc,.done			; too many samples -> no samples

	;--- copy the layout and the names
	ld	c,a				; C = sample count
	ld	a,(SCCV_HEADER_ADDR+SCCV_HDR_TOTAL_BLOCKS)
	ld	(sample_total_blocks),a
	ld	a,(SCCV_HEADER_ADDR+SCCV_HDR_BASE_BANK)
	ld	(sample_base_bank),a
	ld	a,c
	and	a
	jr	z,.done			; 0 samples -> no names to copy
	ld	(sample_count),a
	ld	l,a
	ld	h,0
	add	hl,hl
	add	hl,hl
	add	hl,hl				; count x 8 bytes
	ld	b,h
	ld	c,l
	ld	hl,SCCV_HEADER_ADDR+SCCV_HDR_NAMES
	ld	de,sample_names
	ldir

	;--- NOTE_OFFSET of every sample (a voice adds it to the note)
	call	sccv_copy_offsets

.done:					; restore page 2 and the interrupts
	ld	a,(mapper_slot)
	ld	h,0x80
	call	enaslt
	ei
	ret


;===========================================================
; --- sccv_read_record
; A = sample number -> sccv_record = its 16-byte record from the
; cartridge ROM (all 0 when the sample does not exist). Restores page 2
; and the interrupts; each fill maps its own banks. Changes all.
;===========================================================
sccv_read_record:
	ld	c,a				; C = sample number
	ld	hl,sccv_record
	ld	b,SCCV_REC_SIZE
.clearLoop:					; clear the record buffer (B = bytes left)
	ld	(hl),0
	inc	hl
	djnz	.clearLoop
	ld	a,(sample_count)
	cp	c
	ret	c
	ret	z				; no such sample -> record stays 0

	push	bc
	ld	a,(SCC_slot)
	ld	h,0x80
	call	enaslt			; SCCVoice in page 2 (interrupts off)
	pop	bc				; ENASLT changes all registers
	ld	a,(sccv_mode)
	ld	(SCCV_MODE_REG),a		; ROM or the sample RAM in the window
	ld	a,(sample_base_bank)
	ld	(SCCV_PAGE4_BANKREG),a	; records on 0x8000
	ld	l,c
	ld	h,0
	add	hl,hl
	add	hl,hl
	add	hl,hl
	add	hl,hl				; x SCCV_REC_SIZE
	ld	de,SCCV_WINDOW
	add	hl,de
	ld	de,sccv_record
	ld	bc,SCCV_REC_SIZE
	ldir
	jr	sccv_read_header.done	; restore page 2 and the interrupts
