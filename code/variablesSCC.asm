MIN_SONG_SEGSIZE	equ 6			; minimal segment size of a song.
MAX_SONG_SEGSIZE	equ 32		; maximum segment size of a song
SONG_PATLNSIZE	equ (4*8);(5*8)+2		; size of a pattern line
SONG_PATSIZE	equ ((SONG_PATLNSIZE)*64);+1	; patternsize in RAM
SONG_PATINSEG	equ (16*1024)/SONG_PATSIZE; the number of patterns in a segment
SONG_PATINSONG	equ (8*1024)/SONG_PATSIZE; number of pats that fit IN song data
;SONG_MAXPAT		equ (SONG_PATINSEG*(SONG_SEGSIZE-2))+SONG_PATINSONG; Max number of pattterns in memory
SONG_SEQSIZE	equ 200;128			; size of the order list
INSTRUMENT_LEN	equ 32		; max lines of data for macro
INSTRUMENT_SIZE	equ (INSTRUMENT_LEN*4)+3		; size of 1 instrument macro
MAX_WAVEFORM	equ 32
MAX_DRUMS		equ 20				; max number of drum macros

IFDEF TTVOICE
MAX_SAMPLES		equ 32

;===========================================================
; --- SCCVoice sample record (guide section 8.2)
;
; 16 bytes per sample, at the start of ROM bank sample_base_bank
; (read from the cartridge, see code/sound/sccvoice.asm). Offsets are
; 16-bit, counted from the first record; little-endian.
;   0     NOTE_OFFSET (signed)   1-2  START   3-4  END (exclusive)
;   5-6   REPEAT_START (= END: no loop)
;   7     REPEAT_STEP   8  REPEAT_PRED_L   9  REPEAT_PRED_H
;   10    FORMAT = ADPCM_CTRL bits (0x00 ADPCM, 0x20 RAW8, 0x80 RAW4)
;   11-15 unused (0)
; sample_names: MAX_SAMPLES x 8 bytes, space padded (display only).
;===========================================================
SCCV_REC_SIZE		equ 16
SCCV_REC_NOTEOFFSET	equ 0		; 1 byte, signed
SCCV_REC_START		equ 1		; 2 bytes
SCCV_REC_END		equ 3		; 2 bytes, exclusive
SCCV_REC_REPSTART		equ 5		; 2 bytes, = END: no loop
SCCV_REC_REPSTEP		equ 7		; 1 byte
SCCV_REC_REPPREDL		equ 8		; 1 byte
SCCV_REC_REPPREDH		equ 9		; 1 byte
SCCV_REC_FORMAT		equ 10	; 1 byte, ADPCM_CTRL format bits

; --- ADPCM sample data blocks. The reserved sample window (page 2,
; set_samplepage, 16KB) currently holds SCCV_NUM_BLOCKS = 2 blocks of
; SCCV_BLOCK_SIZE = 8KB each, back-to-back -- matching the SCC
; mapper's native page granularity (see the guide, section 6.1).
; With only 2 blocks reserved, both fit in the single already-paged
; 16KB window: block 0 sits at SCCV_BLOCK_BASE, block 1 immediately
; after it at +SCCV_BLOCK_SIZE. There is no per-block mapper-segment
; switch to do yet -- see sccv_block_address in disk.asm. If more
; blocks are ever reserved (beyond this one 16KB segment), that
; routine is the one place that needs to grow into real segment
; switching via mapper.asm.
SCCV_BLOCK_BASE		equ 0x8000
sample_table		equ 0x8000	; 32 x 16-byte sample records (SCCV_REC_* offsets)
SCCV_BLOCK_SIZE		equ 0x2000
SCCV_NUM_BLOCKS		equ 2


ADPCM_CTRL_START	equ 0x01
ADPCM_CTRL_STOP		equ 0x02
ADPCM_CTRL_HOLD		equ 0x10		; on an underrun: hold the last value (1) or go silent (0), guide 3.1
ADPCM_CTRL_RAW8MODE	equ 0x20
ADPCM_CTRL_FLUSH	equ 0x40
ADPCM_CTRL_RAW4MODE	equ 0x80
ADPCM_CTRL_FORMAT	equ ADPCM_CTRL_RAW8MODE|ADPCM_CTRL_RAW4MODE	; data format bits
ENDIF




