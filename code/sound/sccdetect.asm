;------------------------------------------------------------
; SCC-search
; Based on SCC-search v1.0 by Alwin Henseler, using the method described
; in bulletin # 18 MSX-club Enschede.
;
; All slots are searched and the best device is chosen:
;   SCCVoice (TTVOICE only) > SCC+ (SCC-I) > SCC
; With equal devices the first slot found is kept.
;
; SCCVoice detection: see the SCCVoice technical reference, §7.1.
; SCCVoice is SCC+ register-compatible; in SCC+ mode ADPCM_CTRL is at
; 0xB8E1 and ADPCM_DATA/ADPCM_LEVEL at 0xB8EE. 5 bytes written to
; ADPCM_DATA must raise ADPCM_LEVEL by exactly 5. A plain SCC+ does not
; decode that range.
;
; output: SCC_slot_found = slot of the chosen SCC (255 = no SCC found)
;         SCC_type       = 0 SCC, 1 SCC+ (also for SCCVoice)
;         SCC_voice_found = 1 if the chosen slot is an SCCVoice (TTVOICE)
;         B = SCC_slot_found
;------------------------------------------------------------
enaslt:          equ #0024
exptbl:          equ #fcc1
slttbl:          equ #fcc5

SCC_RANK_NONE	equ 0			; no SCC in the slot
SCC_RANK_SCC	equ 1			; SCC
SCC_RANK_PLUS	equ 2			; SCC+ (SCC-I)
SCC_RANK_VOICE	equ 3			; SCC+ with SCCVoice

IFDEF TTVOICE
SCCV_PLUS_CTRL	equ 0xb8e1		; ADPCM_CTRL in the SCC+ register window
SCCV_PLUS_DATA	equ 0xb8ee		; ADPCM_DATA (write) / ADPCM_LEVEL (read)
SCCV_DETECT_LEN	equ 5			; bytes pushed into the FIFO for detection
ENDIF

;===========================================================
; --- find_SCC
; Searches all slots for the best SCC. -> see header. Changes all.
;===========================================================
find_SCC:
	xor	a
	ld	(SCC_type),a
	ld	(SCC_rank),a
IFDEF TTVOICE
	ld	(SCC_voice_found),a
ENDIF
	dec	a
	ld	(SCC_slot_found),a		; 255 = no SCC found (yet)

	di
	;--- get the current page 2 slot
	in	a,(0xa8)			; read prim. slotregister
	rra
	rra
	rra
	rra
	and	00000011b			; A = prim.slot page 2
	ld	b,0
	ld	c,a
	ld	hl,exptbl
	add	hl,bc
	bit	7,(hl)			; page 2-slot expanded ?
	jr	z,.saveSlot
	ld	hl,slttbl
	add	hl,bc
	ld	a,(hl)			; A = sec.sel.reg. of page 2-slot
	rra
	rra
	and	00001100b			; bit 1/2 = sec.slot page 2
	or	c
	set	7,a				; compose sec.slot-code
.saveSlot:					; keep the page 2 slot on the stack
	push	af
	ld	a,(exptbl)			; 1st slot to test

.slotLoop:					; loop over all slots (A = slot code to test)
	push	af
	ld	h,0x80
	call	enaslt			; switch slot-to-test in 8000-bfffh
	call	scc_test_slot		; A = SCC_RANK_* of this slot
	pop	bc				; B = tested slot code

	;--- keep the best slot
	ld	hl,SCC_rank
	cp	(hl)
	jr	c,.nextSlot			; lower rank -> keep the best so far
	jr	z,.nextSlot			; same rank -> keep the first one found
	ld	(hl),a
	ld	c,a
	ld	a,b
	ld	(SCC_slot_found),a
	ld	a,c
	cp	SCC_RANK_PLUS
	ld	a,0
	jr	c,99f
	inc	a				; SCC+ or SCCVoice
99:
	ld	(SCC_type),a
IFDEF TTVOICE
	ld	a,c
	cp	SCC_RANK_VOICE
	ld	a,0
	jr	nz,99f
	inc	a
99:
	ld	(SCC_voice_found),a
ENDIF

.nextSlot:					; go to the next slot (B = slot just tested)
	bit	7,b				; test-slot = sec.slot ?
	jr	z,.nextPrim
	ld	a,b
	add	a,4				; increase sec.slotnumber
	bit	4,a				; sec.slot = 4 ?
	jr	z,.slotLoop
.nextPrim:					; next primary slot, or done after slot 3
	ld	a,b
	and	00000011b
	cp	3				; prim.slot = 3 ?
	jr	z,.done
	inc	a				; increase prim.slotnumber
	ld	d,0
	ld	e,a
	ld	hl,exptbl
	add	hl,de
	or	(hl)				; combine slot-expansion with slotcode
	jr	.slotLoop

