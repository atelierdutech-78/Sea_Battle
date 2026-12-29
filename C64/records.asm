; =============================================
; Records : tableau des 48 dernières parties, disquette de sauvegarde
;
; La mémoire à partir de REC contient l'image exacte du fichier.
; Le format est le même sur Amiga et sur PC (voir pc/src/records.rs) :
;   0-3 "BNR1"   4-5 parties jouées depuis le début, octet fort en premier
;   6 nombre de parties   7 somme des octets 4 à 6 et des parties
; puis 16 octets par partie, voir P_...
; =============================================

REC_ENTETE  = 8
REC_MAX     = 48
P_TAILLE    = 16
P_NOM       = 0             ; 8 caractères, complétés par des 0
P_GAGNE     = 8
P_TIRS      = 9
P_MIN       = 10
P_SEC       = 11
P_RESEAU    = 12            ; 1 = en réseau, 0 = contre l'ordinateur
REC_PAR_PAGE = 12
REC_TOTAL   = REC+4
REC_NB      = REC+6
REC_SOMME   = REC+7
REC_FICHIER = 2             ; numéro du fichier et du canal
REC_COMMANDE = 15

; --- KERNAL ---
ST          = $90
SETMSG      = $ff90
READST      = $ffb7
SETLFS      = $ffba
SETNAM      = $ffbd
OPEN        = $ffc0
CLOSE       = $ffc3
CHKIN       = $ffc6
CHKOUT      = $ffc9
CLRCHN      = $ffcc
CHRIN       = $ffcf
CHROUT      = $ffd2

records_init:
    ldx #REC_ENTETE-1
rec_init_octet:
    lda rec_vide,x
    sta REC,x
    dex
    bpl rec_init_octet
    rts
rec_vide:
    !byte $42, $4e, $52, $31, 0, 0, 0, 0

; Retient l'heure du début de la bataille.
records_commence:
    sei
    ldx #2
rec_heure:
    lda HORLOGE-2,x         ; octet fort en premier
    sta rec_debut,x
    dex
    bpl rec_heure
    cli
    rts

; ---------------------------------------------
; Ajoute la partie finie. A = camp du perdant. Conserve A et X.
; ---------------------------------------------
records_ajoute:
    pha
    sta rec_perdant
    txa
    pha
    jsr rec_duree
    lda #CAMP_ORDI          ; tirs du joueur
    jsr choisit_camp
    jsr compte_tirs
    lda REC_NB
    cmp #REC_MAX
    bne rec_place
    ldx #0                  ; la plus ancienne s'en va
rec_decale:
    lda REC+REC_ENTETE+P_TAILLE,x
    sta REC+REC_ENTETE,x
    inx
    bne rec_decale
rec_decale_2:
    lda REC+REC_ENTETE+P_TAILLE+256,x
    sta REC+REC_ENTETE+256,x
    inx
    bne rec_decale_2
rec_decale_3:
    lda REC+REC_ENTETE+P_TAILLE+512,x
    sta REC+REC_ENTETE+512,x
    inx
    cpx #240
    bne rec_decale_3
    dec REC_NB
rec_place:
    lda REC_NB
    jsr rec_adresse
    ldy #P_TAILLE-1
    lda #0
rec_efface:
    sta (GRILLE),y
    dey
    bpl rec_efface
    lda res_etat
    beq rec_ordinateur
    ldy #0
rec_nom:
    lda RES_ADVERSE,y
    beq rec_nom_fini
    sta (GRILLE),y
    iny
    cpy #NOM_MAX
    bne rec_nom
rec_nom_fini:
    ldy #P_RESEAU
    lda #1
    sta (GRILLE),y
rec_ordinateur:
    lda rec_perdant
    cmp #CAMP_ORDI
    bne rec_perdue
    ldy #P_GAGNE
    lda #1
    sta (GRILLE),y
rec_perdue:
    ldy #P_TIRS
    lda nb_tirs
    sta (GRILLE),y
    iny
    lda rec_min
    sta (GRILLE),y
    iny
    lda rec_sec
    sta (GRILLE),y
    inc REC_NB
    inc REC_TOTAL+1
    bne rec_neuve
    inc REC_TOTAL
