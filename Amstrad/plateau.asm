; =============================================
; Plateau, bateaux et tableau de bord
;
; vue_bat et vue_marque disent ce que chaque case doit montrer.
; plateau_montre redessine seulement les cases qui changent.
; =============================================

STYLO_JAUNE     equ &C0         ; octets pleins de mode 0
STYLO_CYAN      equ &0C
STYLO_BLANC     equ &CC
STYLO_GRIS      equ &FC

; Écran de jeu : titre, chiffres, lettres, mer et légende.
ecran_jeu:
        call ecran_noir
        xor a
        ld (au_titre),a
        ld hl,aff_bat           ; rien n'est encore montré
        ld de,aff_bat+1
        ld bc,199
        ld (hl),255
        ldir
        ld a,255
        ld (viseur),a
        ld (aff_viseur),a
        ld hl,panneau_etat
        ld b,NB_BATEAUX
.etat
        ld (hl),255
        inc hl
        djnz .etat

        ld a,JAUNE
        ld (couleur),a
        ld a,T_TITRE
        call texte_adresse
        ld e,TITRE_Y
        call texte_centre
        ld a,BLANC
        ld (couleur),a
        ld a,(res_etat)
        or a
        jr z,.chiffres
        ld de,tampon            ; en réseau, sous le titre : le nom de l'adversaire
        ld a,T_CONTRE
        call texte_copie
        ld a,' '
        ld (de),a
        inc de
        ld hl,res_adverse
        call copie_texte
        ld hl,tampon
        ld e,SOUS_TITRE_Y
        call texte_centre
.chiffres
        ld de,(PLATEAU_X+1)*256+18
        ld b,'1'
.chiffre
        push bc
        push de
        ld a,b
        cp '9'+1
        jr z,.dix
        call caractere
        pop de
        pop bc
        ld a,d
        add a,4
        ld d,a
        inc b
        jr .chiffre
.dix
        dec d                   ; "10" occupe toute la case
        ld hl,texte_10
        call texte
        pop de
        pop bc

        ld a,STYLO_BLANC
        ld (petite_couleur),a
        ld de,1*256+PLATEAU_Y+4
        ld a,'A'
.lettre
        push af
        push de
        ld hl,tampon
        ld (hl),a
        inc hl
        ld (hl),0
        dec hl
        call texte_petit
        pop de
        ld a,e
        add a,16
        ld e,a
        pop af
        inc a
        cp 'A'+10
        jr nz,.lettre

        ld hl,textes_panneau    ; octet, ligne, stylo, texte
.texte
        ld a,(hl)
        cp 255
        jr z,.marques
        ld d,a
        inc hl
        ld e,(hl)
        inc hl
        ld a,(hl)
        ld (petite_couleur),a
        inc hl
        ld a,(hl)
        inc hl
        push hl
        push de
        call texte_adresse
        pop de
        call texte_petit
        pop hl
        jr .texte
.marques
        ld a,1
        ld (fond_case),a
        ld bc,CASE_FLAMME*256
        ld de,PANNEAU_X*256+PANNEAU_Y+108
        call .marque
        ld bc,CASE_RATE*256
        ld de,PANNEAU_X*256+PANNEAU_Y+126
        call .marque
        xor a
        ld (fond_case),a
        call vue_vide
        call plateau_montre
        call .bords
        ld hl,rasters_jeu
        ld de,palette_jeu
        ld a,1
        jp ecran_regle
.marque
        push de
        call compose_case
        pop de
        jp montre_case

; Ferme la grille à droite et en bas : les cases ont seulement un trait en haut et à gauche.
.bords
        ld de,(PLATEAU_X+40)*256+PLATEAU_Y
        call adresse_ecran
        ld b,161
.droite
        ld (hl),TRAIT_GAUCHE
        call ligne_suivante
        djnz .droite
        ld de,PLATEAU_X*256+PLATEAU_Y+160
        call adresse_ecran
        ld b,40
.bas
        ld (hl),TRAIT_PLEIN
        inc hl
        djnz .bas
        ret

; Vide la vue : la mer partout.
vue_vide:
        ld hl,vue_bat
        ld de,vue_bat+1
        ld bc,199
        ld (hl),0
        ldir
        ret

; Rend dans HL l'adresse de la case (D, E) d'une table de 100 cases HL. Conserve BC et DE.
adresse_case:
        ld a,e
        add a,a                 ; ligne * 10 + colonne
        add a,a
        add a,e
        add a,a
        add a,d
        add a,l
        ld l,a
        ret nc
        inc h
        ret

; Met un bateau dans la vue : A = numéro, D et E = place, B = sens, C = aspect.
vue_bateau:
        push bc
        push de
        ld e,a
        ld d,0
        ld hl,tailles
        add hl,de
        ld a,(hl)
        ld hl,images_bateaux
        add hl,de
        ld e,(hl)               ; première image
        ld d,a                  ; cases du bateau
        ld a,b
        or a
        ld a,e
        ld hl,1
        jr z,.sens
        add a,CASE_V5-CASE_H5
        ld l,10
.sens
        or c
        ld c,a                  ; image et aspect
        ld b,d
        pop de
        push hl
        ld hl,vue_bat
        call adresse_case
        pop de                  ; pas
.case
        ld (hl),c
        inc c
        add hl,de
        djnz .case
        pop bc
        ret

