; =============================================
; Jeu à deux par le serveur
;
; Le serveur juge les tirs. Le jeu réutilise tour_joueur et tour_ordi :
; tire_adverse envoie le tir, choisit_adverse attend celui de l'adversaire.
; =============================================

NOM_MAX     = 8
ADRESSE_MAX = 47            ; deux lignes de CHAMP_LIGNE, avec le curseur
CHAMP_LIGNE = 24
CODE_MAX    = 4

RAISON_AUCUNE = 0
RAISON_PARTI = 1
RAISON_PERDU = 2
RAISON_CODE = 3
RAISON_PLEIN = 4
RAISON_REFUS = 5
RAISON_APPEL = 6
RAISON_MODEM = 7

; Nom et adresse de départ.
reseau_init:
    lda #0
    sta res_etat
    sta RES_CODE
    sta nom_saisi
    jsr adresse_init
nom_init:
    lda #T_NOM_DEFAUT
    jsr texte_adresse
    sta SRC
    stx SRC+1
    ldy #$ff
init_nom:
    iny
    lda (SRC),y
    sta RES_NOM,y
    bne init_nom
    rts
adresse_init:
    ldx #ADRESSE_MAX
init_adresse:
    lda adresse_defaut,x
    sta RES_ADRESSE,x
    dex
    bpl init_adresse
    rts

; Après un changement de langue : traduit le nom de départ, garde un nom tapé.
nom_langue:
    lda nom_saisi
    beq nom_init
    rts

; ---------------------------------------------
; Menu réseau. Rend la main avec RETOUR.
; ---------------------------------------------
reseau_jeu:
    tsx
    stx res_pile
    lda #0
    sta res_raison
    sta res_choix
res_menu:
    jsr vide_ecran
    lda #<textes_reseau
    ldx #>textes_reseau
    jsr ecrit_textes
    jsr montre_nom
    jsr montre_adresse
    ldx res_raison
    lda raison_textes,x
    jsr affiche_texte
    lda res_raison
    beq res_menu_choix
    lda #SON_REFUS
    jsr joue_son
    ldy #50                 ; laisse lire, et oublie les touches de la partie
    jsr pause
    lda #0
    sta res_raison
res_menu_choix:
    lda res_choix
    ldx #NB_MENU_TITRE
    ldy #NB_MENU_RESEAU
    jsr menu_choisit
    sta res_choix
    cmp #5
    beq res_retour
    cmp #4
    beq saisit_adresse
    cmp #3
    beq saisit_nom
    cmp #2
    bne res_menu_joue
    lda #0
    sta RES_CODE
    lda #<RES_CODE
    ldx #>RES_CODE
    ldy #CODE_MAX
    jsr champ_choisit
    lda #<(SCREEN+10*40+29)
    ldx #>(SCREEN+10*40+29)
    jsr champ_saisit
    ldx champ_long
    cpx #CODE_MAX
    bne res_code_court
res_menu_joue:
    jmp res_joue
res_code_court:
    lda #RAISON_CODE
    sta res_raison
    jmp res_menu
res_retour:
    rts

saisit_nom:
    jsr champ_nom
    jsr champ_saisit
    lda champ_long          ; un champ vide reprend sa valeur de départ
    sta nom_saisi
    bne saisie_bonne
    jsr nom_init
    jmp res_menu
saisit_adresse:
    jsr champ_adresse
    jsr champ_saisit
    lda champ_long
    bne saisie_bonne
    jsr adresse_init
saisie_bonne:
    jmp res_menu

montre_nom:
    jsr champ_nom
    jmp champ_montre
montre_adresse:
    jsr champ_adresse
    jmp champ_montre
champ_nom:
    lda #<RES_NOM
    ldx #>RES_NOM
    ldy #NOM_MAX
    jsr champ_choisit
    lda #<(SCREEN+12*40+12)
    ldx #>(SCREEN+12*40+12)
    rts
champ_adresse:
    lda #<RES_ADRESSE
    ldx #>RES_ADRESSE
    ldy #ADRESSE_MAX
    jsr champ_choisit
    lda #<(SCREEN+14*40+12)
    ldx #>(SCREEN+14*40+12)
    rts

; ---------------------------------------------
; Champ de texte : lettres et chiffres, et ". - :" pour l'adresse
; ---------------------------------------------
champ_choisit:
    sta GRILLE              ; GRILLE est choisi de nouveau à chaque partie
    stx GRILLE+1
    sty champ_max
    rts

; Écrit le champ à l'adresse écran A, X.
champ_montre:
    ldy #0
    sty champ_curseur
champ_ecrit:
    sta DST
    stx DST+1
    lda #C_BLANC
    sta texte_coul
    ldy #0
    sty champ_pos
