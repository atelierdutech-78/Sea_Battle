; =============================================
; Saisie : clavier et joystick port 2
;
; Clavier  : curseurs ou W A S D, lettre A-J (ligne), chiffre 1-9 et 0 (colonne),
;            SHIFT + A et SHIFT + D pour les lignes A et D,
;            ESPACE = tourner, RETURN = valider, R = hasard,
;            STOP = quitter, F1, F2, F3, F5, F7 = choix du titre
; Joystick : direction = déplacer, feu bref = valider,
;            feu tenu + direction = orienter le bateau, ou changer de vue
; =============================================

DELAI_PREMIER = 15          ; trames avant la répétition
DELAI_SUIVANT = 5

; Attend le bas de l'écran : une fois par trame.
attend_trame:
    bit VIC_D011
    bmi attend_trame
attend_bas:
    bit VIC_D011
    bpl attend_bas
    bit res_etat
    bpl attend_son
    jsr res_trame           ; conserve A, X et Y
attend_son:
    jmp son_trame           ; conserve A, X et Y

; Attend une action et la rend dans A. Le paramètre est dans "valeur".
attend_action:
    jsr attend_trame
    bit res_etat
    bpl attend_lit
    jsr attend_reseau       ; quitte la partie si la liaison est coupée
attend_lit:
    jsr lit_action
    cmp #ACT_RIEN
    beq attend_action
    cmp #ACT_QUITTE
    beq attend_quitte
    jmp seme_hasard
attend_quitte:
    bit res_etat
    bmi quitte_reseau
    ldx rec_pile
    bne quitte_disquette
    jmp retour_titre
quitte_disquette:
    jmp records_retour
quitte_reseau:
    jmp res_quitte

lit_action:
    jsr GETIN
    cmp #0
    beq lit_joystick

    ldx #NB_TOUCHES_JEU-1   ; avant les lettres : A et D déplacent
cherche_touche:
    cmp touches,x
    beq touche_vue
    dex
    bpl cherche_touche
    cmp #$c1                ; lettre avec SHIFT
    bcc sans_shift
    and #$7f
sans_shift:
    cmp #$41                ; A à J
    bcc pas_lettre
    cmp #$4b
    bcs pas_lettre
    sec
    sbc #$41
    sta valeur
    lda #ACT_LIGNE
    rts
pas_lettre:
    cmp #$30                ; 0 à 9, 0 = colonne 10
    bcc pas_chiffre
    cmp #$3a
    bcs pas_chiffre
    sec
    sbc #$31
    bcs chiffre_ok
    lda #9
chiffre_ok:
    sta valeur
    lda #ACT_COLONNE
    rts
pas_chiffre:
    ldx #5
cherche_fonction:
    cmp touches_f-1,x
    beq touche_f
    dex
    bne cherche_fonction
    lda #ACT_RIEN
    rts
touche_f:
    stx valeur
    lda #ACT_FONCTION
    rts
touche_vue:
    lda touches_act,x
    rts

lit_joystick:
    lda JOY2
    eor #$ff
    and #$1f
    tax
    and #$10
    beq feu_leve

    lda #1                  ; feu tenu
    sta feu_tenu
    txa
    and #$0f
    beq feu_neutre
    ldy feu_tourne
    sty valeur
    beq feu_oriente
    cmp joy_dir             ; même direction tenue : une seule action
    beq joy_rien
feu_oriente:
    sta joy_dir             ; évite un déplacement au relâchement
    ldx #DELAI_PREMIER
    stx joy_delai
    ldx #1
    stx feu_tourne
    and #$03                ; haut ou bas
    bne joy_vertical
    lda #ACT_HORIZ
    rts
joy_vertical:
    lda #ACT_VERT
    rts
feu_neutre:
    sta joy_dir
    rts                     ; A = 0 = ACT_RIEN

feu_leve:
    lda feu_tenu
    beq joy_deplace
    lda #0
    sta feu_tenu
    lda feu_tourne
    bne feu_a_tourne
    lda #ACT_VALIDE
    rts
feu_a_tourne:
    lda #0
    sta feu_tourne
joy_rien:
    lda #ACT_RIEN
    rts

joy_deplace:
    txa
    and #$0f
    cmp joy_dir
    beq joy_repete
    sta joy_dir
    ldx #DELAI_PREMIER
    bne joy_action          ; toujours pris
joy_repete:
    cmp #0
    beq joy_rien
    dec joy_delai
    bne joy_rien
    ldx #DELAI_SUIVANT
joy_action:
    stx joy_delai
    ldx #ACT_HAUT
    lsr
    bcs joy_trouve
    inx
    lsr
    bcs joy_trouve
    inx
    lsr
    bcs joy_trouve
    inx
    lsr
    bcs joy_trouve
    ldx #ACT_RIEN
joy_trouve:
    txa
    rts

touches_f:                  ; F1, F2, F3, F5, F7
    !byte $85, $89, $86, $87, $88
NB_TOUCHES_JEU = 12
touches:
    !byte $91, $11, $9d, $1d, $0d, $20, $52, $03
    !byte $57, $53, $41, $44    ; W, S, A, D
touches_act:
    !byte ACT_HAUT, ACT_BAS, ACT_GAUCHE, ACT_DROITE, ACT_VALIDE, ACT_TOURNE, ACT_HASARD, ACT_QUITTE
    !byte ACT_HAUT, ACT_BAS, ACT_GAUCHE, ACT_DROITE
