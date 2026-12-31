; =============================================
; Tirs, viseur et vues du plateau
; =============================================

DELAI_TOUR      equ 45          ; trames d'attente après un tir à l'eau

; Efface les tirs et remet les compteurs des deux camps au départ.
prepare_partie:
        xor a
        ld (ia_dernier),a
        ld hl,connu
        ld de,connu+1
        ld bc,TAILLE_CONNU-1
        ld (hl),a
        ldir
        ld hl,camp_joueur
        call .camp
        ld hl,camp_ordi
        call .camp
        ld a,4                  ; viseur au centre
        ld (pos_x),a
        ld (pos_y),a
        ret
.camp
        push hl
        ld de,TIRS
        add hl,de
        ld d,h
        ld e,l
        inc de
        ld bc,99
        ld (hl),0
        ldir
        pop hl
        ld de,BAT_RESTE
        add hl,de
        ex de,hl
        ld hl,tailles
        ld bc,NB_BATEAUX
        ldir
        ld a,17
        ld (de),a               ; TOTAL suit BAT_RESTE
        ret

; Adresse HL de la case (pos_x, pos_y) dans la flotte du camp en cours.
case_visee:
        ld a,(pos_x)
        ld d,a
        ld a,(pos_y)
        ld e,a
        ld hl,(camp)
        jp adresse_case

; Tire en (pos_x, pos_y) sur le camp en cours.
; Rend TIR_REFUSE, TIR_EAU, TIR_TOUCHE ou TIR_COULE dans A.
tire:
        call case_visee
        ld b,(hl)               ; 0 ou numéro du bateau
        ld de,TIRS
        add hl,de
        ld a,(hl)
        or a
        ld a,TIR_REFUSE
        ret nz
        ld a,b
        or a
        jr nz,.touche
        ld (hl),1
        ld a,TIR_EAU
        ret
.touche
        ld (hl),2
        dec a
        ld (tir_num),a
        ld e,a
        ld d,0
        ld bc,TOTAL
        call champ_camp
        dec (hl)
        ld bc,BAT_RESTE
        call champ_camp
        add hl,de
        dec (hl)
        ld a,TIR_TOUCHE
        ret nz
        inc a
        ret

; Son et animation du tir en (pos_x, pos_y). A = TIR_EAU, TIR_TOUCHE ou TIR_COULE.
montre_tir:
        push af
        ld hl,sons_tir-1
        call texte_table_a
        call joue_son
        pop af
        ld bc,CASE_GERBE*256+NB_GERBE
        cp TIR_EAU
        jr z,.choisie
        ld bc,CASE_EXPLOSION*256+NB_EXPLOSION
        ld hl,eclair            ; la bordure clignote : rouge, plus longtemps pour un naufrage
        ld (hl),12
        cp TIR_COULE
        jr nz,.court
        ld (hl),40
.court
        ld a,&4C
        ld (eclair_encre),a
.choisie
        ld a,(sans_tir)
        or a
        jr nz,.fixe
        call viseur_cache
        ld a,(pos_x)
        ld d,a
        ld a,(pos_y)
        ld e,a
        ld hl,vue_marque
        call adresse_case
.image
        ld (hl),b
        push hl
        push bc
        call plateau_montre
        ld a,4
        call pause
        pop bc
        pop hl
        inc b
        dec c
        jr nz,.image
        ret
.fixe
        xor a
        ld (eclair),a
        ret

; ---------------------------------------------
; Tour du joueur : rend la main après un tir à l'eau
; ou quand toute la flotte adverse est coulée.
; ---------------------------------------------
tour_joueur:
.debut
        call montre_tirs
        call oublie_saisie      ; oublie les touches frappées pendant l'attente
        ld a,T_A_VOUS
        call affiche_texte
.vise
        call viseur_montre
.attend
        call attend_action
        cp ACT_VALIDE
        jr z,.tire
        cp ACT_HASARD
        jr z,.attend
        call action_vue
        jr c,.flotte
        cp ACT_HORIZ
        jr nc,.attend
        call applique_action
        ld bc,9*256+9
        call borne_xy
        jr .vise