rec_neuve:
    lda rec_neuves
    cmp #REC_MAX
    beq rec_ajoute_fin
    inc rec_neuves
rec_ajoute_fin:
    pla
    tax
    pla
    rts

; Durée depuis records_commence, 99:59 au plus. L'horloge avance de 50 par seconde.
rec_duree:
    sei
    sec
    lda HORLOGE
    sbc rec_debut+2
    sta rec_val
    lda HORLOGE-1
    sbc rec_debut+1
    sta rec_val+1
    lda HORLOGE-2
    sbc rec_debut
    sta rec_val+2
    cli
    lda #0
    sta rec_min
    sta rec_sec
rec_minute:
    lda rec_val             ; 3000 trames par minute
    cmp #<3000
    lda rec_val+1
    sbc #>3000
    lda rec_val+2
    sbc #0
    bcc rec_seconde
    lda rec_min
    cmp #99
    beq rec_long
    lda rec_val
    sbc #<3000              ; retenue à 1
    sta rec_val
    lda rec_val+1
    sbc #>3000
    sta rec_val+1
    bcs rec_minute_suite
    dec rec_val+2
rec_minute_suite:
    inc rec_min
    bne rec_minute          ; toujours pris
rec_long:
    lda #59
    sta rec_sec
    rts
rec_seconde:
    lda rec_val
    sec
    sbc #50
    tax
    lda rec_val+1
    sbc #0
    bcc rec_duree_fin
    stx rec_val
    sta rec_val+1
    inc rec_sec
    bne rec_seconde         ; toujours pris
rec_duree_fin:
    rts

; GRILLE = adresse de la partie A.
rec_adresse:
    sta GRILLE
    lda #0
    ldx #4
rec_fois_16:
    asl GRILLE
    rol
    dex
    bne rec_fois_16
    sta GRILLE+1
    lda GRILLE
    clc
    adc #<(REC+REC_ENTETE)
    sta GRILLE
    lda GRILLE+1
    adc #>(REC+REC_ENTETE)
    sta GRILLE+1
    rts

; ---------------------------------------------
; Page des records, depuis le titre.
; ---------------------------------------------
ecran_records:
    tsx
    stx rec_pile            ; STOP dans les écrans de la disquette revient ici
    lda #T_REC_BAS
    sta rec_message
rec_ouvre:
    jsr rec_derniere        ; les parties les plus récentes
    sta rec_page
rec_montre:
    jsr rec_dessine
    lda rec_message
    jsr affiche_texte
    lda #T_REC_BAS
    sta rec_message
    lda #0
    sta NB_TOUCHES
rec_attend:
    jsr attend_trame
    jsr GETIN
    cmp #0
    beq rec_joystick
    ldx #NB_REC_TOUCHES-1
rec_cherche:
    cmp rec_touches,x
    beq rec_trouve
    dex
    bpl rec_cherche
    bmi rec_attend          ; toujours pris
rec_trouve:
    lda rec_actions,x
    bne rec_action          ; toujours pris
rec_joystick:
    jsr lit_joystick
rec_action:
    cmp #ACT_HAUT
    beq rec_haut
    cmp #ACT_BAS
    beq rec_bas
    cmp #ACT_VALIDE
    beq rec_quitte
    cmp #REC_SAUVE
    beq rec_veut_sauver
    cmp #REC_CHARGE
    bne rec_attend
    lda #1
    bne rec_va_disque       ; toujours pris
rec_haut:
    lda rec_page
    beq rec_attend
    dec rec_page
    jmp rec_montre
rec_bas:
    jsr rec_derniere
    cmp rec_page
    beq rec_attend
    inc rec_page
    jmp rec_montre
rec_veut_sauver:
    lda REC_NB
    bne rec_a_sauver
    lda #T_REC_VIDE
    jmp rec_refus
rec_a_sauver:
    lda #0
rec_va_disque:
    sta rec_charge
    jmp rec_disquette
rec_quitte:
    lda #0
    sta rec_pile
    rts

; Revient au tableau avec le message A et le son du refus.
rec_refus:
    sta rec_message
    lda #SON_REFUS
    jsr joue_son
    jmp rec_ouvre

; STOP dans un écran de la disquette.
records_retour:
    txs                     ; X = rec_pile
    lda #T_REC_BAS
    sta rec_message
    jmp rec_ouvre

