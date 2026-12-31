; =============================================
; Placement des bateaux
; =============================================

; Choisit le camp A : CAMP_JOUEUR ou CAMP_ORDI. Rend son adresse dans HL.
choisit_camp:
        ld hl,camp_joueur
        or a
        jr z,.fin
        ld hl,camp_ordi
.fin
        ld (camp),hl
        ret

; Choisit le camp A et vide sa flotte. Les bateaux sont intacts.
ouvre_camp:
        call choisit_camp
        ld d,h
        ld e,l
        inc de
        ld bc,99
        ld (hl),0
        ldir
        xor a
        ld (num),a
        ret

; Rend dans HL l'adresse du champ BC du camp en cours.
champ_camp:
        ld hl,(camp)
        add hl,bc
        ret

; Prépare le bateau en cours : HL = première case de la flotte, DE = pas, B = taille.
premiere_case:
        ld a,(num)
        ld e,a
        ld d,0
        ld hl,tailles
        add hl,de
        ld b,(hl)
        ld a,(pos_x)
        ld d,a
        ld a,(pos_y)
        ld e,a
        ld hl,(camp)
        call adresse_case
        ld de,1
        ld a,(dir)
        or a
        ret z
        ld e,10
        ret

; Teste le bateau en cours. Retenue à 1 = placement interdit.
teste_place:
        call premiere_case
        ld a,(dir)
        or a
        ld a,(pos_x)
        jr z,.bord
        ld a,(pos_y)
.bord
        add a,b
        cp 11                   ; position + taille = 10 est permis
        ccf
        ret c
.case
        ld a,(hl)
        or a
        scf
        ret nz
        add hl,de
        djnz .case
        or a
        ret

; Écrit le bateau en cours dans la flotte et dans les tables du camp.
pose_bateau:
        call premiere_case
        ld a,(num)
        inc a                   ; 1 à 5
.case
        ld (hl),a
        add hl,de
        djnz .case
        ld a,(num)
        ld e,a
        ld d,0
        ld bc,BAT_X
        call champ_camp
        add hl,de
        ld de,5
        ld a,(pos_x)
        ld (hl),a
        add hl,de
        ld a,(pos_y)
        ld (hl),a
        add hl,de
        ld a,(dir)
        ld (hl),a
        ld hl,num
        inc (hl)
        ret

; Place au hasard toute la flotte du camp A.
place_hasard:
        call ouvre_camp
.bateau
        call hasard_10
        ld (pos_x),a
        call hasard_10
        ld (pos_y),a
        call octet_hasard
        and 1
        ld (dir),a
        call teste_place
        jr c,.bateau
        call pose_bateau
        ld a,(num)
        cp NB_BATEAUX
        jr nz,.bateau
        ret

; ---------------------------------------------
; Placement par le joueur
; ---------------------------------------------
place_joueur:
        ld a,CAMP_JOUEUR
        call ouvre_camp
        xor a                   ; tableau de bord : flotte intacte
        call tableau_bord
        call oublie_saisie
.affiche
        call borne_position
        call montre_placement
        ld a,(num)
        ld hl,msg_place
        call texte_table_a
        call affiche_texte
.attend
        call attend_action
        cp ACT_VALIDE
        jr z,.valide
        cp ACT_HASARD
        jr z,.hasard
        cp ACT_FONCTION
        jr z,.attend
        call applique_action
        jr .affiche
.valide
        call teste_place
        jr c,.refuse
        call pose_bateau
        ld a,SON_POSE
        call joue_son
        ld a,(num)
        cp NB_BATEAUX
        jr nz,.affiche
        jr .confirme
.refuse
        ld a,SON_REFUS
        call joue_son
        ld a,T_REFUSE
        call affiche_texte
        jr .attend
.hasard
        ld a,SON_POSE
        call joue_son
        ld a,CAMP_JOUEUR
        call place_hasard
.confirme
        call montre_placement
        ld a,T_PRETE
        call affiche_texte
.accord
        call attend_action
        cp ACT_HASARD
        jr z,.hasard
        cp ACT_VALIDE
        jr nz,.accord
        ret

; Rend dans A l'octet A de la table HL.
texte_table_a:
        ld e,a
        ld d,0
        add hl,de
        ld a,(hl)
        ret

; Déplace ou tourne le bateau, ou le viseur, selon l'action A.
applique_action:
        ld hl,pos_y
        dec a                   ; ACT_HAUT
        jr z,.moins
        dec a                   ; ACT_BAS
        jr z,.plus
        ld hl,pos_x
        dec a                   ; ACT_GAUCHE
        jr z,.moins
        dec a                   ; ACT_DROITE
        jr z,.plus
        ld hl,dir
        sub ACT_TOURNE-ACT_DROITE
        jr z,.tourne
        ld hl,pos_y
        sub ACT_LIGNE-ACT_TOURNE
        jr z,.valeur
        ld hl,pos_x
        dec a                   ; ACT_COLONNE
        jr z,.valeur
        dec a                   ; ACT_HORIZ donne 0, ACT_VERT donne 1
        cp 2
        ret nc
        ld (dir),a
        ret
.moins
        ld a,(hl)
        or a
        ret z
        dec (hl)
        ret
.plus
        inc (hl)
        ret
.tourne
        ld a,(hl)
        xor 1
        ld (hl),a
        ret
.valeur
        ld a,(valeur)
        ld (hl),a
        ret

; Garde le bateau en cours entier sur le plateau.
borne_position:
        ld a,(num)
        ld hl,tailles
        call texte_table_a
        neg
        add a,10
        ld b,a                  ; dernière place dans le sens du bateau
        ld c,9
        ld a,(dir)
        or a
        jr z,borne_xy
        ld c,b
        ld b,9
; Limite pos_x à B et pos_y à C.
borne_xy:
        ld a,(pos_x)
        cp b
        jr c,.y
        ld a,b
        ld (pos_x),a
.y
        ld a,(pos_y)
        cp c
        ret c
        ld a,c
        ld (pos_y),a
        ret

; Bateaux déjà placés, puis bateau en cours : jaune = permis, rouge = case occupée.
montre_placement:
        call vue_vide
        call viseur_cache
        ld a,(num)
        ld b,a
        ld c,0
.bateau
        ld a,c
        cp b
        jr z,.cours
        push bc
        ld b,ASPECT_NORMAL
        call vue_bateau_camp
        pop bc
        inc c
        jr .bateau
.cours
        ld a,b
        cp NB_BATEAUX
        jp z,plateau_montre
        call teste_place
        ld c,ASPECT_PERMIS
        jr nc,.aspect
        ld c,ASPECT_REFUSE
.aspect
        ld a,(pos_x)
        ld d,a
        ld a,(pos_y)
        ld e,a
        ld a,(dir)
        ld b,a
        ld a,(num)
        call vue_bateau
        jp plateau_montre

; Met dans la vue le bateau A du camp en cours, avec l'aspect B.
vue_bateau_camp:
        push bc
        push af
        ld bc,BAT_X
        call champ_camp
        pop af
        ld c,a
        ld b,0
        add hl,bc
        ld bc,5
        ld d,(hl)
        add hl,bc
        ld e,(hl)
        add hl,bc
        pop bc
        ld c,b
        ld b,(hl)
        jp vue_bateau

msg_place:      db T_PLACE_PA,T_PLACE_CR,T_PLACE_SM,T_PLACE_SM,T_PLACE_TO
