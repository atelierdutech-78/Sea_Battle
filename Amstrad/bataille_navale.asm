; =============================================
; BATAILLE NAVALE - Amstrad CPC 464 et 6128
; Assembleur Z80, voir outils/assemble.py
;
; Contre l'ordinateur, ou à deux par le serveur. Mêmes règles que les versions C64, Amiga et PC.
; =============================================

        org &0100
        include "constantes.asm"

debut:
        ld (depart_pile),sp
        ld hl,variables         ; tout à zéro
        ld de,variables+1
        ld bc,fin_variables-variables-1
        ld (hl),0
        ldir
        ld hl,(depart_pile)
        ld (pile_depart),hl
        call systeme_ouvre
        call prepare_tables
        ld a,LANGUE_DEPART
        ld (langue),a
        call change_langue
        ld hl,1
        ld (alea),hl
        ld hl,rec_vide          ; tableau des records vide
        ld de,rec_image
        ld bc,4
        ldir
        call systeme_prend
        ld (pile_titre),sp
        call ecran_langue
; ESC ramène ici, quel que soit l'appelant.
retour_titre:
        ld sp,(pile_titre)
        call son_coupe
        call ecran_titre        ; A = 0 pour jouer, 1 pour quitter, 2 pour le réseau
        or a
        jr z,partie
        dec a
        jp z,systeme_quitte
        call reseau_jeu
        jr retour_titre
partie:
        call ecran_jeu
        xor a                   ; premier bateau en A1, horizontal
        ld (pos_x),a
        ld (pos_y),a
        ld (dir),a
        call place_joueur
        ld a,CAMP_ORDI
        call place_hasard
        call prepare_partie
        call records_commence
.tours
        call tour_joueur
        ld c,CAMP_ORDI
        ld a,(camp_ordi+TOTAL)
        or a
        jr z,.finie
        call tour_ordi
        ld c,CAMP_JOUEUR
        ld a,(camp_joueur+TOTAL)
        or a
        jr nz,.tours
.finie
        ld a,c                  ; camp du perdant
        push af
        call records_ajoute
        pop af
        call ecran_fin
        jr partie

depart_pile:    dw 0

        include "systeme.asm"
        include "graphique.asm"
        include "son.asm"
        include "saisie.asm"
        include "hasard.asm"
        include "plateau.asm"
        include "placement.asm"
        include "tir.asm"
        include "ordinateur.asm"
        include "modem.asm"
        include "reseau.asm"
        include "ecrans.asm"
        include "records.asm"
        include "graphismes.asm"        ; fichiers calculés par outils/construit.py
        include "textes.asm"
        include "sons.asm"
cases:          incbin "cases.bin"
image_titre:    incbin "titre.rle"
fin_programme:
        include "variables.asm"