champ_ecrit_car:
    lda (GRILLE),y
    beq champ_ecrit_fin
    sty champ_long
    and #$3f
    jsr champ_car
    ldy champ_long
    iny
    bne champ_ecrit_car
champ_ecrit_fin:
    sty champ_long
    lda champ_curseur
    beq champ_efface
    lda #CAR_BLOC
    jsr champ_car
champ_efface:
    lda #32

; Écrit le code écran A. Après CHAMP_LIGNE caractères, passe à la ligne du dessous.
champ_car:
    pha
    lda champ_pos
    cmp #CHAMP_LIGNE
    bne champ_meme_ligne
    lda DST
    clc
    adc #40-CHAMP_LIGNE
    sta DST
    bcc champ_meme_ligne
    inc DST+1
champ_meme_ligne:
    inc champ_pos
    pla
    jmp ecrit_car

; Fait saisir le champ à l'adresse écran A, X. RETURN ou feu bref valide.
champ_saisit:
    sta champ_ecran
    stx champ_ecran+1
    lda #T_SAISIE
    jsr affiche_texte
    lda #1
    sta champ_curseur
    lda #0
    sta NB_TOUCHES
champ_redessine:
    lda champ_ecran
    ldx champ_ecran+1
    jsr champ_ecrit
champ_attend:
    jsr attend_trame
    jsr GETIN
    cmp #0
    bne champ_touche
    jsr lit_joystick
    cmp #ACT_VALIDE
    bne champ_attend
champ_valide:
    jmp seme_hasard
champ_touche:
    cmp #13
    beq champ_valide
    cmp #3                  ; STOP
    bne champ_pas_stop
    jmp retour_titre
champ_pas_stop:
    ldy champ_long
    cmp #$14                ; DEL
    bne champ_ajoute
    cpy #0
    beq champ_attend
    dey
    lda #0
    sta (GRILLE),y
    jmp champ_redessine
champ_ajoute:
    cpy champ_max
    beq champ_attend
    cmp #$30
    bcc champ_ponctue
    cmp #$3a
    bcc champ_garde
    cmp #$41
    bcc champ_ponctue
    cmp #$5b
    bcs champ_attend
champ_garde:
    sta (GRILLE),y
    iny
    lda #0
    sta (GRILLE),y
    jmp champ_redessine
champ_ponctue:
    ldx champ_max
    cpx #ADRESSE_MAX
    bne champ_attend
    cmp #$2d                ; -
    beq champ_garde
    cmp #$2e                ; .
    beq champ_garde
    cmp #$3a                ; :
    beq champ_garde
    jmp champ_attend

; ---------------------------------------------
; Appelle le serveur et trouve un adversaire.
; res_choix : 0 = au hasard, 1 = créer, 2 = rejoindre
; ---------------------------------------------
res_joue:
    lda #T_APPEL
    jsr affiche_texte
    jsr modem_ouvre
    lda #RAISON_MODEM
    bcs res_joue_echec
    jsr modem_appelle
    lda #100                ; 100 fois 10 trames : 20 secondes
    sta res_essais
appel_dizaine:
    ldy #10
appel_attend:
    jsr attend_trame
    lda res_connecte
    bne appel_reussi
    lda res_perdu
    bne appel_echec
    jsr res_stop
    dey
    bne appel_attend
    dec res_essais
    bne appel_dizaine
appel_echec:
    lda #RAISON_APPEL
res_joue_echec:
    jmp res_abandonne

appel_reussi:
    ldy #15
    jsr pause
    lda #$31                ; version 1, puis nom
    sta RES_DIT+1
    ldx #NOM_MAX
dit_nom:
    lda RES_NOM,x
    sta RES_DIT+2,x
    dex
    bpl dit_nom
    lda #$48                ; H
    jsr res_dit
    lda #$48
    jsr res_attends
    lda RES_MSG+2           ; "H1S" : le serveur comprend S
    cmp #$53
    bne accueil_fait
    inc res_confirme
    jsr confirme_tir        ; annonce les suivants
accueil_fait:

    ldx #CODE_MAX
dit_code:
    lda RES_CODE,x
    sta RES_DIT+1,x
    dex
    bpl dit_code
    ldx res_choix
    cpx #2
    beq dit_choix
    lda #0
    sta RES_DIT+1
dit_choix:
    lda res_types,x
    jsr res_dit
    lda #T_ATTENTE
    jsr affiche_texte
    lda res_choix
    cmp #1
    bne res_reunit
    lda #$43                ; C : montre le code
    jsr res_attends
    jsr vide_ecran
    lda #<textes_code
    ldx #>textes_code
    jsr ecrit_textes
    lda #<(RES_MSG+1)
    ldx #>(RES_MSG+1)
    jsr champ_choisit
    lda #<(SCREEN+12*40+18)
    ldx #>(SCREEN+12*40+18)
    jsr champ_montre
    lda #T_ATTENTE
    jsr affiche_texte