; Rend dans A le numéro de la dernière page.
rec_derniere:
    ldx #0
    lda REC_NB
    beq rec_page_trouvee
    sec
    sbc #1
rec_page_suivante:
    cmp #REC_PAR_PAGE
    bcc rec_page_trouvee
    sbc #REC_PAR_PAGE
    inx
    bne rec_page_suivante   ; toujours pris
rec_page_trouvee:
    txa
    rts

rec_dessine:
    jsr rec_ecran
    lda #<textes_records
    ldx #>textes_records
    jsr ecrit_textes
    jsr rec_derniere
    sta reste
    lda rec_page            ; suite de "PAGE "
    clc
    adc #$31
    jsr ecrit_car
    lda #$2f                ; /
    jsr ecrit_car
    lda reste
    clc
    adc #$31
    jsr ecrit_car
    lda rec_message         ; après une erreur, la réponse du lecteur
    cmp #T_DISQUE_ERREUR
    bne rec_compte
    ldx #0
rec_reponse:
    lda rec_statut,x
    beq rec_compte
    and #$3f
    sta SCREEN+22*40+1,x
    lda #C_BLEU_CLAIR
    sta COLOR+22*40+1,x
    inx
    cpx #REC_STATUT_MAX
    bne rec_reponse

rec_compte:                 ; parties gagnées
    lda #0
    sta rec_gagnees
    sta rec_ligne
rec_compte_une:
    lda rec_ligne
    cmp REC_NB
    beq rec_totaux
    jsr rec_adresse
    ldy #P_GAGNE
    lda (GRILLE),y
    clc
    adc rec_gagnees
    sta rec_gagnees
    inc rec_ligne
    bne rec_compte_une      ; toujours pris
rec_totaux:
    lda #<(SCREEN+18*40+1)
    sta DST
    lda #>(SCREEN+18*40+1)
    sta DST+1
    lda #C_CYAN
    sta texte_coul
    lda REC_NB
    jsr rec_nombre
    lda #T_REC_PARTIES
    jsr ecrit_texte
    lda rec_gagnees
    jsr rec_nombre
    lda #T_REC_GAGNEES
    jsr ecrit_texte
    lda REC_NB
    sec
    sbc rec_gagnees
    jsr rec_nombre
    lda #T_REC_PERDUES
    jsr ecrit_texte

    lda REC_NB
    bne rec_lignes
    lda #<(SCREEN+10*40+13)
    sta DST
    lda #>(SCREEN+10*40+13)
    sta DST+1
    lda #C_BLANC
    sta texte_coul
    lda #T_REC_VIDE
    jmp ecrit_texte

rec_lignes:
    lda #<(SCREEN+5*40)
    sta rec_base
    lda #>(SCREEN+5*40)
    sta rec_base+1
    lda rec_page            ; première partie : page * 12
    asl
    adc rec_page
    asl
    asl
    sta rec_ligne
    ldx #REC_PAR_PAGE
rec_une:
    stx reste
    lda rec_ligne
    cmp REC_NB
    bne rec_une_partie
    rts
rec_une_partie:
    jsr rec_ecrit
    inc rec_ligne
    lda rec_base
    clc
    adc #40
    sta rec_base
    bcc rec_une_suite
    inc rec_base+1
rec_une_suite:
    ldx reste
    dex
    bne rec_une
    rts

; Écrit la partie rec_ligne sur la ligne rec_base.
rec_ecrit:
    lda rec_ligne
    jsr rec_adresse
    lda #C_BLEU_CLAIR
    sta texte_coul
    lda #0
    jsr rec_colonne
    sec                     ; numéro : total - nombre + place + 1
    lda REC_TOTAL+1
    sbc REC_NB
    sta rec_val
    lda REC_TOTAL
    sbc #0
    sta rec_val+1
    lda rec_val
    sec                     ; + 1
    adc rec_ligne
    sta rec_val
    bcc rec_numero
    inc rec_val+1
rec_numero:
    jsr rec_trois
    lda #C_BLANC
    sta texte_coul
    lda #5
    jsr rec_colonne
    ldy #P_RESEAU
    lda (GRILLE),y
    bne rec_joueur
    lda #T_REC_ORDI
    jsr ecrit_texte
    jmp rec_resultat
