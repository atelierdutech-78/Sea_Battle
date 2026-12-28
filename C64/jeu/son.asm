; =============================================
; Son : voix 1 du SID
;
; attend_trame appelle son_trame une fois par trame.
; Un nouveau son remplace le son en cours.
; =============================================

regle_son:
    ldx #$18
    lda #0
son_vide:
    sta SID,x
    dex
    bpl son_vide
    lda #8                  ; onde carrée à 50 %
    sta SID_PULSE_HI
    lda #15
    sta SID_VOLUME
    rts

; Lance le son A. Conserve X et Y.
joue_son:
    sta son_num
    txa
    pha
    tya
    pha
    ldx son_num
    lda sons_lo,x
    sta SON
    lda sons_hi,x
    sta SON+1
    ldy #0
    sty SID_CTRL            ; coupe le son en cours
    lda (SON),y
    sta SID_AD
    iny
    lda (SON),y
    sta SID_SR
    sty son_actif
    sty son_reste           ; première étape à la prochaine trame
    lda #2
    jsr son_avance
    pla
    tay
    pla
    tax
    rts

; Avance le son d'une trame. Conserve A, X et Y.
son_trame:
    pha
    lda son_actif
    beq son_fin
    dec son_reste
    beq son_etape
    lda son_haut
    clc
    adc son_pente
    sta son_haut
    sta SID_FREQ_HI
son_fin:
    pla
    rts
son_etape:
    tya
    pha
    ldy #0
    lda (SON),y
    beq son_arret
    sta son_reste
    iny
    lda (SON),y
    sta SID_FREQ_LO
    iny
    lda (SON),y
    sta SID_FREQ_HI
    sta son_haut
    iny
    lda (SON),y
    sta SID_CTRL
    iny
    lda (SON),y
    sta son_pente
    lda #5
    jsr son_avance
    pla
    tay
    pla
    rts
son_arret:
    sta son_actif
    sta SID_CTRL
    pla
    tay
    pla
    rts

son_avance:
    clc
    adc SON
    sta SON
    bcc son_page
    inc SON+1
son_page:
    rts

sons_lo:
    !byte <son_pose, <son_refus, <son_eau, <son_touche, <son_coule, <son_gagne, <son_perdu
sons_hi:
    !byte >son_pose, >son_refus, >son_eau, >son_touche, >son_coule, >son_gagne, >son_perdu

; Chaque son : attaque/déclin, maintien/relâchement, puis des étapes :
; trames, fréquence (bas, haut), contrôle, pente par trame. 0 = fin.
; Contrôle : $11 triangle, $21 dents de scie, $41 carré, $81 bruit ;
; bit 0 à 0 = relâchement.
son_pose:                   ; deux notes brèves
    !byte $00, $a4
    !byte 3, 103, 17, $41, 0
    !byte 2, 103, 17, $40, 0
    !byte 5, 19, 26, $41, 0
    !byte 2, 19, 26, $40, 0
    !byte 0
son_refus:                  ; note grave
    !byte $00, $a4
    !byte 8, 39, 6, $21, 0
    !byte 6, 39, 6, $20, 0
    !byte 0
son_eau:                    ; bruit aigu qui descend
    !byte $24, $68
    !byte 18, 0, 70, $81, 253
    !byte 20, 0, 16, $80, 0
    !byte 0
son_touche:                 ; explosion
    !byte $00, $f9
    !byte 8, 0, 30, $81, 254
    !byte 30, 0, 12, $80, 0
    !byte 0
son_coule:                  ; explosion, puis chute
    !byte $00, $f9
    !byte 10, 0, 34, $81, 254
    !byte 14, 0, 10, $81, 0
    !byte 26, 0, 30, $21, 255
    !byte 20, 0, 4, $20, 0
    !byte 0
son_gagne:                  ; do mi sol do, sol do
    !byte $08, $a6
    !byte 7, 103, 17, $41, 0
    !byte 2, 103, 17, $40, 0
    !byte 7, 237, 21, $41, 0
    !byte 2, 237, 21, $40, 0
    !byte 7, 19, 26, $41, 0
    !byte 2, 19, 26, $40, 0
    !byte 12, 206, 34, $41, 0
    !byte 2, 206, 34, $40, 0
    !byte 7, 19, 26, $41, 0
    !byte 2, 19, 26, $40, 0
    !byte 24, 206, 34, $41, 0
    !byte 2, 206, 34, $40, 0
    !byte 16, 206, 34, $40, 0
    !byte 0
son_perdu:                  ; sol mi bémol do, plus grave
    !byte $08, $a6
    !byte 12, 10, 13, $41, 0
    !byte 2, 10, 13, $40, 0
    !byte 12, 89, 10, $41, 0
    !byte 2, 89, 10, $40, 0
    !byte 30, 179, 8, $41, 0
    !byte 2, 179, 8, $40, 0
    !byte 16, 179, 8, $40, 0
    !byte 0
