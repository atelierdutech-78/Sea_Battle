; =============================================
; Tour de l'ordinateur
;
; Pour choisir, il lit seulement "connu" : ses propres tirs et leurs
; résultats. Il ne lit jamais la flotte du joueur.
;
; Chaque case non jouée reçoit une note. Il tire au hasard parmi les
; cases qui ont la meilleure note :
;   1  chasse, (colonne + ligne) impair
;   2  chasse, (colonne + ligne) pair
;   3  poursuite, voisine d'une case touchée
;   4  poursuite, au bout de deux cases touchées alignées
;   5  comme 4, à côté de la dernière case touchée
; =============================================

DELAI_VISE      equ 35          ; trames : viseur montré avant le tir
DELAI_RESULTAT  equ 60

tour_ordi:
        ld hl,(pos_x)           ; pos_x et pos_y servent aussi à l'ordinateur
        ld (sauve_x),hl
        ld bc,CAMP_JOUEUR*256+1
        call montre_camp
        ld a,T_VISE
        call texte_adverse
        call affiche_texte
.joue
        call choisit_adverse
        call viseur_montre
        ld a,DELAI_VISE
        call pause
        call ia_tire
        call montre_tir
        ld bc,CAMP_JOUEUR*256+1
        call montre_camp
        call viseur_montre      ; montre encore la case jouée
        call ordi_message
        ld a,DELAI_RESULTAT
        call pause
        call confirme_tir
        ld a,(ia_resultat)
        cp TIR_EAU
        jr z,.fin
        ld a,(camp_joueur+TOTAL)
        or a
        jr nz,.joue
.fin
        ld hl,(sauve_x)
        ld (pos_x),hl
        ret

; Affiche la case jouée et le résultat, par exemple "D10 : TOUCHÉ !".
ordi_message:
        ld a,(ia_resultat)
        cp TIR_COULE
        jr nz,.simple
        ld a,(tir_num)
        ld hl,msg_o_coule
        call texte_table_a
        jr .affiche
.simple
        cp TIR_EAU
        ld a,T_O_EAU
        jr z,.eau
        ld a,T_O_TOUCHE
.eau
        call texte_adverse
.affiche
        call texte_adresse      ; les 4 premiers caractères reçoivent la case
        ld a,(pos_y)
        add a,'A'
        ld (hl),a
        inc hl
        ld a,(pos_x)
        cp 9
        jr z,.dix
        add a,'1'
        ld (hl),a
        jr .montre
.dix
        ld (hl),'1'
        inc hl
        ld (hl),'0'
.montre
        ld hl,tampon_texte
        jp affiche_msg

; ---------------------------------------------
; Choisit une case et la rend dans pos_x, pos_y.
; ---------------------------------------------
ia_choisit:
        xor a
        ld (ia_max),a
        ld (ia_nb),a
        ld (pos_y),a
        ld a,13
        ld (ia_case),a
.ligne
        xor a
        ld (pos_x),a
.colonne
        ld a,(ia_case)
        call lit_connu
        or a
        jr nz,.suivante
        call ia_evalue
        ld b,a
        ld hl,ia_max
        cp (hl)
        jr c,.suivante
        jr z,.ajoute
        ld (hl),b               ; meilleure note : la liste repart de zéro
        xor a
        ld (ia_nb),a
.ajoute
        ld hl,ia_nb
        ld e,(hl)
        inc (hl)
        ld d,0
        ld hl,candidats
        add hl,de
        ld a,(ia_case)
        ld (hl),a
.suivante
        ld hl,ia_case
        inc (hl)
        ld hl,pos_x
        inc (hl)
        ld a,(hl)
        cp 10
        jr nz,.colonne
        ld hl,ia_case           ; saute le bord
        inc (hl)
        inc (hl)
        ld hl,pos_y
        inc (hl)
        ld a,(hl)
        cp 10
        jr nz,.ligne

        ld hl,ia_nb
