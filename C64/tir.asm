; =============================================
; Tirs, viseur et vues du plateau
; =============================================

!ifdef TEST_RAPIDE {
DELAI_TOUR  = 2
} else {
DELAI_TOUR  = 60            ; trames d'attente après un tir à l'eau
}

; Efface les tirs et remet les compteurs des deux camps au départ.
prepare_partie:
    lda #0
    sta ia_dernier
    ldx #100
prepare_tirs:
    sta TIRS_J-1,x
    sta TIRS_O-1,x
    dex
    bne prepare_tirs
    ldx #TAILLE_CONNU
prepare_connu:
    sta connu-1,x
    dex
    bne prepare_connu
    ldx #NB_BATEAUX-1
prepare_bateau:
    lda tailles,x
    sta bat_reste+CAMP_JOUEUR,x
    sta bat_reste+CAMP_ORDI,x
    dex
    bpl prepare_bateau
    lda #17
    sta total+CAMP_JOUEUR
    sta total+CAMP_ORDI
    lda #4                  ; viseur au centre
    sta pos_x
    sta pos_y
    rts

; Tire sur la case d'index Y du camp choisi par choisit_camp.
; Rend TIR_REFUSE, TIR_EAU, TIR_TOUCHE ou TIR_COULE dans A.
tire:
    lda (TIRS),y
    bne tire_refuse
    lda (GRILLE),y
    bne tire_touche
    lda #1
    sta (TIRS),y
    lda #TIR_EAU
    rts
tire_touche:
    sec
    sbc #1
    sta tir_num
    lda #2
    sta (TIRS),y
    ldx camp
    dec total,x
    txa
    clc
    adc tir_num
    tax
    dec bat_reste,x
    beq tire_coule
    lda #TIR_TOUCHE
    rts
tire_coule:
    lda #TIR_COULE
    rts
tire_refuse:
    lda #TIR_REFUSE
    rts

; ---------------------------------------------
; Tour du joueur : rend la main après un tir à l'eau
; ou quand toute la flotte adverse est coulée.
; ---------------------------------------------
tour_joueur:
    lda #0
    sta NB_TOUCHES          ; oublie les touches frappées pendant l'attente
    jsr montre_tirs
    jsr msg_invite
vise:
    jsr viseur_montre
vise_attend:
    jsr attend_action
    cmp #ACT_VALIDE
    beq vise_tire
    cmp #ACT_HASARD
    beq vise_attend
    jsr action_vue
    bcs vise_flotte
    cmp #ACT_HORIZ
    bcs vise_attend
    jsr applique_action
    jsr borne_viseur
    jmp vise

vise_flotte:
    jsr regarde_flotte
    jsr montre_tirs
    jsr msg_invite
    jmp vise

vise_tire:
    lda #CAMP_ORDI
    jsr choisit_camp
    jsr index_viseur
    jsr tire_adverse
    cmp #TIR_REFUSE
    beq vise_refuse
    pha
    jsr montre_tirs
    pla
    cmp #TIR_EAU
    beq vise_eau
    cmp #TIR_COULE
    beq vise_coule
    lda #SON_TOUCHE
    jsr joue_son
    lda #T_TOUCHE
    jsr affiche_texte
    jmp vise

vise_refuse:
    lda #SON_REFUS
    jsr joue_son
    lda #T_DEJA
    jsr affiche_texte
    jmp vise_attend

vise_coule:
    lda #SON_COULE
    jsr joue_son
    ldx tir_num
    lda msg_coule,x
    jsr affiche_texte
    lda total+CAMP_ORDI
    beq vise_fin
    jmp vise

vise_eau:
    lda #SON_EAU
    jsr joue_son
    ldy #TEXTE_EAU
    jsr texte_mode
    jsr affiche_texte
    ldy #DELAI_TOUR
    jmp pause
vise_fin:
    rts

; Attend Y trames.
pause:
    jsr attend_trame
    dey
    bne pause
    rts

; Rend dans Y l'index de la case visée : pos_y * 10 + pos_x.
index_viseur:
    ldx pos_y
    lda dizaines,x
    clc
    adc pos_x
    tay
    rts

; ---------------------------------------------
; Vues
; ---------------------------------------------

; Carry à 1 si l'action A demande de changer de vue. Conserve A.
action_vue:
    cmp #ACT_TOURNE
    beq vue_oui
    cmp #ACT_HORIZ
    bcc vue_non
    ldx valeur              ; feu tenu : seul le premier geste compte
    bne vue_non
vue_oui:
    sec
    rts
vue_non:
    clc
    rts

; Montre la flotte du joueur jusqu'au prochain changement de vue.
regarde_flotte:
    lda #CAMP_JOUEUR
    ldx #1
    jsr montre_camp
    lda #T_MA_FLOTTE
    jsr affiche_texte
