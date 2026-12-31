; =============================================
; Textes, cases et images
; =============================================

; Rend dans HL l'adresse de l'octet D, ligne E. Conserve BC et DE.
adresse_ecran:
        ld a,e
        and &F8                 ; rangée * 8
        ld l,a
        ld h,0
        push de
        add hl,hl               ; * 16
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl               ; * 64
        add hl,de               ; * 80
        pop de
        ld a,l
        add a,d
        ld l,a
        ld a,h
        adc a,0
        ld h,a
        ld a,e
        and 7
        add a,a
        add a,a
        add a,a
        or &C0
        or h
        ld h,a
        ret

; HL = même octet, ligne suivante. Conserve BC et DE.
ligne_suivante:
        ld a,h
        add a,8
        ld h,a
        ret nc
        ld a,l
        add a,80
        ld l,a
        ld a,h
        adc a,&C0
        ld h,a
        ret

; ---------------------------------------------
; Textes. Un code de 128 à 255 remplace deux codes.
; ---------------------------------------------

; Rend dans HL le texte A de la langue en cours, décompressé dans tampon_texte.
texte_adresse:
        ld de,tampon_texte
        call texte_copie
        ld hl,tampon_texte
        ret

; Écrit le texte A en DE. Laisse DE sur le 0 final. Conserve BC.
texte_copie:
        push bc
        ld l,a
        ld h,0
        add hl,hl
        ld bc,(texte_table)
        add hl,bc
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
.code
        ld a,(hl)
        inc hl
        call .ecrit
        or a
        jr nz,.code
        dec de
        pop bc
        ret
.ecrit
        cp 128
        jr nc,.paire
        ld (de),a
        inc de
        ret
.paire
        push hl
        add a,a                 ; (code - 128) * 2
        ld l,a
        ld h,0
        ld bc,paires
        add hl,bc
        ld a,(hl)
        inc hl
        push hl
        call .ecrit
        pop hl
        ld a,(hl)
        call .ecrit
        pop hl
        ld a,1
        ret

; Copie le texte HL en DE. Laisse DE sur le 0 final.
copie_texte:
        ld a,(hl)
        ld (de),a
        or a
        ret z
        inc hl
        inc de
        jr copie_texte

; Longueur du texte HL dans A. Conserve HL et DE.
longueur:
        push hl
        ld b,0
.car
        ld a,(hl)
        inc hl
        or a
        jr z,.fin
        inc b
        jr .car
.fin
        pop hl
        ld a,b
        ret

; Mode 1 : écrit le texte HL au centre de la ligne E, dans la couleur "couleur".
texte_centre:
        call longueur
        neg
        add a,40
        ld d,a                  ; (40 - longueur) / 2 caractères de 2 octets
; Mode 1 : écrit le texte HL à l'octet D, ligne E.
texte:
        ld a,(hl)
        inc hl
        or a
        ret z
        push hl
        push de
        call caractere
        pop de
        pop hl
        inc d
        inc d
        jr texte

; Mode 1 : écrit le caractère A à l'octet D, ligne E.
caractere:
        sub 32
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld bc,police
        add hl,bc
        push hl
        call adresse_ecran
        pop de
        ld a,(couleur)
        ld c,a
        ld b,8
.ligne
        push bc
        ld a,(de)
        and &F0                 ; moitié gauche : un demi-octet par stylo
        ld b,a
        rrca
        rrca
        rrca
        rrca
        or b
        and c
        ld (hl),a
        inc hl
        ld a,(de)
        and &0F
        ld b,a
        rlca
        rlca
        rlca
        rlca
        or b
        and c
        ld (hl),a
        dec hl
        inc de
        call ligne_suivante
        pop bc
        djnz .ligne
        ret

; Mode 0 : écrit le texte HL à l'octet D, ligne E, en lettres de 4 points.
texte_petit:
        ld a,(hl)
        inc hl
        or a
        ret z
        push hl
        push de
        sub 32
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld bc,petits
        add hl,bc
        push hl
        call adresse_ecran
        pop de
        ld a,(petite_couleur)
        ld c,a
        ld b,8