rec_joueur:
    ldx #0
rec_joueur_car:
    txa
    tay
    lda (GRILLE),y
    beq rec_resultat
    and #$3f
    jsr ecrit_car           ; conserve X
    inx
    cpx #NOM_MAX
    bne rec_joueur_car
rec_resultat:
    lda #17
    jsr rec_colonne
    ldx #C_JAUNE
    ldy #P_GAGNE
    lda (GRILLE),y
    bne rec_gagnee
    ldx #C_ROUGE_CLAIR
    stx texte_coul
    lda #T_REC_PERDU
    bne rec_resultat_ecrit  ; toujours pris
rec_gagnee:
    stx texte_coul
    lda #T_REC_GAGNE
rec_resultat_ecrit:
    jsr ecrit_texte
    lda #C_BLANC
    sta texte_coul
    lda #28
    jsr rec_colonne
    ldy #P_TIRS
    lda (GRILLE),y
    sta rec_val
    lda #0
    sta rec_val+1
    jsr rec_trois
    lda #33
    jsr rec_colonne
    ldy #P_MIN
    lda (GRILLE),y
    jsr rec_deux
    lda #$3a                ; :
    jsr ecrit_car
    ldy #P_SEC
    lda (GRILLE),y

; Écrit A sur deux chiffres.
rec_deux:
    ldx #$30
    stx rec_zero
    jmp rec_dizaines

; Écrit A, de 0 à 99, sans zéro devant.
rec_nombre:
    cmp #10
    bcs rec_deux
    ora #$30
    jmp ecrit_car

; DST = colonne A de la ligne rec_base.
rec_colonne:
    clc
    adc rec_base
    sta DST
    lda rec_base+1
    adc #0
    sta DST+1
    rts

; Écrit rec_val modulo 1000 sur trois caractères, avec des espaces devant.
rec_trois:
    lda rec_val
    sec
    sbc #<1000
    tax
    lda rec_val+1
    sbc #>1000
    bcc rec_centaines
    stx rec_val
    sta rec_val+1
    bcs rec_trois           ; toujours pris
rec_centaines:
    lda #32
    sta rec_zero
    ldy #0
rec_centaine:
    lda rec_val
    sec
    sbc #100
    tax
    lda rec_val+1
    sbc #0
    bcc rec_centaine_finie
    stx rec_val
    sta rec_val+1
    iny
    bne rec_centaine        ; toujours pris
rec_centaine_finie:
    tya
    jsr rec_chiffre
    lda rec_val
rec_dizaines:
    ldy #0
rec_dizaine:
    cmp #10
    bcc rec_dizaine_finie
    sbc #10
    iny
    bne rec_dizaine         ; toujours pris
rec_dizaine_finie:
    pha
    tya
    jsr rec_chiffre
    pla
    ora #$30
    jmp ecrit_car
; Écrit le chiffre A, ou rec_zero à la place d'un zéro de tête.
rec_chiffre:
    cmp #0
    beq rec_chiffre_zero
    ora #$30
    ldx #$30
    stx rec_zero
    jmp ecrit_car
rec_chiffre_zero:
    lda rec_zero
    jmp ecrit_car

; Écran vide, sans le titre dans le bord haut.
rec_ecran:
    jsr vide_ecran
    lda #0
    sta bord_titre
    rts

; ---------------------------------------------
; Sauver ou charger : choix du lecteur, puis insertion de la disquette
; ---------------------------------------------
rec_disquette:
    jsr rec_ecran_disquette
    lda #<textes_lecteurs
    ldx #>textes_lecteurs
    jsr ecrit_textes
    jsr rec_numero_lecteur
    lda #T_CONFIRME
    jsr affiche_texte
    lda #0
    ldx #MENU_LECTEURS
    ldy #3
    jsr menu_choisit
    cmp #2
    bne rec_lecteur_choisi
    jmp rec_ouvre
