; =============================================
; Placement des bateaux
; =============================================

; Choisit le camp A (CAMP_JOUEUR ou CAMP_ORDI) : flotte et tirs reçus.
choisit_camp:
    sta camp
    cmp #CAMP_JOUEUR
    bne choisit_ordi
    lda #<FLOTTE_J
    sta GRILLE
    lda #>FLOTTE_J
    sta GRILLE+1
    lda #<TIRS_J
    sta TIRS
    lda #>TIRS_J
    sta TIRS+1
    rts
choisit_ordi:
    lda #<FLOTTE_O
    sta GRILLE
    lda #>FLOTTE_O
    sta GRILLE+1
    lda #<TIRS_O
    sta TIRS
    lda #>TIRS_O
    sta TIRS+1
    rts

; Choisit le camp A et vide sa flotte.
ouvre_camp:
    jsr choisit_camp
    ldy #99
    lda #0
vide_case:
    sta (GRILLE),y
    dey
    bpl vide_case
    sta num
    rts

; Rend dans Y l'index de la première case, et prépare "pas" et "taille".
premiere_case:
    ldx num
    lda tailles,x
    sta taille
    ldx #1
    lda dir
    beq case_sens
    ldx #10
case_sens:
    stx pas
    ldx pos_y
    lda dizaines,x
    clc
    adc pos_x
    tay
    rts

; Teste le bateau en cours. Carry à 1 = placement interdit.
teste_place:
    jsr premiere_case
    lda pos_x
    ldx dir
    beq teste_bord
    lda pos_y
teste_bord:
    clc
    adc taille
    cmp #11                 ; position + taille = 10 est permis
    bcs teste_fin
    ldx taille
teste_case:
    lda (GRILLE),y
    bne teste_occupe
    tya
    clc
    adc pas
    tay
    dex
    bne teste_case
    clc
    rts
teste_occupe:
    sec
teste_fin:
    rts

; Écrit le bateau en cours dans la grille et dans les tables.
pose_bateau:
    jsr premiere_case
    ldx num
    inx
    stx reste               ; valeur à écrire : 1 à 5
    ldx taille
pose_case:
    lda reste
    sta (GRILLE),y
    tya
    clc
    adc pas
    tay
    dex
    bne pose_case

    lda camp
    clc
    adc num
    tax
    lda pos_x
    sta bat_x,x
    lda pos_y
    sta bat_y,x
    lda dir
    sta bat_dir,x
    inc num
    rts

; Place au hasard toute la flotte du camp A.
place_hasard:
    jsr ouvre_camp
hasard_bateau:
    jsr hasard_10
    sta pos_x
    jsr hasard_10
    sta pos_y
    jsr octet_hasard
    and #1
    sta dir
    jsr teste_place
    bcs hasard_bateau
    jsr pose_bateau
    lda num
    cmp #NB_BATEAUX
    bne hasard_bateau
    rts

; ---------------------------------------------
; Placement par le joueur
; ---------------------------------------------
place_joueur:
    lda #CAMP_JOUEUR
    jsr ouvre_camp
joueur_affiche:
    jsr borne_position
    jsr montre_placement
    ldx num
    lda msg_bat,x
    jsr affiche_texte
joueur_attend:
    jsr attend_action
    cmp #ACT_VALIDE
    beq joueur_valide
    cmp #ACT_HASARD
    beq joueur_hasard
    cmp #ACT_FONCTION
    beq joueur_attend
    jsr applique_action
    jmp joueur_affiche

joueur_valide:
    jsr teste_place
    bcs joueur_refuse
    jsr pose_bateau
    lda #SON_POSE
    jsr joue_son
    lda num
    cmp #NB_BATEAUX
    bne joueur_affiche
    beq joueur_confirme     ; toujours pris

joueur_refuse:
    lda #SON_REFUS
    jsr joue_son
    lda #T_REFUSE
    jsr affiche_texte
    jmp joueur_attend

joueur_hasard:
    lda #SON_POSE
    jsr joue_son
    lda #CAMP_JOUEUR
    jsr place_hasard
joueur_confirme:
    jsr montre_placement
    lda #T_PRETE
    jsr affiche_texte
confirme_attend:
    jsr attend_action
    cmp #ACT_HASARD
    beq joueur_hasard
    cmp #ACT_VALIDE
    bne confirme_attend
    rts

; Déplace ou tourne le bateau selon l'action A.
applique_action:
    cmp #ACT_HAUT
    bne act_bas
    lda pos_y
    beq act_fin
    dec pos_y
    rts
act_bas:
    cmp #ACT_BAS
    bne act_gauche
    inc pos_y
    rts
act_gauche:
    cmp #ACT_GAUCHE
    bne act_droite
    lda pos_x
    beq act_fin
    dec pos_x
    rts
act_droite:
    cmp #ACT_DROITE
    bne act_tourne
    inc pos_x
    rts
act_tourne:
    cmp #ACT_TOURNE
    bne act_ligne
    lda dir
    eor #1
    sta dir
    rts
act_ligne:
    cmp #ACT_LIGNE
    bne act_colonne
    lda valeur
    sta pos_y
    rts
act_colonne:
    cmp #ACT_COLONNE
    bne act_sens
    lda valeur
    sta pos_x
    rts
act_sens:
    sec                     ; ACT_HORIZ donne 0, ACT_VERT donne 1
    sbc #ACT_HORIZ
    sta dir
act_fin:
    rts

; Garde le bateau en cours entier sur le plateau.
borne_position:
    ldx num
    lda #9
    sta lim_x
    sta lim_y
    lda #10
    sec
    sbc tailles,x
    ldx dir
    bne borne_vertical
    sta lim_x
    jmp borne_teste
borne_vertical:
    sta lim_y
borne_teste:
    lda lim_x
    cmp pos_x
    bcs borne_y
    sta pos_x
borne_y:
    lda lim_y
    cmp pos_y
    bcs borne_fin
    sta pos_y
borne_fin:
    rts

; Plateau, bateaux déjà placés, puis bateau en cours :
; jaune = placement permis, rouge clair = case occupée.
montre_placement:
    jsr attend_trame
    jsr efface_plateau
    lda num
    sta compteur
    jsr dessine_flotte
    ldx num
    cpx #NB_BATEAUX
    beq montre_fin
    stx des_num
    lda pos_x
    sta des_x
    lda pos_y
    sta des_y
    lda dir
    sta des_dir
    jsr teste_place
    lda #C_JAUNE
    bcc montre_couleur
    lda #C_ROUGE_CLAIR
montre_couleur:
    sta des_coul
    jmp dessine_bateau
montre_fin:
    rts

dizaines:
    !byte 0, 10, 20, 30, 40, 50, 60, 70, 80, 90

msg_bat:
    !byte T_PLACE_PA, T_PLACE_CR, T_PLACE_SM, T_PLACE_SM, T_PLACE_TO
