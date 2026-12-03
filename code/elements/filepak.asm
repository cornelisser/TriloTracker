;===========================================================
; filepak.asm -- TTVoice: loading a .PAK into the sample RAM of the SCCVoice
; cartridge (guide 6.3), from the song file dialog ("Load PAK"). In the song
; file dialog swap block (SWAP_FILE): only the dialog uses it.
;===========================================================

_FILMES_noram:
	db	"No sample RAM in the SCCVoice cartridge.    "


;===========================================================
; --- open_pakfile
; HL = the file name. Loads a .PAK (guide §8.1) into the sample RAM of the
; SCCVoice cartridge (guide §8.7): the sample count and names into TT,
; the data region (records, then the audio) into RAM banks 0-7, 2KB at a
; time through the DOS transfer buffer. The caller checked that there is
; RAM (sccv_ram_detect). From then on the samples play from RAM
; (sccv_mode). Changes all.
;===========================================================
open_pakfile:
	call	reset_hook
	ld	(_catch_stackpointer),sp
	ld	a,00000001b		; NO write
	call	open_file

	;--- Check for errors
	and	a
	call	nz,catch_diskerror

	ld	a,b
	ld	(disk_handle),a

	xor	a
	ld	(sample_count),a		; no samples while the RAM is written
	ld	hl,sample_names
	ld	de,sample_names+1
	ld	bc,MAX_SAMPLES*8-1
	ld	(hl)," "
	ldir					; no names yet: all spaces
	ld	de,buffer			; buffer+0: the sample count
	ld	hl,1
	call	read_file
	call	nz,catch_diskerror
	ld	a,(buffer)
	and	a
	jr.	z,.close			; an empty set
	cp	MAX_SAMPLES+1
	jr.	nc,.close			; not a sample-pak
	ld	l,a
	ld	h,0
	add	hl,hl
	add	hl,hl
	add	hl,hl				; count x 8 bytes of names
	ld	de,sample_names
	call	read_file
	call	nz,catch_diskerror
	ld	de,sample_total_blocks
	ld	hl,1
	call	read_file
	call	nz,catch_diskerror

	;--- the data region, chunk by chunk, into the sample RAM
	ld	de,0				; DE = offset in the data region
.chunk:					; read a chunk and write it (DE = its offset)
	push	de
	ld	de,buffer+32
	ld	hl,SCCV_RAM_CHUNK
	ld	a,(disk_handle)
	ld	b,a
	ld	c,_READ
	call	DOS				; -> HL = bytes read
	pop	de
	ld	a,h
	or	l
	jr.	z,.loaded			; end of the file
	ld	b,h
	ld	c,l
	push	de
	push	bc
	ld	hl,buffer+32
	call	sccv_ram_write
	pop	bc
	pop	hl
	add	hl,bc
	ex	de,hl				; DE = the next offset
	ld	a,d
	or	e
	jr.	nz,.chunk			; until 64KB are written

.loaded:					; the samples are in RAM: use them
	ld	a,(buffer)
	ld	(sample_count),a
	xor	a
	ld	(sample_base_bank),a		; the records start in RAM bank 0
	ld	a,SCCV_SCCPLUS_MODE|SCCV_MODE_RAM_WINDOW
	ld	(sccv_mode),a
	call	sccv_load_offsets

.close:					; close the file and restore the pages
	call	close_file
	call	set_songpage_safe
	call	set_hook
	ret


;===========================================================
; --- sccv_load_offsets
; The NOTE_OFFSETs of the samples now in the cartridge (ROM or sample
; RAM, sccv_mode) -> sccv_note_offset. Restores page 2 and the
; interrupts. Changes all.
;===========================================================
sccv_load_offsets:
	ld	a,(SCC_slot)
	ld	h,0x80
	call	enaslt			; SCCVoice in page 2 (interrupts off)
	ld	a,(sccv_mode)
	ld	(SCCV_MODE_REG),a
	call	sccv_copy_offsets
	jr	sccv_ram_restore


;===========================================================
; --- sccv_ram_detect
; Is there sample RAM in the SCCVoice (guide §7.2)? Writes two test
; bytes to RAM bank 0 through page 4 with the RAM window set and reads
; them back -> C = RAM present (the byte is restored). A cartridge
; without RAM shows ROM there. Restores the mode register (sccv_mode),
; page 2 and the interrupts. Changes all.
;===========================================================
sccv_ram_detect:
	ld	a,(SCC_voice_found)
	and	a
	ret	z				; NC: no SCCVoice
	ld	a,(SCC_slot)
	ld	h,0x80
	call	enaslt			; SCCVoice in page 2 (interrupts off)
	ld	a,SCCV_SCCPLUS_MODE|SCCV_MODE_RAM_WINDOW
	ld	(SCCV_MODE_REG),a
	xor	a
	ld	(SCCV_PAGE4_BANKREG),a	; RAM bank 0 on page 4 (select it before it is writable)
	ld	a,SCCV_SCCPLUS_MODE|SCCV_MODE_RAM_WINDOW|SCCV_MODE_PAGE4_WRITE
	ld	(SCCV_MODE_REG),a
	ld	hl,SCCV_WINDOW
	ld	c,(hl)			; C = the byte there now
	ld	(hl),SCCV_RAM_TEST_A
	ld	a,(hl)
	cp	SCCV_RAM_TEST_A
	jr	nz,.none			; not written: ROM
	ld	(hl),SCCV_RAM_TEST_B
	ld	a,(hl)
	cp	SCCV_RAM_TEST_B
	jr	nz,.none
	ld	(hl),c			; RAM: put the byte back
	call	sccv_ram_restore
	scf
	ret
.none:					; no RAM
	call	sccv_ram_restore
	or	a
	ret

;--- the mode register back to sccv_mode, page 2 back to the mapper slot, interrupts on. Changes all.
sccv_ram_restore:
	ld	a,(sccv_mode)
	ld	(SCCV_MODE_REG),a
	ld	a,(mapper_slot)
	ld	h,0x80
	call	enaslt
	ei
	ret


;===========================================================
; --- sccv_ram_write
; HL = source, BC = bytes, DE = offset in the .PAK data region (the
; bytes stay inside one 8KB bank) -> written to RAM bank DE >> 13
; through page 4 (guide §8.7). Restores the mode register, page 2 and
; the interrupts. Changes all.
;===========================================================
sccv_ram_write:
	push	bc
	push	de
	push	hl
	ld	a,(SCC_slot)
	ld	h,0x80
	call	enaslt			; SCCVoice in page 2 (interrupts off)
	pop	hl
	pop	de
	pop	bc				; ENASLT changes all registers
	ld	a,SCCV_SCCPLUS_MODE|SCCV_MODE_RAM_WINDOW
	ld	(SCCV_MODE_REG),a
	ld	a,d
	rlca
	rlca
	rlca
	and	SCCV_RAM_BANKS-1		; bank = offset >> 13
	ld	(SCCV_PAGE4_BANKREG),a	; selected before page 4 is writable
	ld	a,SCCV_SCCPLUS_MODE|SCCV_MODE_RAM_WINDOW|SCCV_MODE_PAGE4_WRITE
	ld	(SCCV_MODE_REG),a
	ld	a,d
	and	SCCV_RAM_BANK_MASK
	or	SCCV_WINDOW_HI
	ld	d,a				; DE = 0x8000 + (offset & 0x1fff)
	ldir
	jr	sccv_ram_restore
