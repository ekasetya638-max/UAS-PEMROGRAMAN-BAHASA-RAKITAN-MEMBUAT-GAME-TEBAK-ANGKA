; ============================================================
;  GAME TEBAK ANGKA – Assembly x86 (emu8086 Ready)
;  Versi Final – Bersih, Siap Compile
; ============================================================
.MODEL SMALL
.STACK 200h

.DATA
; ===== STRING / TEKS =========================================
s_banner   DB "+==============================================+",13,10
           DB "|  *** GAME TEBAK ANGKA - Assembly x86 ***    |",13,10
           DB "|       Simulator emu8086 Edition              |",13,10
           DB "+==============================================+",13,10,"$"

s_menu     DB 13,10,"+--- PILIH LEVEL ---+",13,10
           DB "| [1] MUDAH  1-50   |",13,10
           DB "| [2] SEDANG 1-100  |",13,10
           DB "| [3] SUSAH  1-200  |",13,10
           DB "+-------------------+",13,10
           DB "Pilih (1/2/3): ","$"

s_prompt   DB 13,10,"Tebakan kamu: ","$"
s_lagi     DB 13,10,"Main lagi? (Y/T): ","$"
s_besar    DB 13,10,"  >> Terlalu BESAR!",13,10,"$"
s_kecil    DB 13,10,"  >> Terlalu KECIL!",13,10,"$"
s_panas    DB "     [PETUNJUK: PANAS!! Hampir kena!]",13,10,"$"
s_hangat   DB "     [PETUNJUK: Hangat, terus cari!]",13,10,"$"
s_dingin   DB "     [PETUNJUK: Dingin... jauh banget]",13,10,"$"
s_menang   DB 13,10,"  *** YEAY! BENAR!!! ***",13,10,"$"
s_kalah    DB 13,10,"  *** GAME OVER - Nyawa habis ***",13,10,"$"
s_jwb      DB "  Jawabannya: ","$"
s_nyawa    DB 13,10,"  Nyawa  : ","$"
s_try      DB "  Tebakan: ","$"
s_skor     DB "  Skor   : ","$"
s_hscore   DB "  HiScore: ","$"
s_newhs    DB "  *** HIGH SCORE BARU! ***",13,10,"$"
s_bonus    DB "  +Bonus : ","$"
s_div      DB "  --------------------------------",13,10,"$"
s_crlf     DB 13,10,"$"
s_poin     DB " poin",13,10,"$"
s_invalid  DB 13,10,"  [!] Angka tidak valid!",13,10,"$"
s_heart    DB "(*) ","$"

; ===== VARIABEL ===============================================
v_rahasia  DW 0
v_batas    DW 50
v_nyawa    DW 5
v_nyawa0   DW 5
v_coba     DW 0
v_skor     DW 0
v_hs       DW 0
v_selisih  DW 0
v_seed     DW 0ABCDh

; ===== BUFFER INPUT ===========================================
buf_in     DB 6, 0, "      "    ; buffer DOS: max 5 digit + Enter

; ===== VARIABEL SEMENTARA =====================================
v_bonus    DW 0

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    ; Init seed dari timer BIOS
    MOV AH, 0
    INT 1Ah
    ADD DX, CX
    MOV v_seed, DX

; ===========================================================
;  MENU UTAMA
; ===========================================================
MENU:
    CALL CLS

    LEA DX, s_banner
    CALL PUTS

    ; Tampilkan skor & hs
    LEA DX, s_skor
    CALL PUTS
    MOV AX, v_skor
    CALL PUTN
    LEA DX, s_poin
    CALL PUTS

    LEA DX, s_hscore
    CALL PUTS
    MOV AX, v_hs
    CALL PUTN
    LEA DX, s_poin
    CALL PUTS

    ; Tampilkan menu level
    LEA DX, s_menu
    CALL PUTS

    ; Baca pilihan
    MOV AH, 1
    INT 21h

    CMP AL, '1'
    JE  LV1
    CMP AL, '2'
    JE  LV2
    CMP AL, '3'
    JE  LV3
    JMP MENU

LV1: MOV v_batas, 50
     MOV v_nyawa, 7
     JMP RONDE

LV2: MOV v_batas, 100
     MOV v_nyawa, 5
     JMP RONDE

LV3: MOV v_batas, 200
     MOV v_nyawa, 3

; ===========================================================
;  RONDE – setup ronde baru
; ===========================================================
RONDE:
    MOV v_coba, 0
    MOV AX, v_nyawa
    MOV v_nyawa0, AX

    CALL RNG
    MOV v_rahasia, AX   ; simpan angka rahasia