; Redessine les cases qui ont changé.
plateau_montre:
        ld a,(viseur)           ; l'ancienne et la nouvelle case du viseur sont à refaire
        ld c,a
        ld a,(aff_viseur)
        cp c
        jr z,.meme
        call .oublie
        ld a,c
        call .oublie
        ld a,c
        ld (aff_viseur),a
.meme
        ld hl,vue_bat
        ld de,PLATEAU_X*256+PLATEAU_Y
        ld b,0                  ; numéro de la case
.case
        push hl
        push de
        ld c,(hl)
        ld de,200
        add hl,de               ; aff_bat
        ld a,(hl)
        ld (hl),c
        cp c
        ld de,-100              ; vue_marque
        jr nz,.change_b
        add hl,de
        ld a,(hl)
        ld de,200
        add hl,de
        cp (hl)
        jr z,.pareille
        jr .dessine
.change_b
        add hl,de
        ld a,(hl)
        ld de,200
        add hl,de
.dessine
        ld (hl),a
        push bc
        ld b,a
        call compose_case
        pop bc
        ld a,(viseur)
        cp b
        jr nz,.montre
        push bc
        ld a,CASE_VISEUR
        call compose_case.marque
        pop bc
.montre
        pop de
        push de
        push bc
        call montre_case
        pop bc
.pareille
        pop de
        pop hl
        inc hl
        inc b
        ld a,d
        add a,4
        ld d,a
        cp PLATEAU_X+40
        jr nz,.case
        ld d,PLATEAU_X
        ld a,e
        add a,16
        ld e,a
        cp PLATEAU_Y+160
        jr nz,.case
        ret
; Force le dessin de la case A.
.oublie
        cp 100
        ret nc
        ld e,a
        ld d,0
        ld hl,aff_bat
        add hl,de
        ld (hl),255
        ret

; Montre le viseur en (pos_x, pos_y).
viseur_montre:
        ld a,(pos_x)
        ld d,a
        ld a,(pos_y)
        ld e,a
        ld hl,0
        call adresse_case
        ld a,l
        ld (viseur),a
        jp plateau_montre

; Le viseur disparaît au prochain plateau_montre.
viseur_cache:
        ld a,255
        ld (viseur),a
        ret

; ---------------------------------------------
; Tableau de bord : l'état des cinq bateaux du camp en cours.
; A = 1 : les bateaux en cours de partie, sinon tous intacts.
; ---------------------------------------------
tableau_bord:
        ld c,a
        ld hl,(camp)
        ld de,BAT_RESTE
        add hl,de
        ld b,0                  ; numéro du bateau
.bateau
        push hl
        ld a,(hl)
        ld d,ASPECT_NORMAL
        or a
        jr nz,.intact
        ld a,c
        or a
        jr z,.intact
        ld d,ASPECT_EPAVE
.intact
        ld l,b
        ld h,0
        push de
        ld de,panneau_etat
        add hl,de
        pop de
        ld a,(hl)
        cp d
        jr z,.suivant
        ld (hl),d
        push bc
        ld a,b
        ld c,d
        call .dessine
        pop bc
.suivant
        pop hl
        inc hl
        inc b
        ld a,b
        cp NB_BATEAUX
        jr nz,.bateau
        ret
; Bateau A, aspect C.
.dessine
        ld e,a
        ld d,0
        ld hl,tailles
        add hl,de
        ld b,(hl)
        ld hl,images_bateaux
        add hl,de
        ld a,(hl)
        or c
        ld c,a
        ld hl,places_panneau
        add hl,de
        add hl,de
        ld d,(hl)
        inc hl
        ld e,(hl)
        ld a,1
        ld (fond_case),a
.case
        push bc
        push de
        ld b,0
        call compose_case
        pop de
        push de
        call montre_case
        pop de
        pop bc
        inc c
        ld a,d
        add a,4
        ld d,a
        djnz .case
        xor a
        ld (fond_case),a
        ret

; Porte-avions, croiseur, sous-marin, sous-marin, torpilleur
tailles:        db 5,4,3,3,2
images_bateaux: db CASE_H5,CASE_H4,CASE_H3,CASE_H3,CASE_H2
texte_10:       db "10",0
places_panneau:
        db PANNEAU_X+1,PANNEAU_Y+8,PANNEAU_X+1,PANNEAU_Y+35
        db PANNEAU_X+1,PANNEAU_Y+62,PANNEAU_X+15,PANNEAU_Y+62,PANNEAU_X+1,PANNEAU_Y+89
textes_panneau:
        db PANNEAU_X,PANNEAU_Y,STYLO_BLANC,T_LEGENDE_PA
        db PANNEAU_X,PANNEAU_Y+27,STYLO_BLANC,T_LEGENDE_CR
        db PANNEAU_X,PANNEAU_Y+54,STYLO_BLANC,T_LEGENDE_SM
        db PANNEAU_X,PANNEAU_Y+81,STYLO_BLANC,T_LEGENDE_TO
        db PANNEAU_X+6,PANNEAU_Y+113,STYLO_JAUNE,T_LEGENDE_TOUCHE
        db PANNEAU_X+6,PANNEAU_Y+130,STYLO_CYAN,T_LEGENDE_EAU
        db PANNEAU_X,PANNEAU_Y+143,STYLO_GRIS,T_LEGENDE_STOP
        db PANNEAU_X,PANNEAU_Y+152,STYLO_GRIS,T_LEGENDE_REGLAGES
        db 255