PATTERN_WIN	equ 0			; pattern edit window

_PNT		equ	0x2000		; pnt
_CNT		equ	0x2a00		; cnt


	; --- Song Variables
	;
	;
	map 0x8000
	
; --- global track info
song_name				#32
song_by				#32
song_version			#1
song_order_loop			#1
song_order_len			#1
song_order				#SONG_SEQSIZE
song_order_pos_old		#1
song_order_pos			#1
song_order_offset			#1
song_order_update			#1
	


; track column ????
song_octave			#1
song_step			#1
song_add			#1
;song_inc_mode:		#1
song_speed			#1

;Instrument/Macro:	
song_active_instrument	#1	; -> 	instrument in instrument selection
					;	and is added to the note
song_cur_instrument	#1
song_instrument_offset	#1
song_empty_string		#16
song_instrument_list	#16*31
instrument_offset		#1	; for use in menu.
instrument_macro_offset	#1	; for use in macro		
instrument_len		#1	
instrument_waveform	#1
instrument_loop		#1
instrument_types		#32
instrument_macros		#(INSTRUMENT_SIZE)*32
;psg_sample_line:	
instrument_line:		#1
;waveform_datasize:	#1	;# of waveforms (16,32,48 or 64 waveforms)


; 2nd part contains MOAM waveforms


; --- edit modes
editmode:		#1	; 0=pattern,1=psg samp,2= ornaments, 3=scc samples, 4=scc waves, 5=file load, 6=file save
editsubmode:	#1	; specific areas in the edit modes.

;--- cursor
cursor_type:	#1	; large or small cursor
cursor_input:	#1	; type of input
cursor_column:	#1	; column# we are in (to caclulate the data adress to write. en next pos

cursor_y:	#1
cursor_x:	#1
cursor_buffer:	#3

cursor_sp:	#2
cursor_stack:	#4*6	; room for 6 stacks?


;tmp_cursor_type:	#1	; large or small cursor
;tmp_cursor_input:	#1	; type of input
;tmp_cursor_column:	#1	; column# we are in (to caclulate the data adress to write. en next pos

;tmp_cursor_y:	#1
;tmp_cursor_x:	#1
;tmp_editsubmode:	#1

; DONT PLACE DATA BEYOND THIS ALL fREE SPACE ISFOR cursor stack

_SONGDATA_END:	#0





	; --- Global Variables
	;
	;
	map 0xc000
	
; MSX-DOS2 memory mapper function jump table	
ALL_SEG:		#3
FRE_SEG:		#3
RD_SEG:		#3
WR_SEG:		#3
CAL_SEG:		#3
CALLS:		#3
PUT_PH:		#3
GET_PH:		#3
PUT_P0:		#3
GET_P0:		#3
PUT_P1:		#3
GET_P1:		#3
PUT_P2:		#3
GET_P2:		#3
PUT_P3:		#3

org_page:		#1
prim_slot:		#1
mapper_slot		#1
SCC_slot:		#1	;scc slot
SCC_slot_found:	#1	;scc slot where detection routine found SCC
SCC_type:		#1	;SCC type (0 = scc, 1= SCC+)
SCC_rank:		#1	;SCC_RANK_* of the found SCC (detection only)
IFDEF TTVOICE
SCC_voice_found:	#1	;1 = the found SCC is an SCCVoice
ENDIF
r800:			#1	; CPU mode

vsf:		#1	; vdp type for correct playback on 60hz
cnt:		#1	; tic timer for correct playback on 60hz
equalization_flag:	#1	; flag indicating if only instruments need to be processed.