rec_lecteur_choisi:
    clc
    adc #8
    sta rec_lecteur
    jsr rec_ecran_disquette
    lda #<textes_insere
    ldx #>textes_insere
    jsr ecrit_textes
    lda rec_lecteur         ; suite de "LECTEUR "
    ora #$30
    jsr ecrit_car
    lda #T_CONFIRME
    jsr affiche_texte
    jsr rec_confirme

    jsr disque_debut
    jsr rec_ouvre_commande
    bcs rec_erreur
    jsr rec_ouvre_lecture
    bcs rec_erreur
    ldx rec_charge
    bne rec_lit
    cmp #62                 ; pas de fichier : rien à remplacer
    beq rec_ecrit_fichier
    cmp #0
    bne rec_erreur
    jsr disque_ferme
    jsr disque_fin
    lda #T_EXISTE
    jsr affiche_texte
    jsr rec_confirme
    jsr disque_debut
    jsr rec_ouvre_commande
    bcs rec_erreur
rec_ecrit_fichier:
    jsr rec_sauve
    bcs rec_erreur
    lda #0
    sta rec_neuves
    lda #T_SAUVES
    bne rec_reussi          ; toujours pris

rec_lit:
    cmp #62
    beq rec_absent
    cmp #0
    bne rec_erreur
    jsr rec_lit_fichier
    bcs rec_erreur
    jsr disque_ferme
    jsr rec_verifie
    bcs rec_abime
    jsr rec_reprend
    lda #T_CHARGES
rec_reussi:
    sta rec_message
    jsr disque_ferme
    jsr disque_fin
    jmp rec_ouvre
rec_absent:
    lda #T_ABSENT
    bne rec_echec           ; toujours pris
rec_abime:
    lda #T_ABIME
    bne rec_echec           ; toujours pris
rec_erreur:
    lda #T_DISQUE_ERREUR
rec_echec:
    pha
    jsr disque_ferme
    jsr disque_fin
    pla
    jmp rec_refus

rec_ecran_disquette:
    jsr rec_ecran
    lda #<(SCREEN+2*40+10)
    sta DST
    lda #>(SCREEN+2*40+10)
    sta DST+1
    lda #C_JAUNE
    sta texte_coul
    lda #T_SAUVER_TITRE
    ldx rec_charge
    beq rec_titre
    lda #T_CHARGER_TITRE
rec_titre:
    jmp ecrit_texte

; Écrit les numéros des lecteurs après leur texte, en lignes 7 et 9.
rec_numero_lecteur:
    ldx #39
rec_fin_texte:
    lda SCREEN+7*40-1,x
    cmp #32
    bne rec_met_numero
    dex
    bne rec_fin_texte
rec_met_numero:
    inx
    lda #$38
    sta SCREEN+7*40,x
    lda #$39
    sta SCREEN+9*40,x
    lda #C_BLANC
    sta COLOR+7*40,x
    sta COLOR+9*40,x
    rts

; Attend RETURN ou le feu. STOP revient au tableau.
rec_confirme:
    lda #0
    sta NB_TOUCHES
rec_confirme_attend:
    jsr attend_action
    cmp #ACT_VALIDE
    bne rec_confirme_attend
    rts

; ---------------------------------------------
; Le KERNAL parle au lecteur sans les interruptions de trame ni les sprites :
; ils retardent les octets. Pendant ce temps, les bords sont fermés.
; ---------------------------------------------
disque_debut:
    lda #0
    sta SID_CTRL
    sta son_actif
    lda #<(SCREEN+18*40+2)
    sta DST
    lda #>(SCREEN+18*40+2)
    sta DST+1
    lda #C_JAUNE
    sta texte_coul
    lda #T_PATIENTE
    jsr ecrit_texte
    sei
    lda #0
    sta VIC_IRQ_OUI
    sta SPR_ACTIFS
    lda #1
    sta VIC_IRQ
    lda #$1b
    sta VIC_D011
    lda bord_octet
    sta VIDE_VIC
    lda bord_ancien
    sta VEC_IRQ
    lda bord_ancien+1
    sta VEC_IRQ+1
    lda #$81
    sta CIA1_ICR
    cli
    lda #0
    sta rec_statut
    jmp SETMSG              ; pas de message du KERNAL à l'écran

disque_fin:
    jmp bords_installe

disque_ferme:
    lda #REC_FICHIER
    jsr CLOSE
    lda #REC_COMMANDE
    jsr CLOSE
    jmp CLRCHN

