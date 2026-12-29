; =============================================
; Tour de l'ordinateur
;
; Pour choisir, il lit seulement "connu" : ses propres tirs et leurs
; résultats. Il ne lit jamais la flotte du joueur.
;
; Chaque case non jouée reçoit une note. Il tire au hasard parmi les
; cases qui ont la meilleure note :
;   1  chasse, (colonne + ligne) impair
;   2  chasse, (colonne + ligne) pair
;   3  poursuite, voisine d'une case touchée
;   4  poursuite, au bout de deux cases touchées alignées
;   5  comme 4, à côté de la dernière case touchée
; =============================================

!ifdef TEST_RAPIDE {
DELAI_VISE    = 2
DELAI_RESULTAT = 2
} else {
DELAI_VISE    = 40          ; trames : viseur montré avant le tir
DELAI_RESULTAT = 75
}

tour_ordi:
!ifdef TEST {
    inc test_tours
}
!ifdef ORDI_PASSE {
    rts
}
    lda pos_x               ; pos_x et pos_y servent aussi à l'ordinateur
    sta sauve_x
    lda pos_y
    sta sauve_y
    lda #CAMP_JOUEUR
    ldx #1
    jsr montre_camp
    ldy #TEXTE_VISE
    jsr texte_mode
    jsr affiche_texte

ordi_joue:
    jsr choisit_adverse
    jsr viseur_montre
    ldy #DELAI_VISE
    jsr pause
    jsr ia_tire
    lda #CAMP_JOUEUR
    ldx #1
    jsr montre_camp
    jsr viseur_montre       ; montre encore la case jouée
    ldx ia_resultat         ; TIR_EAU, TIR_TOUCHE, TIR_COULE
    lda ordi_sons-1,x
    jsr joue_son
    jsr ordi_message
    ldy #DELAI_RESULTAT
    jsr pause
    jsr confirme_tir
    lda ia_resultat
    cmp #TIR_EAU
    beq ordi_fin
    lda total+CAMP_JOUEUR
    bne ordi_joue
ordi_fin:
    lda sauve_x
    sta pos_x
    lda sauve_y
    sta pos_y
    rts

ordi_sons:
    !byte SON_EAU, SON_TOUCHE, SON_COULE

; Affiche la case jouée et le résultat, par exemple "D10 : TOUCHE !".
ordi_message:
    ldx ia_resultat
    cpx #TIR_COULE
    bne ordi_simple
    ldx tir_num
    lda msg_o_coule,x
    jmp ordi_affiche
ordi_simple:
    ldy #TEXTE_O_EAU
    cpx #TIR_EAU
    beq ordi_eau
    ldy #TEXTE_O_TOUCHE
ordi_eau:
    jsr texte_mode
ordi_affiche:
    jsr affiche_texte
    ldx pos_y               ; A = code écran 1
    inx
    stx SCREEN+24*40
    lda pos_x
    cmp #9
    beq ordi_dix
    clc
    adc #$31
    sta SCREEN+24*40+1
    rts
ordi_dix:
    lda #$31
    sta SCREEN+24*40+1
    lda #$30
    sta SCREEN+24*40+2
    rts

; ---------------------------------------------
; Choisit une case et la rend dans pos_x, pos_y.
; ---------------------------------------------
ia_choisit:
    lda #0
    sta ia_max
    sta ia_nb
    sta pos_y
ia_ligne:
    lda #0
    sta pos_x
    ldx pos_y
    lda douzaines,x
    sta ia_case
ia_colonne:
    ldx ia_case
    lda connu,x
    bne ia_suivante
    jsr ia_evalue
    cmp ia_max
    bcc ia_suivante
    beq ia_ajoute
    sta ia_max              ; meilleure note : la liste repart de zéro
    ldy #0
    sty ia_nb
ia_ajoute:
    ldy ia_nb
    lda ia_case
    sta candidats,y
    inc ia_nb
ia_suivante:
    inc ia_case
    inc pos_x
    lda pos_x
    cmp #10
    bne ia_colonne
    inc pos_y
    lda pos_y
    cmp #10
    bne ia_ligne

ia_rang:
    jsr octet_hasard        ; nombre de 0 à ia_nb - 1
    and #$7f
    cmp ia_nb
    bcs ia_rang
    tay
    lda candidats,y
    sec
    sbc #13
    ldx #0
ia_divise:
    cmp #12
    bcc ia_divise_fin
    sbc #12
    inx
    bne ia_divise           ; toujours pris
ia_divise_fin:
    sta pos_x
    stx pos_y
    rts

; Rend dans A la note de la case ia_case (pos_x, pos_y).
ia_evalue:
    lda pos_x
    clc
    adc pos_y
    lsr
    lda #2
    bcc ia_pair
    lda #1
ia_pair:
    sta ia_note
    ldx #3
ia_direction:
    lda ia_case
    clc
    adc ecarts,x
    tay
    lda connu,y
    cmp #CONNU_TOUCHE
    bne ia_dir_suivante
    lda #3
    sta ia_essai
    sty ia_voisine
    tya
    clc
    adc ecarts,x
    tay
    lda connu,y
    cmp #CONNU_TOUCHE
    bne ia_compare
    inc ia_essai
    lda ia_voisine
    cmp ia_dernier
    bne ia_compare
    inc ia_essai
ia_compare:
    lda ia_essai
    cmp ia_note
    bcc ia_dir_suivante
    sta ia_note
ia_dir_suivante:
    dex
    bpl ia_direction
    lda ia_note
    rts

; ---------------------------------------------
; Tire en (pos_x, pos_y) et retient le résultat.
; ---------------------------------------------
ia_tire:
    lda #CAMP_JOUEUR
    jsr choisit_camp
    jsr index_viseur
    jsr tire
    sta ia_resultat
    ldx pos_y
    lda douzaines,x
    clc
    adc pos_x
    tax
    lda ia_resultat
    cmp #TIR_EAU
    beq ia_retient_eau
    cmp #TIR_COULE
    beq ia_retient_coule
    lda #CONNU_TOUCHE
    sta connu,x
    stx ia_dernier
    rts
ia_retient_eau:
    lda #CONNU_EAU
    sta connu,x
    rts

; Un bateau coulé est montré en entier : ses cases sont connues.
ia_retient_coule:
    ldx tir_num
    lda tailles,x
    sta reste
    ldy #1
    lda bat_dir+CAMP_JOUEUR,x
    beq ia_coule_sens
    ldy #12
ia_coule_sens:
    sty pas
    ldy bat_y+CAMP_JOUEUR,x
    lda douzaines,y
    clc
    adc bat_x+CAMP_JOUEUR,x
    tax
ia_coule_case:
    lda #CONNU_COULE
    sta connu,x
    txa
    clc
    adc pas
    tax
    dec reste
    bne ia_coule_case
    rts

; Index dans connu de la première case de chaque ligne
douzaines:
    !byte 13, 25, 37, 49, 61, 73, 85, 97, 109, 121
; Droite, gauche, bas, haut
ecarts:
    !byte 1, 255, 12, 244

; Les 4 premiers caractères du texte reçoivent la case, de A1 à J10.
msg_o_coule:
    !byte T_O_COULE_PA, T_O_COULE_CR, T_O_COULE_SM, T_O_COULE_SM, T_O_COULE_TO