.ligne
        push bc
        ld a,(de)
        ld b,a
        xor a
        bit 2,b
        jr z,.un
        or &AA                  ; point de gauche
.un
        bit 1,b
        jr z,.deux
        or &55
.deux
        and c
        ld (hl),a
        inc hl
        xor a
        bit 0,b
        jr z,.trois
        ld a,&AA
.trois
        and c
        ld (hl),a
        dec hl
        inc de
        call ligne_suivante
        pop bc
        djnz .ligne
        pop de
        pop hl
        inc d
        inc d
        jr texte_petit

; Écrit une liste de textes HL : octet, ligne, couleur, texte ; 255 = fin.
ecrit_textes:
        ld a,(hl)
        cp 255
        ret z
        ld d,a
        inc hl
        ld e,(hl)
        inc hl
        ld a,(hl)
        ld (couleur),a
        inc hl
        ld a,(hl)
        inc hl
        push hl
        push de
        call texte_adresse
        pop de
        call texte
        pop hl
        jr ecrit_textes

; Efface C lignes entières à partir de la ligne E.
efface_lignes:
        ld d,0
        call adresse_ecran
.ligne
        push hl
        push bc
        ld d,h
        ld e,l
        inc de
        ld bc,79
        ld (hl),0
        ldir
        pop bc
        pop hl
        call ligne_suivante
        dec c
        jr nz,.ligne
        ret

; ---------------------------------------------
; Message du bas
; ---------------------------------------------
affiche_texte:                  ; texte numéro A
        ld (msg_num),a
        call texte_adresse
affiche_msg:                    ; texte HL
        push hl
        ld e,MSG_Y
        ld c,8
        call efface_lignes
        pop hl
        ld a,BLANC
        ld (couleur),a
        ld e,MSG_Y
        jp texte_centre

; ---------------------------------------------
; Cases du plateau : 4 octets sur 16 lignes
; ---------------------------------------------

; Rend dans HL l'image de la case A.
image_case:
        ld l,0                  ; A * 64
        srl a
        rr l
        srl a
        rr l
        ld h,a
        ld de,cases
        add hl,de
        ret

; Prépare la case dans tampon_case : fond, bateau C (avec son aspect), marque B.
compose_case:
        push bc
        ld a,(fond_case)
        or a
        jr nz,.noir
        ld hl,cases             ; la mer est la première image
        ld de,tampon_case
        ld bc,64
        ldir
        jr .bateau
.noir
        ld hl,tampon_case
        ld de,tampon_case+1
        ld bc,63
        ld (hl),0
        ldir
.bateau
        pop bc
        push bc
        ld a,c
        or a
        call nz,.pose
        pop bc
        ld a,b
        or a
        ret z
; Pose l'image A (bits 0 à 4 ou plus) sur tampon_case. Les bits 5 et 6 d'un bateau donnent l'aspect.
.marque
        call image_case
        ld b,aspects/256
        jr .dessine
.pose
        ld c,a
        and 31
        call image_case
        ld a,c
        rlca
        rlca
        rlca
        and 3
        add a,aspects/256
        ld b,a
.dessine
        ld de,tampon_case
        ld a,64
.octet
        push af
        ld a,(hl)
        or a
        jr z,.vide              ; deux points transparents
        push hl
        ld l,a
        ld h,masques/256
        ld c,a
        ld a,(de)
        and (hl)                ; points du fond à garder
        ld l,a
        ld a,(bc)               ; couleur selon l'aspect
        or l
        ld (de),a
        pop hl
.vide
        inc hl
        inc de
        pop af
        dec a
        jr nz,.octet
        ret

; Montre tampon_case à l'octet D, ligne E.
montre_case:
        call adresse_ecran
        ex de,hl
        ld hl,tampon_case
        ld b,16
