; =============================================
; Hasard : LFSR de 32 bits, période 2^32 - 1
; =============================================

; Mélange le moment de chaque action du joueur au générateur.
; Conserve A.
seme_hasard:
    pha
    lda TIMER_LO
    eor VIC_RASTER
    eor alea
    sta alea
    lda TIMER_HI
    eor HORLOGE
    eor alea+1
    sta alea+1
    ora alea
    ora alea+2
    ora alea+3
    bne seme_fin
    inc alea                ; zéro bloquerait le LFSR
seme_fin:
    pla
    rts

; Rend un octet au hasard dans A. Conserve X et Y.
octet_hasard:
    txa
    pha
    ldx #8
lfsr_pas:
    lsr alea+3
    ror alea+2
    ror alea+1
    ror alea
    bcc lfsr_suite
    lda alea+3
    eor #$a3
    sta alea+3
lfsr_suite:
    dex
    bne lfsr_pas
    pla
    tax
    lda alea
    rts

; Rend un nombre de 0 à 9 dans A, sans favoriser de valeur.
hasard_10:
    jsr octet_hasard
    and #$0f
    cmp #10
    bcs hasard_10
    rts
