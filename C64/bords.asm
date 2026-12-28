; =============================================
; Bords haut et bas ouverts : titre et message
;
; Trois interruptions de trame par image :
;   ligne 8   : titre et résultat, 8 sprites dans le bord haut
;   ligne 69  : viseur du jeu, dessin du message, puis horloge et clavier
;   ligne 242 : message, 8 sprites dans le bord bas, et ouverture du bord
; Le message reste écrit en ligne 24, en bleu sur bleu. Les sprites le copient.
; =============================================

SPR_TITRE   = $33c0         ; 8 blocs de 64 octets
SPR_MSG     = SPR_TITRE+$200
VIDE_VIC    = $3fff         ; octet que le VIC affiche dans les bords ouverts
VEC_IRQ     = $0314
CIA1_ICR    = $dc0d
VIC_IRQ     = $d019
VIC_IRQ_OUI = $d01a
LIGNE_TITRE = 8
LIGNE_JEU   = 69
SPR_INFO    = 39            ; le résultat occupe les lignes 13 à 20 des sprites du titre
LIGNE_BAS   = 242
MSG_COLS    = 24            ; caractères par ligne de message
TITRE_COLS  = 24

bords_installe:
    lda #0
    tax
bords_efface:
    sta SPR_TITRE,x
    sta SPR_TITRE+$100,x
    sta SPR_TITRE+$200,x
    sta SPR_TITRE+$300,x
    inx
    bne bords_efface
    jsr bords_titre

    lda VIDE_VIC            ; appartient aussi au caractère 255
    sta bord_octet
    sei
    lda #$7f                ; l'interruption du CIA retarderait l'ouverture
    sta CIA1_ICR
    lda CIA1_ICR
    lda VEC_IRQ
    sta bord_ancien
    lda VEC_IRQ+1
    sta bord_ancien+1
    lda #<bord_irq
    sta VEC_IRQ
    lda #>bord_irq
    sta VEC_IRQ+1
    lda #0
    sta bord_phase
    lda #LIGNE_JEU
    sta VIC_RASTER
    lda #$1b
    sta VIC_D011
    lda #1
    sta VIC_IRQ_OUI
    sta VIC_IRQ
    cli
    rts

; Dessine dans les sprites le titre de la langue en cours.
bords_titre:
    lda #T_TITRE
    jsr texte_adresse
    sta COUL                ; bord_car utilise SRC et DST
    stx COUL+1
    ldx #0
bords_titre_car:
    lda bord_dst_lo,x
    sta DST
    lda bord_dst_hi,x
    sec
    sbc #>(SPR_MSG-SPR_TITRE)
    sta DST+1
    txa
    tay
    lda (COUL),y
    and #$3f
    jsr bord_car
    inx
    cpx #TITRE_COLS
    bne bords_titre_car
    rts

bord_irq:
    lda #1
    sta VIC_IRQ
    lda bord_phase
    beq bord_jeu
    cmp #1
    bne bord_autre
    jmp bord_bas
bord_autre:
    jmp bord_haut

; Place 8 sprites côte à côte, de couleur A. Conserve X.
bord_huit:
!for N = 0 to 7
    sta SPR0_COUL+N
!end
!for N = 0 to 7
    lda #(88+24*N)&255
    sta SPR0_X+2*N
!end
    lda #%10000000
    sta SPR_X_HAUT
    rts

; --- Ligne 69 ---
bord_jeu:
    lda bord_octet
    sta VIDE_VIC
    lda viseur_x
    sta SPR0_X
    lda viseur_y_vic
    sta SPR0_Y
    lda #0
    sta SPR_X_HAUT
    sta SPR_DOUBLE_X
    sta SPR_DOUBLE_Y
    lda #C_BLANC
    sta SPR0_COUL
    lda #SPRITE/64
    sta PTR_SPRITE0
    lda viseur_actif
    sta SPR_ACTIFS
    inc bord_phase
    lda #LIGNE_BAS
    sta VIC_RASTER
    lda bord_sale
    beq bord_horloge
    jsr bord_message
bord_horloge:
    jmp (bord_ancien)       ; horloge et clavier du KERNAL

; --- Ligne 242 ---
bord_bas:
    lda #0
    sta VIDE_VIC
    lda #255
!for N = 0 to 7
    sta SPR0_Y+2*N
!end
    sta SPR_ACTIFS
    lda #C_CYAN
    jsr bord_huit
!for N = 0 to 7
    lda #SPR_MSG/64+N
    sta PTR_SPRITE0+N
!end
    inc bord_phase
    lda #LIGNE_TITRE
    sta VIC_RASTER
bord_attend:                ; 24 lignes demandées entre les lignes 248 et 250 :
    bit VIC_D011            ; le VIC ne ferme plus le bord
    bmi bord_ouvre          ; ligne 256 passée : n'attend pas l'image suivante
    lda VIC_RASTER
    cmp #248
    bcc bord_attend
bord_ouvre:
    lda #$13
    sta VIC_D011
    jmp $ea81

; --- Ligne 8 ---
bord_haut:
    lda #$1b
    sta VIC_D011
    lda #22                 ; titre en lignes 23 à 30, résultat en lignes 36 à 43
!for N = 0 to 7
    sta SPR0_Y+2*N
!end
    lda #C_JAUNE
    jsr bord_huit
!for N = 0 to 7
    lda #SPR_TITRE/64+N
    sta PTR_SPRITE0+N