; ===========================================================
;  LOOP TEBAK
; ===========================================================
TEBAK:
    ; --- status panel ---
    LEA DX, s_div
    CALL PUTS

    ; Cetak nyawa dengan simbol
    LEA DX, s_nyawa
    CALL PUTS
    MOV CX, v_nyawa
    JCXZ SKIP_HATI
HATI_LOOP:
    LEA DX, s_heart
    CALL PUTS
    LOOP HATI_LOOP
SKIP_HATI:
    LEA DX, s_crlf
    CALL PUTS

    ; Cetak nomor percobaan
    LEA DX, s_try
    CALL PUTS
    MOV AX, v_coba
    INC AX
    CALL PUTN
    LEA DX, s_crlf
    CALL PUTS

    LEA DX, s_div
    CALL PUTS

    ; --- input tebakan ---
    LEA DX, s_prompt
    CALL PUTS

    ; Gunakan fungsi input string DOS (INT 21h AH=0Ah)
    ; lalu parse sendiri
    LEA DX, buf_in
    MOV AH, 0Ah
    INT 21h

    ; parse buf_in → AX
    CALL PARSE_BUF
    CMP AX, 0FFFFh
    JE  INVALID_INPUT

    INC v_coba

    CMP AX, v_rahasia
    JE  BENAR
    JA  TERLALU_BESAR
    JB  TERLALU_KECIL

INVALID_INPUT:
    LEA DX, s_invalid
    CALL PUTS
    JMP TEBAK

TERLALU_BESAR:
    LEA DX, s_besar
    CALL PUTS
    ; selisih = input - rahasia
    SUB AX, v_rahasia
    MOV v_selisih, AX
    CALL HINT
    DEC v_nyawa
    CMP v_nyawa, 0
    JE  MATI
    JMP TEBAK

TERLALU_KECIL:
    LEA DX, s_kecil
    CALL PUTS
    ; selisih = rahasia - input
    MOV BX, v_rahasia
    SUB BX, AX
    MOV v_selisih, BX
    CALL HINT
    DEC v_nyawa
    CMP v_nyawa, 0
    JE  MATI
    JMP TEBAK

; ===========================================================
;  BENAR
; ===========================================================
BENAR:
    LEA DX, s_menang
    CALL PUTS

    ; Hitung bonus
    ; bonus = nyawa*10 + max(5, 20 - percobaan*2)
    MOV AX, v_nyawa
    MOV BX, 10
    MUL BX
    MOV v_bonus, AX     ; bonus bagian nyawa

    MOV AX, v_coba
    MOV BX, 2
    MUL BX              ; AX = coba*2
    MOV BX, 20
    CMP BX, AX
    JA  SPEED_OK
    MOV AX, 5
    JMP ADD_SPEED
SPEED_OK:
    SUB BX, AX
    MOV AX, BX
ADD_SPEED:
    ADD v_bonus, AX

    ; tambah ke skor
    MOV AX, v_bonus
    ADD v_skor, AX

    ; tampilkan ringkasan
    LEA DX, s_bonus
    CALL PUTS
    MOV AX, v_bonus
    CALL PUTN
    LEA DX, s_poin
    CALL PUTS

    LEA DX, s_skor
    CALL PUTS
    MOV AX, v_skor
    CALL PUTN
    LEA DX, s_poin
    CALL PUTS

    ; cek high score
    MOV AX, v_skor
    CMP AX, v_hs
    JLE NO_HS
    MOV v_hs, AX
    LEA DX, s_newhs
    CALL PUTS
NO_HS:
    LEA DX, s_hscore
    CALL PUTS
    MOV AX, v_hs
    CALL PUTN
    LEA DX, s_poin
    CALL PUTS

    JMP LAGI

; ===========================================================
;  MATI – game over
; ===========================================================
MATI:
    LEA DX, s_kalah
    CALL PUTS
    LEA DX, s_jwb
    CALL PUTS
    MOV AX, v_rahasia
    CALL PUTN
    LEA DX, s_crlf
    CALL PUTS

    LEA DX, s_skor
    CALL PUTS
    MOV AX, v_skor
    CALL PUTN
    LEA DX, s_poin
    CALL PUTS

; ===========================================================
;  LAGI – tanya main lagi
; ===========================================================
LAGI:
    LEA DX, s_lagi
    CALL PUTS
    MOV AH, 1
    INT 21h

    CMP AL, 'Y'
    JE  MENU
    CMP AL, 'y'
    JE  MENU

    ; keluar
    MOV AH, 4Ch
    MOV AL, 0
    INT 21h

