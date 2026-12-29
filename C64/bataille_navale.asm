; =============================================
; BATAILLE NAVALE - Commodore 64 (PAL)
; Assembleur 6502, syntaxe C64Studio
;
; Contre l'ordinateur, ou à deux par un serveur
; Spécification : BATAILLE_NAVALE_C64.md
; Réseau : Docker_Server/PROTOCOLE.md
; =============================================

!source "constantes.asm"

* = $0801

; --- En-tête BASIC : 10 SYS2061 ---
    !word fin_basic
    !word 10
    !byte $9e
    !text "2061"
    !byte 0
fin_basic:
    !word 0

; --- Début du code, adresse 2061 ($080D) ---
start:
    lda #$80
    sta MODE_CASSE
    jsr efface_variables
    lda #LANGUE_DEPART
    sta langue
    jsr reseau_init
    jsr records_init
    jsr installe_cars
    jsr regle_video
    jsr regle_sprite
    jsr regle_son
!ifdef TEST {
    jsr test_init           ; fourni par outils/verifie_placement.py
}
    jsr bords_installe
    tsx
    stx pile_titre
    jsr ecran_langue
; La touche STOP ramène ici, quel que soit l'appelant.
retour_titre:
    ldx pile_titre
    txs
    lda #0
    sta fin_vue
    jsr viseur_cache
    jsr ecran_titre

nouvelle_partie:
    jsr dessine_ecran
    lda #0
    sta NB_TOUCHES
    sta pos_x               ; premier bateau en A1, horizontal
    sta pos_y
    sta dir
    jsr place_joueur
    lda #CAMP_ORDI
    jsr place_hasard
    jsr prepare_partie
!ifdef TEST_FLOTTE {
    jsr test_flotte         ; fourni par outils/verifie_tir.py
}
    jsr records_commence
boucle_tours:
    jsr tour_joueur
    ldx #CAMP_ORDI
    lda total,x
    beq partie_finie
    jsr tour_ordi
    ldx #CAMP_JOUEUR
    lda total,x
    bne boucle_tours
partie_finie:
    txa                     ; camp du perdant
    jsr records_ajoute
    jsr ecran_fin
    jmp nouvelle_partie

; ---------------------------------------------
; Met à zéro les grilles et les variables.
; ---------------------------------------------
efface_variables:
    lda #0
    sta NB_TOUCHES
    tax
efface_var:
    sta VARS,x
    sta VARS+256,x
    sta VARS+512,x
    sta VARS+768,x
    inx
    bne efface_var
    rts

; ---------------------------------------------
; Copie le jeu de caractères de la ROM en RAM,
; puis écrit les caractères redéfinis.
; ---------------------------------------------
installe_cars:
    lda #<CHARROM
    sta SRC
    sta DST                 ; octet bas nul pour les deux adresses
    lda #>CHARROM
    sta SRC+1
    lda #>CHARSET
    sta DST+1

    sei
    lda PORT_CPU
    and #%11111011          ; ROM caractères visible
    sta PORT_CPU
    ldx #8                  ; 8 pages = 2048 octets
    ldy #0
copie_rom:
    lda (SRC),y
    sta (DST),y
    iny
    bne copie_rom
    inc SRC+1
    inc DST+1
    dex
    bne copie_rom
    lda PORT_CPU
    ora #%00000100          ; registres d'E/S visibles
    sta PORT_CPU
    cli

    lda #<car_octets
    sta SRC
    lda #>car_octets
    sta SRC+1
    ldx #0
un_car:
    lda car_codes,x         ; DST = CHARSET + code * 8
    sta DST
    lda #0
    sta DST+1
    asl DST
    rol DST+1
    asl DST
    rol DST+1
    asl DST
    rol DST+1
    lda DST+1
    ora #>CHARSET
    sta DST+1

    ldy #7
car_normal:
    lda (SRC),y
    sta (DST),y
    dey
    bpl car_normal

    lda DST+1               ; code + 128 : 1024 octets plus loin
    ora #$04
    sta DST+1
    ldy #7
car_inverse:
    lda (SRC),y
    eor #$ff
    sta (DST),y
    dey
    bpl car_inverse

    lda SRC
    clc
    adc #8
    sta SRC
    bcc car_suivant
    inc SRC+1
car_suivant:
    inx
    cpx #NB_CARS
    bne un_car
    rts

; ---------------------------------------------
; Couleurs du cadre et du fond, puis jeu de caractères en RAM.
; ---------------------------------------------
regle_video:
    lda #C_BLEU             ; écran entièrement bleu
    sta BORDURE
    sta FOND
    lda #$1f                ; écran $0400, caractères $3800
    sta VIC_D018
    rts

; ---------------------------------------------
; Affiche l'écran de départ : 4 blocs de 250.
; ---------------------------------------------
dessine_ecran:
    jsr vide_ecran          ; montre le titre et efface le résultat dans le bord haut
    ldx #0
copie_ecran:
    lda ecran_codes,x
    sta SCREEN,x
    lda ecran_codes+250,x
    sta SCREEN+250,x
    lda ecran_codes+500,x
    sta SCREEN+500,x
    lda ecran_codes+750,x
    sta SCREEN+750,x
    lda ecran_couleurs,x
    sta COLOR,x
    lda ecran_couleurs+250,x
    sta COLOR+250,x
    lda ecran_couleurs+500,x
    sta COLOR+500,x
    lda ecran_couleurs+750,x
    sta COLOR+750,x
    inx
    cpx #250
    bne copie_ecran
    lda #<textes_plateau
    ldx #>textes_plateau
    jsr ecrit_textes
ecran_pret:                 ; repère utilisé par outils/verifie_ecran.py
    rts

!source "hasard.asm"
!source "saisie.asm"
!source "plateau.asm"
!source "placement.asm"
!source "tir.asm"
!source "ordinateur.asm"
!source "ecrans.asm"
!source "modem.asm"
!source "reseau.asm"
!source "son.asm"
!source "donnees_ecran.asm"
!source "bords.asm"
!source "langue.asm"

fin_programme:
!if fin_programme > SPR_TITRE {
    !error "Le programme atteint les sprites des bords"
}
!if fin_programme > SPRITE {
    !error "Le programme atteint le sprite en $37C0"
}

; Les textes et les records suivent les sprites, les caractères et les variables.
* = TEXTES
!source "langues.asm"
!source "records.asm"
fin_textes:
!if fin_textes > $a000 {
    !error "Les textes atteignent la ROM BASIC"
}
