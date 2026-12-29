; =============================================
; Écran titre, choix de la langue et écran de fin
; =============================================

CAR_BLOC    = 160           ; espace inversé

; ---------------------------------------------
; Vide l'écran, avec du jaune dans la mémoire couleur.
; ---------------------------------------------
vide_ecran:
    ldx #0
titre_vide:
    lda #32
    sta SCREEN,x
    sta SCREEN+250,x
    sta SCREEN+500,x
    sta SCREEN+750,x
    lda #C_JAUNE            ; couleur des lettres du titre
    sta COLOR,x
    sta COLOR+250,x
    sta COLOR+500,x
    sta COLOR+750,x
    inx
    cpx #250
    bne titre_vide
    ldx #39
    lda #C_BLEU
vide_bas:
    sta COLOR+24*40,x
    dex
    bpl vide_bas
    lda #%11111111
    sta bord_titre
    jsr bord_resultat       ; ligne 1 vide : efface le résultat
    lda #<msg_rien
    ldx #>msg_rien
    jmp affiche_msg

; ---------------------------------------------
; Écran titre : rend la main pour une partie contre l'ordinateur.
; ---------------------------------------------
ecran_titre:
    jsr vide_ecran
    lda #0                  ; le titre est déjà en grand au centre
    sta bord_titre
    lda #T_TITRE_BAS
    jsr affiche_texte
    ldx langue              ; deux mots de 3 lignes de 24 caractères
    lda lettres_lo,x
    sta SRC
    lda lettres_hi,x
    sta SRC+1
    ldx #0
titre_rang:
    lda rang_lo,x
    sta DST
    lda rang_hi,x
    sta DST+1
    ldy #LARGEUR_TITRE-1
titre_lettre:
    lda (SRC),y
    sta (DST),y
    dey
    bpl titre_lettre
    lda SRC
    clc
    adc #LARGEUR_TITRE
    sta SRC
    bcc titre_rang_suite
    inc SRC+1
titre_rang_suite:
    inx
    cpx #6
    bne titre_rang

    lda #4                  ; ligne 12
    jsr titre_bateaux
    lda #<textes_titre
    ldx #>textes_titre
    jsr ecrit_textes
    lda #2                  ; contre l'ordinateur
    ldx #0
    ldy #NB_MENU_TITRE
    jsr menu_choisit
titre_choisi:               ; 0 = aide, 1 = records, 2 = ordinateur, 3 = réseau, 4 = langue
    cmp #1
    beq titre_records
    cmp #2
    beq titre_fin
    cmp #3
    beq titre_reseau
    cmp #4
    beq titre_langue
    jsr ecran_aide
    cmp #0
    bne titre_choisi        ; F2, F3, F5 ou F7 depuis l'aide
    jmp ecran_titre
titre_records:
    jsr ecran_records
    jmp ecran_titre
titre_langue:
    jsr ecran_langue
    jmp ecran_titre
titre_reseau:
    jsr reseau_jeu
    jmp ecran_titre
titre_fin:
    rts

; Dessine les 4 bateaux du titre. A = des_y : ligne 4 + 2 * A.
titre_bateaux:
    sta des_y
    lda #C_GRIS_CLAIR
    sta des_coul
    lda #0
    sta des_dir
    ldx #NB_TITRE_BAT-1
titre_bateau:
    stx index
    lda titre_num,x
    sta des_num
    lda titre_x,x
    sta des_x
    jsr dessine_bateau
    ldx index
    dex
    bpl titre_bateau
    rts

; ---------------------------------------------
; Page d'aide. Rend 0 pour revenir au titre, ou le choix d'une touche F2, F3, F5 ou F7.
; ---------------------------------------------
ecran_aide:
    jsr vide_ecran
    lda #T_AIDE_BAS
    jsr affiche_texte
    lda #<textes_aide
    ldx #>textes_aide
    jsr ecrit_textes
    lda #0
    sta NB_TOUCHES
aide_attend:
    jsr attend_action
    cmp #ACT_FONCTION
    beq aide_fonction
    cmp #ACT_VALIDE
    beq aide_fin
    cmp #ACT_TOURNE
    bne aide_attend
aide_fin:
    lda #0
    rts
aide_fonction:
    ldx valeur
    dex
    txa
    rts

; ---------------------------------------------
; Choix de la langue : au départ, puis depuis le titre. STOP garde la langue en cours.
; ---------------------------------------------
ecran_langue:
    jsr vide_ecran
    lda #0
    sta bord_titre
    lda #T_LANGUE_BAS
    jsr affiche_texte
    lda #2                  ; ligne 8
    jsr titre_bateaux
    lda #<textes_langue
    ldx #>textes_langue
    jsr ecrit_textes
    lda langue
    ldx #NB_MENU_TITRE+NB_MENU_RESEAU
    ldy #NB_LANGUES
    jsr menu_choisit
    sta langue
    jsr bords_titre
    jmp nom_langue