res_reunit:
    lda #$44                ; D : deux joueurs réunis
    jsr res_attends

; ---------------------------------------------
; Une partie. Le nom de l'adversaire est dans RES_MSG.
; ---------------------------------------------
res_manche:
    ldx #NOM_MAX
manche_nom:
    lda RES_MSG+1,x
    sta RES_ADVERSE,x
    dex
    bpl manche_nom
    jsr dessine_ecran
    lda #<textes_contre
    ldx #>textes_contre
    jsr ecrit_textes
    lda #<RES_ADVERSE
    ldx #>RES_ADVERSE
    jsr champ_choisit
    lda #<(SCREEN+40+9)
    ldx #>(SCREEN+40+9)
    jsr champ_montre
    lda #0
    sta NB_TOUCHES
    sta pos_x
    sta pos_y
    sta dir
    jsr place_joueur

    ldx #0                  ; F : colonne, ligne, sens de chaque bateau
    ldy #0
dit_bateau:
    lda bat_x+CAMP_JOUEUR,x
    ora #$30
    sta RES_DIT+1,y
    lda bat_y+CAMP_JOUEUR,x
    ora #$30
    sta RES_DIT+2,y
    lda bat_dir+CAMP_JOUEUR,x
    ora #$30
    sta RES_DIT+3,y
    iny
    iny
    iny
    inx
    cpx #NB_BATEAUX
    bne dit_bateau
    lda #0
    sta RES_DIT+1,y
    lda #$46                ; F
    jsr res_dit
    lda #T_ATTENTE
    jsr affiche_texte
    lda #$47                ; G
    jsr res_attends
    lda #CAMP_ORDI          ; flotte adverse inconnue
    jsr ouvre_camp
    jsr prepare_partie
    jsr records_commence
    lda RES_MSG+1
    cmp #$31
    bne res_tour_adverse
res_tour_joueur:
    jsr tour_joueur
    lda total+CAMP_ORDI
    beq res_partie_finie
res_tour_adverse:
    jsr tour_ordi
    lda total+CAMP_JOUEUR
    bne res_tour_joueur

res_partie_finie:
    lda #$56                ; V : flotte adverse
    jsr res_attends
    lda #CAMP_ORDI
    jsr choisit_camp
    lda #0
    sta num
    ldx #2
devoile_bateau:
    stx res_place
    jsr res_pose
    lda res_place
    clc
    adc #3
    tax
    cpx #2+3*NB_BATEAUX
    bne devoile_bateau
    ldx #CAMP_ORDI          ; camp du perdant
    lda total+CAMP_ORDI
    beq res_perdant
    ldx #CAMP_JOUEUR
res_perdant:
    lda #0
    sta res_info
    txa
    jsr records_ajoute
    jsr ecran_fin
    lda #0
    sta res_fini
    sta res_encore
    jsr res_verifie
    lda #0
    sta RES_DIT+1
    lda #$4e                ; N : nouvelle partie
    jsr res_dit
    lda #T_ATTENTE
    jsr affiche_texte
    lda #$44
    jsr res_attends
    jmp res_manche

; Pose le bateau num du camp choisi, lu en RES_MSG+X.
res_pose:
    lda RES_MSG,x
    and #$0f
    sta pos_x
    lda RES_MSG+1,x
    and #$0f
    sta pos_y
    lda RES_MSG+2,x
    and #$0f
    sta dir
    jmp pose_bateau

; ---------------------------------------------
; Tir du joueur sur la case d'index Y. Même retour que tire.
; ---------------------------------------------
tire_adverse:
    lda res_etat
    bne tire_serveur
    jmp tire
tire_serveur:
    lda (TIRS),y
    beq tire_nouveau
    lda #TIR_REFUSE
    rts
tire_nouveau:
    sty res_case
    lda pos_x
    ora #$30
    sta RES_DIT+1
    lda pos_y
    ora #$30
    sta RES_DIT+2
    lda #0
    sta RES_DIT+3
    lda #$54                ; T
    jsr res_dit
    lda #$54
    jsr res_attends
    ldy res_case
    lda RES_MSG+3
    cmp #$30
    bne serveur_touche
    lda #1
    sta (TIRS),y
    lda #TIR_EAU
    rts
serveur_touche:
    lda #2
    sta (TIRS),y
    dec total+CAMP_ORDI
; Bateau encore inconnu : le numéro 6 fait lire total+CAMP_JOUEUR à la place
; de bat_reste. Il n'est pas nul pendant le tour du joueur.
    lda #NB_BATEAUX+1
    sta (GRILLE),y
    lda RES_MSG+3
    cmp #$32
    beq serveur_coule
    lda #TIR_TOUCHE
    rts