.rang
        call octet_hasard       ; nombre de 0 à ia_nb - 1
        and 127
        cp (hl)
        jr nc,.rang
        ld hl,candidats
        call texte_table_a
        sub 13
        ld b,0
.divise
        cp 12
        jr c,.fini
        sub 12
        inc b
        jr .divise
.fini
        ld (pos_x),a
        ld a,b
        ld (pos_y),a
        ret

; Rend dans A l'octet A de connu. Conserve BC et DE.
lit_connu:
        ld hl,connu
        add a,l
        ld l,a
        ld a,h
        adc a,0
        ld h,a
        ld a,(hl)
        ret

; Rend dans A la note de la case ia_case (pos_x, pos_y).
ia_evalue:
        ld a,(pos_x)
        ld b,a
        ld a,(pos_y)
        add a,b
        rra
        ld a,2
        sbc a,0                 ; impair : 1
        ld (ia_note),a
        ld de,ecarts
        ld b,4
.direction
        ld a,(de)
        inc de
        ld c,a                  ; écart
        ld a,(ia_case)
        add a,c
        push af                 ; case voisine
        call lit_connu
        cp CONNU_TOUCHE
        jr nz,.passe
        ld a,3
        ld (ia_essai),a
        pop af
        push af
        add a,c
        call lit_connu
        cp CONNU_TOUCHE
        jr nz,.compare
        ld hl,ia_essai
        inc (hl)
        pop af
        push af
        ld hl,ia_dernier
        cp (hl)
        jr nz,.compare
        ld hl,ia_essai
        inc (hl)
.compare
        ld a,(ia_essai)
        ld hl,ia_note
        cp (hl)
        jr c,.passe
        ld (hl),a
.passe
        pop af
        djnz .direction
        ld a,(ia_note)
        ret

; ---------------------------------------------
; Tire en (pos_x, pos_y) et retient le résultat, rendu aussi dans A.
; ---------------------------------------------
ia_tire:
        ld a,CAMP_JOUEUR
        call choisit_camp
        call tire
        ld (ia_resultat),a
        ld a,(pos_x)
        ld d,a
        ld a,(pos_y)
        ld e,a
        call case_connu         ; HL = case dans connu, A = index
        ld c,a
        ld a,(ia_resultat)
        cp TIR_EAU
        jr z,.eau
        cp TIR_COULE
        jr z,.coule
        ld (hl),CONNU_TOUCHE
        ld hl,ia_dernier
        ld (hl),c
        ret
.eau
        ld (hl),CONNU_EAU
        ret
; Un bateau coulé est montré en entier : ses cases sont connues.
.coule
        ld a,(tir_num)
        ld c,a
        ld b,0
        ld hl,tailles
        add hl,bc
        ld a,(hl)
        push af
        ld hl,camp_joueur+BAT_X
        add hl,bc
        ld bc,5
        ld d,(hl)
        add hl,bc
        ld e,(hl)
        add hl,bc
        ld a,(hl)               ; sens
        ld c,1
        or a
        jr z,.sens
        ld c,12
.sens
        call case_connu
        pop af
.case
        ld (hl),CONNU_COULE
        add hl,bc
        dec a
        jr nz,.case
        ld a,TIR_COULE
        ret

; Case (D, E) dans connu : adresse HL, index A = (E + 1) * 12 + D + 1. Conserve BC.
case_connu:
        ld a,e
        inc a
        ld l,a
        add a,a
        add a,l                 ; * 3
        add a,a
        add a,a
        add a,d
        inc a
        push af
        call lit_connu
        pop af
        ret

; Droite, gauche, bas, haut
ecarts:         db 1,-1,12,-12
; Les 4 premiers caractères du texte reçoivent la case, de A1 à J10.
msg_o_coule:    db T_O_COULE_PA,T_O_COULE_CR,T_O_COULE_SM,T_O_COULE_SM,T_O_COULE_TO