.flotte
        call regarde_flotte
        jr .debut
.tire
        ld a,CAMP_ORDI
        call choisit_camp
        call tire_adverse
        or a
        jr z,.refuse
        push af
        call montre_tir
        call montre_tirs
        pop af
        cp TIR_EAU
        jr z,.eau
        cp TIR_COULE
        jr z,.coule
        ld a,T_TOUCHE
        call affiche_texte
        jr .vise
.refuse
        ld a,SON_REFUS
        call joue_son
        ld a,T_DEJA
        call affiche_texte
        jr .attend
.coule
        ld a,(tir_num)
        ld hl,msg_coule
        call texte_table_a
        call affiche_texte
        ld a,(camp_ordi+TOTAL)
        or a
        jr nz,.vise
        ld a,80
        jp pause
.eau
        ld a,T_EAU
        call texte_adverse
        call affiche_texte
        ld a,DELAI_TOUR
        jp pause

; En réseau, le texte de l'adversaire est cinq rangs plus loin que celui de l'ordinateur.
texte_adverse:
        ld b,a
        ld a,(res_etat)
        or a
        ld a,b
        ret z
        add a,T_R_EAU-T_EAU
        ret

; ---------------------------------------------
; Vues
; ---------------------------------------------

; Retenue à 1 si l'action A demande de changer de vue. Conserve A.
action_vue:
        cp ACT_TOURNE
        scf
        ret z
        cp ACT_HORIZ
        jr z,.feu
        cp ACT_VERT
        jr z,.feu
.non
        or a
        ret
.feu
        ld b,a
        ld a,(valeur)           ; feu tenu : seul le premier geste compte
        or a
        ld a,b
        jr nz,.non
        scf
        ret

; Montre la flotte du joueur jusqu'au prochain changement de vue.
regarde_flotte:
        ld bc,CAMP_JOUEUR*256+1
        call montre_camp
        ld a,T_MA_FLOTTE
        call affiche_texte
.attend
        call attend_action
        call action_vue
        jr nc,.attend
        ret

montre_tirs:
        ld bc,CAMP_ORDI*256
; Dessine le camp B. C = 0 : seulement les bateaux coulés.
montre_camp:
        ld a,c
        ld (montre_tout),a
        ld a,b
        call choisit_camp
        call viseur_cache
        call vue_vide
        ld c,0
.bateau
        push bc
        ld b,0
        push bc
        ld bc,BAT_RESTE
        call champ_camp
        pop bc
        add hl,bc
        ld a,(hl)
        ld b,ASPECT_EPAVE
        or a
        jr z,.dessine
        ld a,(montre_tout)
        or a
        jr z,.suivant
        ld b,ASPECT_NORMAL
.dessine
        ld a,c
        call vue_bateau_camp
.suivant
        pop bc
        inc c
        ld a,c
        cp NB_BATEAUX
        jr nz,.bateau

; Marque les tirs, sauf sur les bateaux coulés.
        ld bc,TIRS
        call champ_camp
        ld de,vue_marque
        ld b,100
.case
        ld a,(hl)
        or a
        jr z,.rien
        dec a
        ld a,CASE_RATE
        jr z,.marque
        push hl
        push bc
        push de
        ld de,-TIRS             ; numéro du bateau dans la flotte
        add hl,de
        ld e,(hl)
        ld d,0
        ld bc,BAT_RESTE-1
        call champ_camp
        add hl,de               ; numéro 6 : bateau encore inconnu, lit TOTAL, jamais nul ici
        ld a,(hl)
        pop de
        pop bc
        pop hl
        or a
        jr z,.rien
        ld a,CASE_FLAMME
.marque
        ld (de),a
.rien
        inc hl
        inc de
        djnz .case
        call plateau_montre
        ld a,1
        jp tableau_bord

sons_tir:       db SON_EAU,SON_TOUCHE,SON_COULE
msg_coule:      db T_COULE_PA,T_COULE_CR,T_COULE_SM,T_COULE_SM,T_COULE_TO