serveur_coule:
    lda pos_x
    sta sauve_x
    lda pos_y
    sta sauve_y
    lda RES_MSG+4
    and #$0f
    sta num
    sta tir_num
    tax
    lda #0
    sta bat_reste+CAMP_ORDI,x
    ldx #5
    jsr res_pose
    lda sauve_x
    sta pos_x
    lda sauve_y
    sta pos_y
    lda #TIR_COULE
    rts

; Choisit la case du tir adverse, dans pos_x et pos_y.
choisit_adverse:
    lda res_etat
    bne choisit_serveur
    jmp ia_choisit
choisit_serveur:
    lda #$4f                ; O
    jsr res_attends
    lda RES_MSG+1
    and #$0f
    sta pos_x
    lda RES_MSG+2
    and #$0f
    sta pos_y
    rts

; Le dernier tir reçu est montré : l'adversaire peut tirer de nouveau.
confirme_tir:
    lda res_etat
    beq confirme_fin
    lda res_confirme
    beq confirme_fin
    lda #0
    sta RES_DIT+1
    lda #$53                ; S
    jmp res_dit
confirme_fin:
    rts

; ---------------------------------------------
; Attente et fin de liaison
; ---------------------------------------------

; Attend un message de type A. Ignore les autres, sauf une erreur.
res_attends:
    sta res_type
attends_trame:
    jsr attend_trame
attends_message:
    jsr res_prend
    bcc attends_rien
    lda RES_MSG
    cmp res_type
    beq attends_fin
    cmp #$45                ; E
    bne attends_message
    ldx #RAISON_REFUS
    lda RES_MSG+1
    cmp #$33
    bne attends_plein
    ldx #RAISON_CODE
attends_plein:
    cmp #$37
    bne attends_erreur
    ldx #RAISON_PLEIN
attends_erreur:
    txa
    jmp res_abandonne
attends_rien:
    jsr res_verifie
    jsr res_stop
    jmp attends_trame
attends_fin:
    rts

; Quitte la partie si la touche STOP est frappée. Conserve Y.
res_stop:
    tya
    pha
    jsr GETIN
    cmp #3
    beq res_quitte
    pla
    tay
    rts

; Appelée par attend_action pendant une partie en réseau.
attend_reseau:
    lda res_fini
    beq res_verifie
    lda res_parti           ; écran de fin : informe sans quitter
    ora res_perdu
    beq info_encore
    lda res_info
    cmp #2
    beq info_fin
    lda #2
    sta res_info
    lda #T_PARTI
    jmp affiche_texte
info_encore:
    lda res_encore
    beq info_fin
    lda res_info
    bne info_fin
    inc res_info
    lda #T_ENCORE
    jmp affiche_texte
info_fin:
    rts

; Quitte la partie si l'adversaire est parti ou si la liaison est coupée.
res_verifie:
    lda res_parti
    beq verifie_perdu
    lda #RAISON_PARTI
    bne res_abandonne       ; toujours pris
verifie_perdu:
    lda res_perdu
    beq info_fin
    lda #RAISON_PERDU
    bne res_abandonne       ; toujours pris

res_quitte:
    lda #RAISON_AUCUNE

; Raccroche et revient au menu réseau, quel que soit l'appelant.
res_abandonne:
    ldx res_pile
    txs
    sta res_raison
    lda #0
    sta fin_vue
    jsr viseur_cache
    jsr modem_ferme
    jmp res_menu

res_types:
    !byte $41, $43, $4a     ; A, C, J

; ---------------------------------------------
; Textes
; ---------------------------------------------
raison_textes:
    !byte T_MENU_BAS, T_PARTI_MENU, T_PERDUE, T_CODE_FAUX, T_PLEIN, T_REFUS, T_ECHEC, T_MODEM

textes_reseau:
    !word SCREEN+2*40+8
    !byte C_JAUNE, T_RESEAU_TITRE
    !word SCREEN+6*40+5
    !byte C_BLANC, T_HASARD
    !word SCREEN+8*40+5
    !byte C_BLANC, T_CREER
    !word SCREEN+10*40+5
    !byte C_BLANC, T_REJOINDRE
    !word SCREEN+12*40+5
    !byte C_CYAN, T_NOM
    !word SCREEN+14*40+5
    !byte C_CYAN, T_SERVEUR
    !word SCREEN+17*40+5
    !byte C_BLANC, T_RETOUR
    !word 0
textes_code:
    !word SCREEN+9*40+4
    !byte C_BLANC, T_DONNEZ
    !word 0
textes_contre:
    !word SCREEN+1*40+2
    !byte C_CYAN, T_CONTRE
    !word 0

!source "serveur.asm"