regarde_attend:
    jsr attend_action
    jsr action_vue
    bcc regarde_attend
    rts

montre_tirs:
    lda #CAMP_ORDI
    ldx #0
; Dessine le camp A. X = 0 : seulement les bateaux coulés.
; Un bateau coulé est dessiné en entier, en jaune.
montre_camp:
    stx montre_tout
    jsr choisit_camp
    jsr attend_trame
    jsr viseur_cache
    jsr efface_plateau
    lda #0
    sta des_num
camp_bateau:
    lda camp
    clc
    adc des_num
    tax
    lda #C_JAUNE
    ldy bat_reste,x
    beq camp_dessine
    ldy montre_tout
    beq camp_suivant
    lda #C_GRIS_CLAIR
camp_dessine:
    sta des_coul
    lda bat_x,x
    sta des_x
    lda bat_y,x
    sta des_y
    lda bat_dir,x
    sta des_dir
    jsr dessine_bateau
camp_suivant:
    inc des_num
    lda des_num
    cmp #NB_BATEAUX
    bne camp_bateau

; Marque les tirs, sauf sur les bateaux coulés.
    lda #0
    sta index
    sta des_y
marque_ligne:
    ldx des_y
    lda case_lo,x
    sta DST
    sta COUL
    lda case_hi,x
    sta DST+1
    clc
    adc #>(COLOR-SCREEN)
    sta COUL+1
    lda #0
    sta des_x
marque_case:
    ldy index
    lda (TIRS),y
    beq marque_suivant
    cmp #1
    beq marque_eau
    lda (GRILLE),y
    clc
    adc camp
    tax
    lda bat_reste-1,x
    beq marque_suivant
    ldx #C_JAUNE
    lda #CAR_TOUCHE
    bne marque_ecrit        ; toujours pris
marque_eau:
    ldx #C_CYAN
    lda #CAR_EAU
marque_ecrit:
    pha
    lda des_x
    asl
    tay
    pla
    sta (DST),y
    txa
    sta (COUL),y
marque_suivant:
    inc index
    inc des_x
    lda des_x
    cmp #10
    bne marque_case
    inc des_y
    lda des_y
    cmp #10
    bne marque_ligne
    rts

; ---------------------------------------------
; Viseur : sprite 0, blanc, centré sur la case
; ---------------------------------------------
regle_sprite:
    ldx #62
sprite_octet:
    lda viseur_image,x
    sta SPRITE,x
    dex
    bpl sprite_octet
    lda #0
    sta SPR_ACTIFS
    sta SPR_X_HAUT
    sta SPR_DOUBLE_X
    sta SPR_DOUBLE_Y
    sta SPR_MULTI
    sta SPR_PRIORITE        ; devant les caractères
    lda #C_BLANC
    sta SPR0_COUL
    lda #SPRITE/64
    sta PTR_SPRITE0
    rts

viseur_montre:
    lda pos_x               ; X = 40 + 16 * colonne
    asl
    asl
    asl
    asl
    clc
    adc #40
    sta viseur_x
    lda pos_y               ; Y = 76 + 16 * ligne
    asl
    asl
    asl
    asl
    clc
    adc #76
    sta viseur_y_vic
    lda #1
    sta viseur_actif
    rts

viseur_cache:
    lda #0
    sta viseur_actif
    rts

viseur_image:
    !byte %00000000, %00000000, %00000000
    !byte %00000000, %00000000, %00000000
    !byte %00000000, %00000000, %00000000
    !byte %00000111, %11000011, %11100000
    !byte %00000111, %11000011, %11100000
    !byte %00000110, %00000000, %01100000
    !byte %00000110, %00000000, %01100000
    !byte %00000110, %00000000, %01100000
    !byte %00000000, %00000000, %00000000
    !byte %00000000, %00000000, %00000000
    !byte %00000000, %00000000, %00000000
    !byte %00000000, %00000000, %00000000
    !byte %00000110, %00000000, %01100000
    !byte %00000110, %00000000, %01100000
    !byte %00000110, %00000000, %01100000
    !byte %00000111, %11000011, %11100000
    !byte %00000111, %11000011, %11100000
    !byte %00000000, %00000000, %00000000
    !byte %00000000, %00000000, %00000000
    !byte %00000000, %00000000, %00000000
    !byte %00000000, %00000000, %00000000

borne_viseur:
    ldx #9
    cpx pos_x
    bcs viseur_y
    stx pos_x
viseur_y:
    cpx pos_y
    bcs viseur_fin
    stx pos_y
viseur_fin:
    rts

; ---------------------------------------------
; Messages
; ---------------------------------------------
msg_invite:
    lda #T_A_VOUS
    jmp affiche_texte

msg_coule:
    !byte T_COULE_PA, T_COULE_CR, T_COULE_SM, T_COULE_SM, T_COULE_TO