; ---------------------------------------------
; Fait choisir une entrée : haut, bas, puis RETURN ou feu bref.
; Au titre, F1, F2, F3, F5, F7 choisissent directement.
; A = choix de départ, X = première entrée dans menu_lo, Y = nombre.
; Rend le choix dans A.
; ---------------------------------------------
menu_choisit:
    sta menu_choix
    stx menu_debut
    sty menu_nb
    lda #0
    sta NB_TOUCHES
menu_montre:
    lda #C_JAUNE
    sta texte_coul
    ldy #0
menu_ligne:
    tya
    clc
    adc menu_debut
    tax
    lda menu_lo,x
    sta DST
    lda menu_hi,x
    sta DST+1
    lda #32
    cpy menu_choix
    bne menu_marque
    lda #62                 ; ">"
menu_marque:
    sty index
    jsr ecrit_car
    ldy index
    iny
    cpy menu_nb
    bne menu_ligne
titre_pret:                 ; repère utilisé par outils/verifie_ecran.py
    jsr attend_action
    ldx menu_choix
    cmp #ACT_VALIDE
    beq menu_fin
    cmp #ACT_HAUT
    beq menu_haut
    cmp #ACT_FONCTION
    beq menu_fonction
    cmp #ACT_BAS
    bne titre_pret
    inx
    cpx menu_nb
    beq titre_pret
    stx menu_choix
    bne menu_montre         ; toujours pris
menu_haut:
    dex
    bmi titre_pret
    stx menu_choix
    jmp menu_montre
menu_fonction:
    lda menu_debut          ; 0 = menu du titre
    bne titre_pret
    ldx valeur
    dex
menu_fin:
    txa
    rts

NB_MENU_TITRE = 5
NB_MENU_RESEAU = 6
MENU_LECTEURS = NB_MENU_TITRE+NB_MENU_RESEAU+NB_LANGUES ; voir records.asm
menu_lo:
    !byte <(SCREEN+15*40+4), <(SCREEN+17*40+4), <(SCREEN+19*40+4), <(SCREEN+21*40+4), <(SCREEN+23*40+4)
    !byte <(SCREEN+6*40+3), <(SCREEN+8*40+3), <(SCREEN+10*40+3)
    !byte <(SCREEN+12*40+3), <(SCREEN+14*40+3), <(SCREEN+17*40+3)
    !byte <(SCREEN+12*40+14), <(SCREEN+14*40+14), <(SCREEN+16*40+14), <(SCREEN+18*40+14), <(SCREEN+20*40+14)
    !byte <(SCREEN+7*40+7), <(SCREEN+9*40+7), <(SCREEN+11*40+7)
menu_hi:
    !byte >(SCREEN+15*40+4), >(SCREEN+17*40+4), >(SCREEN+19*40+4), >(SCREEN+21*40+4), >(SCREEN+23*40+4)
    !byte >(SCREEN+6*40+3), >(SCREEN+8*40+3), >(SCREEN+10*40+3)
    !byte >(SCREEN+12*40+3), >(SCREEN+14*40+3), >(SCREEN+17*40+3)
    !byte >(SCREEN+12*40+14), >(SCREEN+14*40+14), >(SCREEN+16*40+14), >(SCREEN+18*40+14), >(SCREEN+20*40+14)
    !byte >(SCREEN+7*40+7), >(SCREEN+9*40+7), >(SCREEN+11*40+7)

; Textes différents contre l'ordinateur et en réseau.
; Y = numéro. Rend le numéro de texte dans A.
TEXTE_EAU   = 0
TEXTE_VISE  = 1
TEXTE_O_EAU = 2
TEXTE_O_TOUCHE = 3
TEXTE_VUE   = 4
NB_TEXTES_MODE = 5
texte_mode:
    lda res_etat
    beq mode_lit
    tya
    clc
    adc #NB_TEXTES_MODE
    tay
mode_lit:
    lda mode_textes,y
    rts
mode_textes:
    !byte T_EAU, T_VISE, T_O_EAU, T_O_TOUCHE, T_VUE_ORDI
    !byte T_R_EAU, T_R_VISE, T_R_O_EAU, T_R_O_TOUCHE, T_VUE_ADVERSE

; ---------------------------------------------
; Écran de fin. A = camp du perdant.
; Montre la flotte de l'ordinateur, puis l'autre à chaque changement de vue.
; Rend la main avec RETURN ou un feu bref.
; ---------------------------------------------
ecran_fin:
    pha
    ldy #79                 ; vide les lignes 0 et 1
    lda #32