.done:					; all slots tested: restore page 2
	pop	af				; retrieve page 2-slot from stack
	ld	h,0x80
	call	enaslt			; restore original page 2-slot
	ei
	ld	a,(SCC_slot_found)
	ld	b,a
	ret


;===========================================================
; --- scc_test_slot
; Slot to test is in page 2. -> A = SCC_RANK_* of that slot. Changes all.
; Leaves an SCC+ in SCC+ mode (registers at 0xB800).
;===========================================================
scc_test_slot:
	ld	hl,0x9000
	ld	b,(hl)			; save contents of address 9000h
	ld	(hl),0x3f			; activate SCC (if present)
	ld	h,0x9c			; address of SCC-register mirrors
	ld	de,0x9800			; 9800h = address of SCC-registers
.mirrorLoop:				; loop over 128 registers: 98xxh must mirror on 9Cxxh
	ld	a,(de)
	ld	c,a				; save contents of address 98xxh
	ld	a,(hl)			; read byte from address 9cxxh
	cpl					; and invert it
	ld	(de),a			; write inverted byte to 98xxh
	cp	(hl)				; same value on 9cxxh ?
	ld	a,c
	ld	(de),a			; restore value on 98xxh
	jr	nz,.noScc			; unequal -> no SCC in this slot
	inc	hl
	inc	de				; next test-addresses
	bit	7,l				; 128 adresses (registers) tested ?
	jr	z,.mirrorLoop
	ld	a,b
	ld	(0x9000),a			; restore value on 9000h

	;--- SCC+ test: wave RAM at 0xB800 must be writable in SCC+ mode
	ld	a,0x80
	ld	(0xb000),a			; Map SCC-I registers into page 3
	ld	a,0x20
	ld	(0xbffe),a			; SCC+ mode
	ld	hl,0xb800
	ld	a,(hl)
	inc	a
	ld	(hl),a
	cp	(hl)
	ld	a,SCC_RANK_SCC
	ret	nz				; not writable -> plain SCC

IFDEF TTVOICE
	;--- SCCVoice test (guide §7.1)
	ld	a,ADPCM_CTRL_FLUSH|ADPCM_CTRL_STOP
	ld	(SCCV_PLUS_CTRL),a		; start with an empty, stopped FIFO
	ld	hl,SCCV_PLUS_DATA
	ld	c,(hl)			; baseline ADPCM_LEVEL (don't assume 0)
	ld	b,SCCV_DETECT_LEN
.pushLoop:					; push the test bytes into the FIFO (B = bytes left)
	ld	(hl),b
	djnz	.pushLoop
	ld	a,(hl)			; re-read ADPCM_LEVEL
	sub	c				; A = observed FIFO level increase
	ld	c,a
	ld	a,ADPCM_CTRL_FLUSH|ADPCM_CTRL_STOP
	ld	(SCCV_PLUS_CTRL),a		; leave the voice stopped and empty
	ld	a,c
	cp	SCCV_DETECT_LEN
	ld	a,SCC_RANK_VOICE
	ret	z				; exactly +5 -> SCCVoice
ENDIF
	ld	a,SCC_RANK_PLUS
	ret

.noScc:					; no SCC: restore 9000h and report none
	ld	a,b
	ld	(0x9000),a			; restore value on 9000h
	xor	a				; SCC_RANK_NONE
	ret


;===========================================================
; --- scc_exit
; Before exit to DOS: silence the SCC and put an SCC+ back in SCC mode,
; so a restart of TT detects it again (the SCC mirror test needs SCC
; mode). TTVOICE: also stops and flushes the voice. Changes all.
; Leaves the SCC slot in page 2: the caller restores page 2.
;===========================================================
scc_exit:
	ld	a,(SCC_slot)
	cp	255
	ret	z				; no SCC -> nothing to do
	ld	h,0x80
	call	enaslt			; SCC slot in page 2
	ld	a,(SCC_type)
	and	a
	jr	z,.sccMode
IFDEF TTVOICE
	ld	a,ADPCM_CTRL_FLUSH|ADPCM_CTRL_STOP
	ld	(SCCV_PLUS_CTRL),a		; stop and empty the voice
ENDIF
	xor	a
	ld	(0xb8af),a			; SCC+ mixer: all channels off
	ld	(0xbffe),a			; SCC+ -> SCC mode
.sccMode:					; SCC mode: silence the SCC
	ld	a,0x3f
	ld	(0x9000),a			; SCC registers on 9800h
	xor	a
	ld	(0x988f),a			; SCC mixer: all channels off
	ret