_KEYJAZZ_LINE:	#4	;db	0,0,0,0
_KJ_PSG:		#4	;db	0,0,0,0
_KJ_PSG2:		#4	;db	0,0,0,0
_KJ_SCC:		#2	;db	0,0
_KJ_DRM1:		#4	;db	0,0
				;db	0,0
_KJ_DRM2:		#14	;db	0,0
				;db	0,0,0,0
				;db	0,0,0,0
				;db	0,0,0,0


;-- track
song_pattern		#1
song_pattern_offset	#1		; offset to draw
song_pattern_line		#1		; line to edit

IFDEF TTVOICE
;--- SCCVoice samples
sample_count		#1	; number of samples in the cartridge ROM (0 = none)
sample_total_blocks	#1	; number of sample banks in the cartridge ROM
sample_base_bank		#1	; ROM bank of sample block 0 (holds the records)
sample_current		#1	; Current sample number
;sample_enabled		#1	; Set if samples are loaded (this results in last 8 pages to be lost)
sample_end			#2	; pointer to free address space.
sample_names		#MAX_SAMPLES*8			; 32 x 8-byte space-padded names, display only
sample_step			#1
ENDIF


MainMixer:				#1
mainPSGvol:				#1
mainSCCvol:				#1
_REPLAY_START:			#0
;---------- REPLAYER VARS
;replay_key				#1			; key	to test for	stopping sound
;replay_line				#1			; local playing line to	sync visual	playback
;replay_speed			#1			; speed to replay	(get from song)
;replay_speed_subtimer		#1			; counter for finer speed
;replay_speed_timer		#1			; counter for speed
;replay_mode				#1			; Replayer status
;; mode 0  =	no sound output
;; mode 1  =	replay song	

;replay_patpointer			#2			; pointer to the data
;replay_patpage			#1			; the	current page
;replay_previous_note		#1			; previousnote played
;replay_mainvol			#1			; the	volume correction.

;replay_vib_table:			#2			; pointer to the vibrato table

;CHIP_Chan1				#CHIP_REC_SIZE
;CHIP_Chan2				#CHIP_REC_SIZE
;CHIP_Chan3				#CHIP_REC_SIZE
;CHIP_Chan4				#CHIP_REC_SIZE
;CHIP_Chan5				#CHIP_REC_SIZE
;CHIP_Chan6				#CHIP_REC_SIZE
;CHIP_Chan7				#CHIP_REC_SIZE
;CHIP_Chan8				#CHIP_REC_SIZE
;--- AY SPECIFIC
;AY_registers: 		#0
;AY_regToneA:		#2	; Tone A freq low	(8bit)
					; Tone A freq high (4bit)
;AY_regToneB:		#2	; Tone B freq low
					; Tone B freq high
;AY_regToneC:		#2	; Tone C freq low
					; Tone C freq high
;AY_regNOISE:		#1	; Noise freq (5bit)
;AY_regMIXER:		#1	;x3f	; Mixer control (1 = off, 0 =	on)
;AY_regVOLA:		#1	; Chan A volume
;AY_regVOLB:		#1	; Chan B volume
;AY_regVOLC:		#1	; Chan C volume
;AY_regEnv:		#1	; Volume Env Freq	low (8bit)	
;AY_regC:		#1	; Volume Env Freq	high (4bit)
;AY_regENVSHAPE:	#1	; Volume Env Shape (4bit)
;--- SCC SPECIFIC
;SCC_registers 
;SCC_regToneA	#2	; Tone A freq low	(8bit)
					; Tone A freq high (4bit)
;SCC_regToneB	#2	; Tone B freq low
					; Tone B freq high
;SCC_regToneC	#2	; Tone C freq low
					; Tone C freq high
;SCC_regToneD	#2	; Tone D freq low
					; Tone D freq high
;SCC_regToneE	#2	; Tone E freq low
					; Tone E freq high
;SCC_regVOLA		#1	; Chan A volume
;SCC_regVOLB		#1	; Chan B volume
;SCC_regVOLC		#1	; Chan C volume
;SCC_regVOLD		#1	; Chan D volume
;SCC_regVOLE		#1	; Chan E volume
;SCC_regMIXER	#1	; x3f	; Mixer control (1 = off, 0 =	on)