!end
    lda bord_titre
    sta SPR_ACTIFS
    lda #0
    sta bord_phase
    lda #LIGNE_JEU
    sta VIC_RASTER
    jmp $ea81

; Copie les colonnes 8 à 31 de la ligne 1 dans les sprites du titre.
bord_resultat:
    ldx #MSG_COLS-1
resultat_car:
    lda bord_dst_lo,x
    clc
    adc #SPR_INFO
    sta DST
    lda bord_dst_hi,x
    sbc #>(SPR_MSG-SPR_TITRE)-1 ; retenue nulle
    sta DST+1
    lda SCREEN+40+8,x
    jsr bord_car
    dex
    bpl resultat_car
    rts

; ---------------------------------------------
; Copie le message de la ligne 24 dans les sprites, en 3 trames :
; attente, première ligne, seconde ligne.
; ---------------------------------------------
bord_message:
    dec bord_sale
    lda bord_sale
    cmp #2
    beq bord_msg_fin
    lda SRC
    pha
    lda SRC+1
    pha
    lda DST
    pha
    lda DST+1
    pha
    lda bord_sale
    beq bord_seconde
    jsr bord_coupe
    lda #0
    sta bord_index
    sta bord_decale
    lda bord_long1
    jmp bord_dessine
bord_seconde:
    lda bord_debut2
    sta bord_index
    lda #33                 ; 11 points plus bas
    sta bord_decale
    lda bord_long2
bord_dessine:
    jsr bord_ligne
    pla
    sta DST+1
    pla
    sta DST
    pla
    sta SRC+1
    pla
    sta SRC
bord_msg_fin:
    rts

; Coupe le message en deux lignes de 24 caractères au plus :
; après "!" ou deux espaces si possible, sinon au dernier espace.
bord_coupe:
    lda #0
    sta bord_long2
    ldx #40
coupe_fin:
    dex
    bmi coupe_vide
    lda SCREEN+24*40,x
    cmp #32
    beq coupe_fin
coupe_vide:
    inx
    stx bord_long1
    cpx #MSG_COLS+1
    bcc coupe_ok
    stx bord_total
    txa                     ; coupure minimale : le reste doit tenir
    sbc #MSG_COLS+1
    cmp #9
    bcs coupe_min
    lda #9
coupe_min:
    sta bord_min
    ldx #MSG_COLS
coupe_cherche:
    lda SCREEN+24*40,x
    cmp #32
    bne coupe_moins
    lda SCREEN+24*40-1,x
    cmp #32
    beq coupe_ici
    cmp #33
    beq coupe_ici
coupe_moins:
    dex
    cpx bord_min
    bcs coupe_cherche
    ldx #MSG_COLS
coupe_espace:
    lda SCREEN+24*40,x
    cmp #32
    beq coupe_ici
    dex
    bne coupe_espace
    ldx #MSG_COLS
coupe_ici:
    stx bord_debut2
    stx bord_long1
coupe_suite:                ; saute les espaces de la seconde ligne
    ldx bord_debut2
    lda SCREEN+24*40,x
    cmp #32
    bne coupe_reste
    inc bord_debut2
    bne coupe_suite
coupe_reste:
    lda bord_total
    sec
    sbc bord_debut2
    cmp #MSG_COLS+1
    bcc coupe_long
    lda #MSG_COLS
coupe_long:
    sta bord_long2
coupe_bout:                 ; retire les espaces en fin de première ligne
    ldx bord_long1
    lda SCREEN+24*40-1,x
    cmp #32
    bne coupe_ok
    dec bord_long1
    bne coupe_bout
coupe_ok:
    rts

; Dessine A caractères à partir de bord_index, centrés sur 24 colonnes.
bord_ligne:
    sta bord_nb
    lda #MSG_COLS
    sec
    sbc bord_nb
    lsr
    sta bord_marge
    ldx #0
ligne_car:
    lda bord_dst_lo,x
    clc
    adc bord_decale
    sta DST
    lda bord_dst_hi,x
    sta DST+1
    lda bord_marge
    beq ligne_texte
    dec bord_marge
    bpl ligne_espace        ; toujours pris
ligne_texte:
    lda bord_nb
    beq ligne_espace
    dec bord_nb
    ldy bord_index
    inc bord_index
    lda SCREEN+24*40,y
    jmp ligne_code
ligne_espace:
    lda #32
ligne_code:
    jsr bord_car
    inx
    cpx #MSG_COLS
    bne ligne_car
    rts

; Copie le caractère A dans le sprite, à partir de DST. Conserve X.
bord_car:
    sta SRC
    lda #0
    asl SRC
    rol
    asl SRC
    rol
    asl SRC
    rol
    ora #>CHARSET
    sta SRC+1
    ldy #0
car_octet:
    lda (SRC),y
    sta (DST),y
    inc DST                 ; avec Y, avance de 3 octets : une ligne de sprite
    inc DST
    iny
    cpy #8
    bne car_octet
    rts

bord_dst_lo:
!for N = 0 to 7
    !byte <(SPR_MSG+64*N), <(SPR_MSG+64*N+1), <(SPR_MSG+64*N+2)
!end
bord_dst_hi:
!for N = 0 to 7
    !byte >(SPR_MSG+64*N), >(SPR_MSG+64*N+1), >(SPR_MSG+64*N+2)
!end