.ligne
        push bc
        push de
        ldi
        ldi
        ldi
        ldi
        pop de
        ex de,hl
        call ligne_suivante
        ex de,hl
        pop bc
        djnz .ligne
        ret

; ---------------------------------------------
; Tables calculées au départ
; ---------------------------------------------
prepare_tables:
        ld hl,masques           ; points à garder : ceux où l'octet est transparent
.masque
        ld c,0
        ld a,l
        and &AA
        jr nz,.gauche
        ld c,&AA
.gauche
        ld a,l
        and &55
        jr nz,.droite
        ld a,c
        or &55
        ld c,a
.droite
        ld (hl),c
        inc l
        jr nz,.masque

        ld de,echanges          ; une table de couleurs par aspect
        ld h,aspects/256
        ld b,4
.aspect
        push bc
        ld l,0
.octet
        ld c,l                  ; C = octet d'origine
        push hl
        ld h,0
        ld a,c                  ; point de gauche
        rrca
        call .stylo
        call .change
        call octet_stylo
        and &AA
        ld h,a
        ld a,c
        call .stylo
        call .change
        call octet_stylo
        and &55
        or h
        pop hl
        ld (hl),a
        inc l
        jr nz,.octet
        inc h
        push hl
        ld hl,16
        add hl,de
        ex de,hl
        pop hl
        pop bc
        djnz .aspect

        ld hl,petite_police     ; petite police : code, puis huit lignes
.petite
        ld a,(hl)
        or a
        ret z
        inc hl
        push hl
        call place_petit
        pop hl
        ld bc,8
        ldir
        jr .petite

; Stylo du point de droite de l'octet A : bits 6, 2, 4 et 0. Rendu dans A. Conserve C, DE et HL.
.stylo
        ld b,a
        xor a
        bit 0,b
        jr z,.s1
        or 8
.s1
        bit 4,b
        jr z,.s2
        or 4
.s2
        bit 2,b
        jr z,.s3
        or 2
.s3
        bit 6,b
        ret z
        or 1
        ret
; Stylo de remplacement dans la table DE.
.change
        push hl
        ld l,a
        ld h,0
        add hl,de
        ld a,(hl)
        pop hl
        ret

; Adresse DE de la petite lettre A.
place_petit:
        sub 32
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,petits
        add hl,de
        ex de,hl
        ret

; Octet de mode 0 rempli du stylo A. Conserve C, DE et HL.
octet_stylo:
        ld b,a
        xor a
        rr b
        jr nc,.b1
        or &C0
.b1
        rr b
        jr nc,.b2
        or &0C
.b2
        rr b
        jr nc,.b3
        or &30
.b3
        rr b
        ret nc
        or &03
        ret

; Couleurs d'un bateau : normal, permis, refusé, épave.
echanges:
        db 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
        db 0,3,2,3,4,5,6,1,11,9,10,11,12,13,14,15
        db 0,1,2,11,4,5,6,10,9,9,10,11,12,13,14,15
        db 0,11,2,10,4,5,6,9,15,9,10,11,12,13,14,15

; Décompresse l'image HL sur l'écran, ligne par ligne. Voir rle dans genere_graphismes.py.
image_ecran:
        ld de,0                 ; D = octet, E = ligne
        push hl
        call adresse_ecran
        ld (.place),hl
        pop hl
        ld c,80                 ; octets restants de la ligne
        ld de,(.place)
.bloc
        ld a,(hl)
        inc hl
        cp 255
        ret z
        cp 128
        jr nc,.repete
        inc a
        ld b,a
.libre
        ld a,(hl)
        inc hl
        call .octet
        djnz .libre
        jr .bloc
.repete
        sub 125
        ld b,a
        ld a,(hl)
        inc hl
.pareil
        call .octet
        djnz .pareil
        jr .bloc
.octet
        ld (de),a
        inc de
        dec c
        ret nz
        ld c,80
        push af
        push hl
        ld hl,(.place)
        call ligne_suivante
        ld (.place),hl
        ex de,hl
        pop hl
        pop af
        ret
.place: dw 0