MAIN ENDP

; ===========================================================
;  PROC RNG  –  Random Number Generator (LCG)
;  Output: AX = angka acak 1..v_batas
; ===========================================================
RNG PROC
    PUSH BX
    PUSH DX
    MOV  AX, v_seed
    MOV  BX, 25173
    MUL  BX             ; DX:AX = seed * 25173
    ADD  AX, 13849
    MOV  v_seed, AX     ; update seed

    XOR  DX, DX
    DIV  v_batas         ; DX = AX mod batas
    MOV  AX, DX
    INC  AX             ; 1-based
    POP  DX
    POP  BX
    RET
RNG ENDP

; ===========================================================
;  PROC HINT  –  Petunjuk suhu berdasarkan v_selisih
; ===========================================================
HINT PROC
    PUSH AX
    MOV  AX, v_selisih
    CMP  AX, 5
    JLE  H_PANAS
    CMP  AX, 15
    JLE  H_HANGAT
    LEA  DX, s_dingin
    CALL PUTS
    JMP  H_END
H_HANGAT:
    LEA  DX, s_hangat
    CALL PUTS
    JMP  H_END
H_PANAS:
    LEA  DX, s_panas
    CALL PUTS
H_END:
    POP  AX
    RET
HINT ENDP

; ===========================================================
;  PROC PARSE_BUF  –  Parse input dari buffer DOS
;  buf_in: DB max_len, actual_len, chars...
;  Output: AX = nilai integer, atau 0FFFFh jika tidak valid
; ===========================================================
PARSE_BUF PROC
    PUSH BX
    PUSH CX
    PUSH SI

    MOV  SI, OFFSET buf_in + 1  ; SI → actual_len byte
    MOV  CL, [SI]               ; CL = jumlah karakter yang dibaca
    MOV  CH, 0
    CMP  CX, 0
    JE   PB_ERR                 ; kosong → error

    INC  SI                     ; SI → karakter pertama
    XOR  AX, AX                 ; AX = akumulator nilai

PB_LOOP:
    MOV  BL, [SI]               ; BL = karakter
    CMP  BL, '0'
    JB   PB_ERR
    CMP  BL, '9'
    JA   PB_ERR

    ; AX = AX * 10 + (BL - '0')
    PUSH BX
    MOV  BX, 10
    MUL  BX                     ; DX:AX = AX*10
    POP  BX
    SUB  BL, '0'
    ADD  AL, BL                 ; tambah digit (nilai max 200, aman di AL)
    ADC  AH, 0                  ; propagate carry ke AH

    INC  SI
    LOOP PB_LOOP

    JMP  PB_DONE

PB_ERR:
    MOV  AX, 0FFFFh

PB_DONE:
    POP  SI
    POP  CX
    POP  BX
    RET
PARSE_BUF ENDP

; ===========================================================
;  PROC PUTS  –  cetak string '$'-terminated
;  Input: DX = offset string
; ===========================================================
PUTS PROC
    PUSH AX
    MOV  AH, 09h
    INT  21h
    POP  AX
    RET
PUTS ENDP

; ===========================================================
;  PROC PUTN  –  cetak bilangan unsigned 16-bit
;  Input: AX = nilai
; ===========================================================
PUTN PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    XOR  CX, CX
    MOV  BX, 10

    CMP  AX, 0
    JNE  PN_EXT
    MOV  DL, '0'
    MOV  AH, 2
    INT  21h
    JMP  PN_END

PN_EXT:
    XOR  DX, DX
    DIV  BX         ; DX = digit, AX = quotient
    PUSH DX
    INC  CX
    CMP  AX, 0
    JNE  PN_EXT

PN_PRT:
    POP  DX
    ADD  DL, '0'
    MOV  AH, 2
    INT  21h
    LOOP PN_PRT

PN_END:
    POP  DX
    POP  CX
    POP  BX
    POP  AX
    RET
PUTN ENDP

; ===========================================================
;  PROC CLS  –  bersihkan layar
; ===========================================================
CLS PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    MOV  AH, 06h
    MOV  AL, 0
    MOV  BH, 07h
    XOR  CX, CX
    MOV  DX, 184Fh
    INT  10h
    MOV  AH, 2
    MOV  BH, 0
    XOR  DX, DX
    INT  10h
    POP  DX
    POP  CX
    POP  BX
    POP  AX
    RET
CLS ENDP

END MAIN