;AY_VOLUME_TABLE:	#256
;SCC_VOLUME_TABLE:	#256
;
;CHIP_ToneTable:		#CHIP_ToneTable_END-CHIP_ToneTable_START
;CHIP_Vibrato_sine:	#CHIP_Vibrato_sine_END-CHIP_Vibrato_sine_START
;CHIP_Vibrato_triangle:	#CHIP_Vibrato_triangle_END-CHIP_Vibrato_triangle_START
;CHIP_Vibrato_pulse:	#CHIP_Vibrato_pulse_END-CHIP_Vibrato_pulse_START
;
;_REPLAY_END:	#0



; key pressed
keyboardtype	#1
fkey:			#1
skey:			#1
keyjazz:		#1
keyjazz_chip:	#1

;-- Music module keyboard
music_key			#1
music_buf_key		#1
music_buf_key_old		#1
music_key_on		#1




; clipboard variables:
clipb_status:		#1	; 0 = nothing here,1= copy, 2=cut
clipb_column_start:	#1	; first column input type to copy
clipb_column_end:		#1	; ending input type
clipb_bytes:		#1	; screen char columns of selection
clipb_rows:			#1
;clipb_start:		#1	; start of the channel

clipb_src_address:	#2	; source address
clipb_dst_address:	#2	; destination address
clipb_clr_address:	#2	; address used for erasing selection
clipb_tmp_address:	#2	; address used for stransponation
clipb_tmp_bytes:		#2	; used for transponation
clipb_tmp_rows:		#2	; "


; selection variables
selection_y1:		#1
selection_x1:		#1
selection_type1:		#1
selection_column1:	#1
selection_y2:		#1
selection_x2:		#1
selection_type2:		#1
selection_column2:	#1
selection_status:		#1
copy_transparent:		#1

tmp_cur_instrument:	#1		; local copy of the current instrument.
						; be sure to copy this when switching songs.






; menu vars
menu_selection:	#1		; to keep track of the selection cursor
file_selection:	#1	


;current_song:	#1
;current_screen:	#1
;current_pnt:	#2
;current_cnt:	#2
current_mode:	#1
current_submode:	#1


;max_songs:		#1		; Number of possible simultanious songs in RAM
undo_page:		#1		; page for the undo
max_pattern:	#1		; Numer of patterns available
song_list:		#MAX_SONG_SEGSIZE	; All segments in list for song x
;song2_list:		#SONG_SEGSIZE
;song3_list:		#SONG_SEGSIZE
;song4_list:		#SONG_SEGSIZE

;scc_waves:		#32*16		; waves are stored in RAM

; --- Mouse vars
;mousey:		#1
;mousex:		#1
;mouse_pntoffset:	#2		; cnt offset written to
;mouse_oldpnt:	#1		; contains the original cnt value

; --- Colorbox function variables
cb_maskleft:	#1
cb_maskright:	#1
cb_fullbytes:	#1
cb_status:		#1

cursor_timer:	#1	; for blinking.


; --- Vars for track manager
tm_src_start:	#1	; start pattern of selection
tm_src_end:		#1
tm_src_chan:	#1	; source channel
tm_dst_start:	#1
tm_dst_end:		#1
tm_dst_chan:	#1	; dest channel
tm_pattern:		#1	; current pattern in window
tm_status:		#1	; status to keep track actions

; ----- Note display
_LABEL_NOTES:	#_LABEL_NOTES_END - _LABEL_NOTES_START
; ----- Key to note mapping 
_KEY_NOTE_TABLE:	#_KEY_NOTE_TABLE_END - _KEY_NOTE_TABLE_START



; general buffer
instrument_select_status:	#1
waveform_select_status:		#1
instrument_buffer:		#(INSTRUMENT_SIZE)
waveform_buffer:			#32
pat_buffer:				#SONG_PATSIZE+2	 ; full uncompressed pattern	
buffer:				#2048+64




THE_END:	#0