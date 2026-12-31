; =============================================
; Hasard : LFSR de 32 bits, période 2^32 - 1
; =============================================

; Mélange le moment de chaque action du joueur au générateur. Conserve tout.
seme_hasard:
        push af
        push hl
        ld a,r
        ld hl,alea
        xor (hl)
        ld (hl),a
        inc hl
        ld a,(horloge)
        xor (hl)
        ld (hl),a
        inc hl
        or (hl)
        inc hl
        or (hl)
        ld hl,alea
        or (hl)
        jr nz,.fin
        inc (hl)                ; zéro bloquerait le LFSR
.fin
        pop hl
        pop af
        ret

; Rend un octet au hasard dans A. Conserve BC, DE et HL.
octet_hasard:
        push bc
        push hl
        ld b,8
.pas
        ld hl,alea+3
        srl (hl)
        dec hl
        rr (hl)
        dec hl
        rr (hl)
        dec hl
        rr (hl)
        jr nc,.suite
        ld a,(alea+3)
        xor &A3
        ld (alea+3),a
.suite
        djnz .pas
        ld a,(alea)
        pop hl
        pop bc
        ret

; Rend un nombre de 0 à 9 dans A, sans favoriser de valeur.
hasard_10:
        call octet_hasard
        and 15
        cp 10
        jr nc,hasard_10
        ret
