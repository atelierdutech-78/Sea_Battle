; =============================================
; Affichage du plateau, des bateaux et du message
; =============================================

PLATEAU     = 3*40+2        ; coin haut gauche du cadre

; Redessine le cadre vide : 21 lignes de 21 caractères.
efface_plateau:
    lda #<(ecran_codes+PLATEAU)
    sta SRC
    lda #>(ecran_codes+PLATEAU)
    sta SRC+1
    lda #<(SCREEN+PLATEAU)
    sta DST
    sta COUL
    lda #>(SCREEN+PLATEAU)
    sta DST+1
    lda #>(COLOR+PLATEAU)
    sta COUL+1
    ldx #21
efface_ligne:
    ldy #20
efface_case:
    lda (SRC),y
    sta (DST),y
    lda #C_BLEU_CLAIR
    sta (COUL),y
    dey
    bpl efface_case
    lda SRC
    clc
    adc #40
    sta SRC
    bcc efface_src
    inc SRC+1
efface_src:
    lda DST
    clc
    adc #40
    sta DST
    sta COUL
    bcc efface_dst
    inc DST+1
    inc COUL+1
efface_dst:
    dex
    bne efface_ligne
    rts

; Dessine les "compteur" premiers bateaux du joueur.
dessine_flotte:
    lda #C_GRIS_CLAIR
    sta des_coul
    ldx #0
flotte_un:
    cpx compteur
    beq flotte_fin
    stx des_num
    lda bat_x,x
    sta des_x
    lda bat_y,x
    sta des_y
    lda bat_dir,x
    sta des_dir
    jsr dessine_bateau
    ldx des_num
    inx
    bne flotte_un           ; toujours pris
flotte_fin:
    rts

; Dessine un bateau : des_num, des_x, des_y, des_dir, des_coul.
dessine_bateau:
    ldx des_y
    lda des_x
    asl
    clc
    adc case_lo,x
    sta DST
    sta COUL
    lda case_hi,x
    adc #0
    sta DST+1
    clc
    adc #>(COLOR-SCREEN)
    sta COUL+1

    ldx des_num
    lda tailles,x           ; 2n - 1 caractères
    asl
    sec
    sbc #1
    sta reste
    ldy #1
    lda formes_h,x
    ldx des_dir
    beq bateau_sens
    ldy #40
    ldx des_num
    lda formes_v,x
bateau_sens:
    sty pas
    tax
    ldy #0
bateau_car:
    lda formes,x
    sta (DST),y
    lda des_coul
    sta (COUL),y
    lda DST
    clc
    adc pas
    sta DST
    sta COUL
    bcc bateau_suite
    inc DST+1
    inc COUL+1
bateau_suite:
    inx
    dec reste
    bne bateau_car
    rts

; Affiche en ligne 24 le texte A (octet bas), X (octet haut),
; fini par 0, et complète avec des espaces.
affiche_msg:
    sta SRC
    stx SRC+1
    lda #3                  ; l'interruption le copiera dans le bord bas
    sta bord_sale
    ldy #0
msg_car:
    lda (SRC),y
    beq msg_vide
    and #$3f                ; PETSCII majuscule vers code écran
    sta SCREEN+24*40,y
    iny
    cpy #40
    bne msg_car
    rts
msg_vide:
    lda #32
msg_espace:
    sta SCREEN+24*40,y
    iny
    cpy #40
    bne msg_espace
    rts

; Adresse écran de la case (0, y) : colonne 3, ligne 4 + 2y
CASE0       = SCREEN+4*40+3
case_lo:
    !byte <(CASE0), <(CASE0+80), <(CASE0+160), <(CASE0+240), <(CASE0+320)
    !byte <(CASE0+400), <(CASE0+480), <(CASE0+560), <(CASE0+640), <(CASE0+720)
case_hi:
    !byte >(CASE0), >(CASE0+80), >(CASE0+160), >(CASE0+240), >(CASE0+320)
    !byte >(CASE0+400), >(CASE0+480), >(CASE0+560), >(CASE0+640), >(CASE0+720)

; Porte-avions, croiseur, sous-marin, sous-marin, torpilleur
tailles:
    !byte 5, 4, 3, 3, 2
formes_h:
    !byte 0, 18, 32, 32, 42
formes_v:
    !byte 9, 25, 37, 37, 45
formes:
    !byte 71,72,72,76,72,72,72,72,70
    !byte 94,96,96,99,96,96,96,96,92
    !byte 66,68,68,69,67,68,70
    !byte 82,86,86,89,84,86,92
    !byte 77,78,79,78,80
    !byte 100,101,103,101,104
    !byte 66,69,70
    !byte 82,89,92