; Ouvre le canal des commandes et relit la disquette. Carry à 1 en cas d'erreur.
; "I0" sert aussi à trouver un lecteur absent : lire d'abord sa réponse bloquerait le KERNAL
; quand un autre lecteur est branché.
rec_ouvre_commande:
    ldx #<rec_nom_relit
    ldy #>rec_nom_relit
    lda #2
    jsr SETNAM
    lda #REC_COMMANDE
    ldx rec_lecteur
    tay
    jsr SETLFS
    jsr OPEN
    bcs rec_ouvre_fin
    lda ST
    cmp #$80
    bcs rec_ouvre_fin
    jsr rec_lit_statut
    bcs rec_ouvre_fin
    cmp #1
rec_ouvre_fin:
    rts

; Ouvre le fichier en lecture. Rend le numéro d'erreur dans A.
rec_ouvre_lecture:
    ldx #<rec_nom_lecture
    ldy #>rec_nom_lecture
    lda #REC_LONG_NOM
; Ouvre le fichier de nom X, Y et de longueur A.
rec_ouvre_fichier:
    jsr SETNAM
    lda #REC_FICHIER
    ldx rec_lecteur
    tay
    jsr SETLFS
    jsr OPEN
    bcs rec_ouvre_fin

; Lit la réponse du lecteur dans rec_statut. Rend son numéro dans A.
; Carry à 1 : le lecteur ne répond pas.
rec_lit_statut:
    ldx #REC_COMMANDE
    jsr CHKIN
    bcs rec_statut_echec
    lda ST
    bmi rec_statut_echec
    ldx #0
rec_statut_car:
    jsr CHRIN
    cmp #13
    beq rec_statut_lu
    cpx #REC_STATUT_MAX
    bcs rec_statut_suite
    sta rec_statut,x
    inx
rec_statut_suite:
    jsr READST
    beq rec_statut_car
rec_statut_lu:
    lda #0
    sta rec_statut,x
    jsr CLRCHN
    lda ST
    bmi rec_statut_echec
    lda rec_statut          ; dizaines * 10 + unités
    and #$0f
    sta reste
    asl
    asl
    adc reste
    asl
    sta reste
    lda rec_statut+1
    and #$0f
    clc
    adc reste
    clc
    rts
rec_statut_echec:
    jsr CLRCHN
    sec
    rts

; Remplace le fichier. Carry à 1 en cas d'erreur.
rec_sauve:
    lda #REC_FICHIER        ; ouvert pour savoir s'il existe
    jsr CLOSE
    ldx #REC_COMMANDE
    jsr CHKOUT
    bcs rec_sauve_echec
    ldx #0
rec_dit_efface:
    lda rec_nom_efface,x
    jsr CHROUT
    inx
    cpx #REC_LONG_EFFACE
    bne rec_dit_efface
    jsr CLRCHN
    jsr rec_lit_statut
    bcs rec_sauve_echec
    cmp #2                  ; 01, FILES SCRATCHED
    bcs rec_sauve_echec
    lda REC_NB
    jsr rec_somme
    sta REC_SOMME
    ldx #<rec_nom_ecriture
    ldy #>rec_nom_ecriture
    lda #REC_LONG_NOM
    jsr rec_ouvre_fichier
    bcs rec_sauve_echec
    cmp #0
    bne rec_sauve_echec
    lda REC_NB
    jsr rec_adresse         ; fin du fichier
    ldx #REC_FICHIER
    jsr CHKOUT
    bcs rec_sauve_echec
    lda #<REC
    sta SRC
    lda #>REC
    sta SRC+1
rec_sauve_octet:
    ldy #0
    lda (SRC),y
    jsr CHROUT
    lda ST
    bne rec_sauve_echec
    inc SRC
    bne rec_sauve_suite
    inc SRC+1
rec_sauve_suite:
    lda SRC
    cmp GRILLE
    bne rec_sauve_octet
    lda SRC+1
    cmp GRILLE+1
    bne rec_sauve_octet
    jsr CLRCHN
    lda #REC_FICHIER
    jsr CLOSE
    jsr rec_lit_statut
    bcs rec_sauve_echec
    cmp #1                  ; carry à 1 si l'erreur n'est pas 0
    rts