fin_vide:
    sta SCREEN,y
    dey
    bpl fin_vide
    pla
    pha
    jsr choisit_camp
    jsr compte_tirs
    pla
    cmp #CAMP_ORDI
    beq fin_gagne
    lda #SON_PERDU
    jsr joue_son
    lda #<textes_perdu
    ldx #>textes_perdu
    jmp fin_titre
fin_gagne:
    lda #SON_GAGNE
    jsr joue_son
    lda #<textes_gagne
    ldx #>textes_gagne
fin_titre:
    jsr ecrit_textes
    jsr ecrit_nombre
    jsr bord_resultat
    lda #T_FIN
    jsr affiche_texte
    lda #0
    sta NB_TOUCHES
    lda #CAMP_ORDI
fin_montre:
    pha
    ldx #1
    jsr montre_camp
    ldy #TEXTE_VUE
    jsr texte_mode
    ldy camp
    bne fin_nom
    lda #T_VUE_JOUEUR
fin_nom:
    ldx #<(SCREEN+2)
    stx DST
    ldx #>(SCREEN+2)
    stx DST+1
    ldx #C_BLANC
    stx texte_coul
    jsr ecrit_texte
    pla
    clc
    adc #1
    sta fin_vue
fin_attend:
    jsr attend_action
    cmp #ACT_VALIDE
    beq fin_quitte
    jsr action_vue
    bcc fin_attend
    lda #CAMP_ORDI          ; passe d'un camp à l'autre
    sec
    sbc camp
    jmp fin_montre
fin_quitte:
    lda #0
    sta fin_vue
    rts

; Compte dans nb_tirs les tirs reçus par le camp choisi.
compte_tirs:
    lda #0
    sta nb_tirs
    ldy #99
compte_case:
    lda (TIRS),y
    beq compte_suite
    inc nb_tirs
compte_suite:
    dey
    bpl compte_case
    rts

; Écrit nb_tirs (17 à 100) à la suite du dernier texte.
ecrit_nombre:
    ldx #$30
    lda nb_tirs
    cmp #100
    bcc nombre_dizaines
    sbc #100
    pha
    lda #$31
    jsr ecrit_car
    pla
nombre_dizaines:
    cmp #10
    bcc nombre_unites
    sbc #10
    inx
    bne nombre_dizaines     ; toujours pris
nombre_unites:
    pha
    txa
    jsr ecrit_car
    pla
    ora #$30

; Écrit le code écran A en (DST) et avance.
ecrit_car:
    ldy #0
    sta (DST),y
    lda DST+1
    pha
    clc
    adc #>(COLOR-SCREEN)
    sta DST+1
    lda texte_coul
    sta (DST),y
    pla
    sta DST+1
    inc DST
    bne ecrit_fin
    inc DST+1
ecrit_fin:
    rts

; Écrit une liste de textes, A = octet bas, X = octet haut.
; Chaque texte : adresse écran, couleur, numéro du texte.
; Un octet bas et un octet haut nuls finissent la liste.
ecrit_textes:
    sta SRC
    stx SRC+1
texte_un:
    jsr texte_octet
    sta reste
    jsr texte_octet
    tax
    ora reste
    beq ecrit_fin
    lda reste
    sta DST
    stx DST+1
    jsr texte_octet
    sta texte_coul
    jsr texte_octet
    tax
    lda SRC
    pha
    lda SRC+1
    pha
    txa
    jsr ecrit_texte
    pla
    sta SRC+1
    pla
    sta SRC
    jmp texte_un

; Écrit le texte numéro A en (DST), de couleur texte_coul.
ecrit_texte:
    jsr texte_adresse
    sta SRC
    stx SRC+1
texte_car:
    jsr texte_octet
    beq ecrit_fin
    and #$3f                ; PETSCII majuscule vers code écran
    jsr ecrit_car
    jmp texte_car

; Lit l'octet suivant de SRC. Z est à jour pour A.
texte_octet:
    ldy #0
    lda (SRC),y
    inc SRC
    bne texte_lu
    inc SRC+1
texte_lu:
    cmp #0
    rts

LARGEUR_TITRE = 24
rang_lo:
    !byte <(SCREEN+2*40+8), <(SCREEN+3*40+8), <(SCREEN+4*40+8)
    !byte <(SCREEN+6*40+8), <(SCREEN+7*40+8), <(SCREEN+8*40+8)
rang_hi:
    !byte >(SCREEN+2*40+8), >(SCREEN+3*40+8), >(SCREEN+4*40+8)
    !byte >(SCREEN+6*40+8), >(SCREEN+7*40+8), >(SCREEN+8*40+8)

NB_TITRE_BAT = 4
titre_num:
    !byte 0, 1, 2, 4
titre_x:
    !byte 0, 6, 11, 15          ; 3 colonnes vides entre les bateaux