rec_sauve_echec:
    jsr CLRCHN
    sec
    rts

; Lit le fichier dans REC_LU, et sa longueur dans rec_val. Carry à 1 en cas d'erreur.
rec_lit_fichier:
    ldx #REC_FICHIER
    jsr CHKIN
    bcs rec_sauve_echec
    lda #<REC_LU
    sta DST
    lda #>REC_LU
    sta DST+1
rec_lit_octet:
    jsr CHRIN
    ldy #0
    sta (DST),y
    inc DST
    bne rec_lit_etat
    inc DST+1
rec_lit_etat:
    lda ST
    bne rec_lit_fin
    lda DST+1
    cmp #>(REC_LU+$400)     ; trop long : abîmé
    bne rec_lit_octet
    lda #0
rec_lit_fin:
    pha
    jsr CLRCHN
    lda DST
    sta rec_val
    lda DST+1
    sec
    sbc #>REC_LU
    sta rec_val+1
    pla
    and #%10111111          ; $40 = fin du fichier
    cmp #1
    rts

; Carry à 1 si le fichier lu est abîmé, ou n'est pas un fichier de records.
rec_verifie:
    ldx #3
rec_marque:
    lda REC_LU,x
    cmp rec_vide,x
    bne rec_faux
    dex
    bpl rec_marque
    lda REC_LU+6
    cmp #REC_MAX+1
    bcs rec_faux
    jsr rec_adresse         ; longueur = 8 + 16 * nombre
    lda GRILLE
    cmp rec_val
    bne rec_faux
    lda GRILLE+1
    sec
    sbc #>REC
    cmp rec_val+1
    bne rec_faux
    lda REC_LU+5            ; total au moins égal au nombre
    cmp REC_LU+6
    lda REC_LU+4
    sbc #0
    bcc rec_faux
    lda #>(REC_LU-REC)
    sta rec_ecart
    lda REC_LU+6
    jsr rec_somme_de
    cmp REC_LU+7
    bne rec_faux
    clc
    rts
rec_faux:
    sec
    rts

; Rend dans A la somme du tableau de A parties.
rec_somme:
    ldx #0
    stx rec_ecart
; rec_ecart = pages entre REC et le tableau.
rec_somme_de:
    tax
    lda #<(REC+REC_ENTETE)
    sta SRC
    lda #>(REC+REC_ENTETE)
    clc
    adc rec_ecart
    sta SRC+1
    lda REC_TOTAL
    ldy rec_ecart
    beq rec_somme_entete
    lda REC_LU+4
    clc
    adc REC_LU+5
    clc
    adc REC_LU+6
    jmp rec_somme_parties
rec_somme_entete:
    clc
    adc REC_TOTAL+1
    clc
    adc REC_NB
rec_somme_parties:
    cpx #0
    beq rec_somme_fin
rec_somme_une:
    ldy #P_TAILLE-1
rec_somme_octet:
    clc
    adc (SRC),y
    dey
    bpl rec_somme_octet
    pha
    lda SRC
    clc
    adc #P_TAILLE
    sta SRC
    bcc rec_somme_suite
    inc SRC+1
rec_somme_suite:
    pla
    dex
    bne rec_somme_une
rec_somme_fin:
    rts

; Prend le tableau lu, puis remet à la fin les parties pas encore sauvées.
rec_reprend:
    lda REC_NB              ; range les parties neuves après le tableau lu, en REC_NEUF
    sec
    sbc rec_neuves
    jsr rec_adresse
    lda #<REC_NEUF
    sta DST
    lda #>REC_NEUF
    sta DST+1
    ldx rec_neuves
    jsr rec_copie
    ldx #0
rec_prend:
    lda REC_LU,x
    sta REC,x
    lda REC_LU+256,x
    sta REC+256,x
    lda REC_LU+512,x
    sta REC+512,x
    lda REC_LU+768,x        ; les 8 derniers octets, et la suite inutile
    sta REC+768,x
    inx
    bne rec_prend

    lda #0
    sta rec_ligne
rec_remet:
    lda rec_ligne
    cmp rec_neuves
    beq rec_reprend_fin
    lda REC_NB
    cmp #REC_MAX
    bne rec_remet_place
    dec REC_NB
    lda #<(REC+REC_ENTETE+P_TAILLE)
    sta GRILLE
    lda #>(REC+REC_ENTETE+P_TAILLE)
    sta GRILLE+1
    lda #<(REC+REC_ENTETE)
    sta DST
    lda #>(REC+REC_ENTETE)
    sta DST+1
    ldx #REC_MAX-1
    jsr rec_copie
rec_remet_place:
    lda REC_NB
    jsr rec_adresse
    lda GRILLE
    sta DST
    lda GRILLE+1
    sta DST+1
    lda rec_ligne
    jsr rec_adresse
    lda GRILLE              ; même place dans REC_NEUF, qui n'a pas d'en-tête
    sec
    sbc #REC_ENTETE
    sta GRILLE
    lda GRILLE+1
    sbc #0
    clc
    adc #>(REC_NEUF-REC)
    sta GRILLE+1
    ldx #1
    jsr rec_copie
    inc REC_NB
    inc REC_TOTAL+1
    bne rec_remet_suite
    inc REC_TOTAL
rec_remet_suite:
    inc rec_ligne
    bne rec_remet           ; toujours pris
rec_reprend_fin:
    rts

; Copie X parties de GRILLE vers DST, de bas en haut.
rec_copie:
    cpx #0
    beq rec_copie_fin
rec_copie_une:
    ldy #0
rec_copie_octet:
    lda (GRILLE),y
    sta (DST),y
    iny
    cpy #P_TAILLE
    bne rec_copie_octet
    tya                     ; 16, carry à 1
    clc
    adc GRILLE
    sta GRILLE
    bcc rec_copie_dst
    inc GRILLE+1
rec_copie_dst:
    lda DST
    clc
    adc #P_TAILLE
    sta DST
    bcc rec_copie_suite
    inc DST+1
rec_copie_suite:
    dex
    bne rec_copie_une
rec_copie_fin:
    rts

; ---------------------------------------------
REC_SAUVE   = 20            ; après les actions de lit_action
REC_CHARGE  = 21
NB_REC_TOUCHES = 12
rec_touches:
    !byte $91, $11, $0d, $03, $20, $89, $53, $d3, $43, $c3, $4c, $cc
rec_actions:
    !byte ACT_HAUT, ACT_BAS, ACT_VALIDE, ACT_VALIDE, ACT_VALIDE, ACT_VALIDE
    !byte REC_SAUVE, REC_SAUVE, REC_CHARGE, REC_CHARGE, REC_CHARGE, REC_CHARGE

; Noms en PETSCII sans SHIFT. Lecture et écriture ont la même longueur.
REC_LONG_NOM = 14
rec_nom_relit:
    !text "I0"
rec_nom_lecture:
    !text "BN-RECORDS,S,R"
rec_nom_ecriture:
    !text "BN-RECORDS,S,W"
REC_LONG_EFFACE = 13
rec_nom_efface:
    !text "S0:BN-RECORDS"

textes_records:             ; PAGE en dernier : le numéro suit
    !word SCREEN+1*40+16
    !byte C_JAUNE, T_REC_TITRE
    !word SCREEN+3*40+1
    !byte C_CYAN, T_REC_ENTETE
    !word SCREEN+20*40+1
    !byte C_BLANC, T_REC_SAUVE
    !word SCREEN+20*40+14
    !byte C_BLANC, T_REC_CHARGE
    !word SCREEN+20*40+28
    !byte C_BLANC, T_REC_PAGE
    !word 0
textes_lecteurs:
    !word SCREEN+7*40+9
    !byte C_BLANC, T_LECTEUR
    !word SCREEN+9*40+9
    !byte C_BLANC, T_LECTEUR
    !word SCREEN+11*40+9
    !byte C_BLANC, T_RETOUR
    !word 0
textes_insere:              ; LECTEUR en dernier : le numéro suit
    !word SCREEN+7*40+2
    !byte C_BLANC, T_INSERE_1
    !word SCREEN+9*40+2
    !byte C_CYAN, T_INSERE_2
    !word SCREEN+14*40+2
    !byte C_CYAN, T_FICHIER
    !word SCREEN+12*40+2
    !byte C_CYAN, T_LECTEUR
    !word 0