msg_rien:
    !byte 0
textes_titre:
    !word SCREEN+15*40+6
    !byte C_BLANC, T_F1
    !word SCREEN+17*40+6
    !byte C_BLANC, T_F2
    !word SCREEN+19*40+6
    !byte C_BLANC, T_F3
    !word SCREEN+21*40+6
    !byte C_BLANC, T_F5
    !word SCREEN+23*40+6
    !byte C_BLANC, T_F7
    !word 0
textes_aide:
    !word SCREEN+1*40+2
    !byte C_JAUNE, T_AIDE_CLAVIER
    !word SCREEN+3*40+2
    !byte C_CYAN, T_AIDE_CURSEURS
    !word SCREEN+3*40+20
    !byte C_BLANC, T_AIDE_DEPLACE
    !word SCREEN+4*40+2
    !byte C_CYAN, T_AIDE_CASE
    !word SCREEN+4*40+20
    !byte C_BLANC, T_AIDE_CHOISIT
    !word SCREEN+5*40+2
    !byte C_CYAN, T_AIDE_SHIFT
    !word SCREEN+5*40+20
    !byte C_BLANC, T_AIDE_LIGNES
    !word SCREEN+6*40+2
    !byte C_CYAN, T_AIDE_RETURN
    !word SCREEN+6*40+20
    !byte C_BLANC, T_AIDE_TIRE
    !word SCREEN+7*40+2
    !byte C_CYAN, T_AIDE_ESPACE
    !word SCREEN+7*40+20
    !byte C_BLANC, T_AIDE_TOURNE
    !word SCREEN+8*40+2
    !byte C_CYAN, T_AIDE_R
    !word SCREEN+8*40+20
    !byte C_BLANC, T_AIDE_HASARD
    !word SCREEN+9*40+2
    !byte C_CYAN, T_AIDE_STOP
    !word SCREEN+9*40+20
    !byte C_BLANC, T_AIDE_QUITTE
    !word SCREEN+11*40+2
    !byte C_BLEU_CLAIR, T_AIDE_F
    !word SCREEN+13*40+2
    !byte C_JAUNE, T_AIDE_JOYSTICK
    !word SCREEN+15*40+2
    !byte C_CYAN, T_AIDE_DIRECTION
    !word SCREEN+15*40+20
    !byte C_BLANC, T_AIDE_DEPLACE
    !word SCREEN+16*40+2
    !byte C_CYAN, T_AIDE_FEU
    !word SCREEN+16*40+20
    !byte C_BLANC, T_AIDE_TIRE
    !word SCREEN+17*40+2
    !byte C_CYAN, T_AIDE_FEU_DIR
    !word SCREEN+17*40+20
    !byte C_BLANC, T_AIDE_TOURNE
    !word SCREEN+19*40+2
    !byte C_JAUNE, T_AIDE_REGLES
    !word SCREEN+21*40+2
    !byte C_BLANC, T_AIDE_REGLE_1
    !word SCREEN+22*40+2
    !byte C_BLANC, T_AIDE_REGLE_2
    !word 0
textes_langue:
    !word SCREEN+4*40+4
    !byte C_JAUNE, T_LANGUE_TITRE
    !word SCREEN+12*40+16
    !byte C_BLANC, T_LANGUE_0
    !word SCREEN+14*40+16
    !byte C_BLANC, T_LANGUE_1
    !word SCREEN+16*40+16
    !byte C_BLANC, T_LANGUE_2
    !word SCREEN+18*40+16
    !byte C_BLANC, T_LANGUE_3
    !word SCREEN+20*40+16
    !byte C_BLANC, T_LANGUE_4
    !word 0
textes_plateau:
    !word SCREEN+3*40+25
    !byte C_BLANC, T_LEGENDE_PA
    !word SCREEN+7*40+25
    !byte C_BLANC, T_LEGENDE_CR
    !word SCREEN+11*40+25
    !byte C_BLANC, T_LEGENDE_SM
    !word SCREEN+15*40+25
    !byte C_BLANC, T_LEGENDE_TO
    !word SCREEN+19*40+27
    !byte C_BLANC, T_LEGENDE_EAU
    !word SCREEN+21*40+27
    !byte C_BLANC, T_LEGENDE_TOUCHE
    !word SCREEN+23*40+25
    !byte C_CYAN, T_LEGENDE_STOP
    !word 0
; Résultat : 24 caractères au plus, colonnes 8 à 31. Bleu sur bleu : des sprites le copient.
textes_gagne:
    !word SCREEN+1*40+8
    !byte C_BLEU, T_GAGNE
    !word 0
textes_perdu:
    !word SCREEN+1*40+8
    !byte C_BLEU, T_PERDU
    !word 0
