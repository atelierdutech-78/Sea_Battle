; =============================================
; Machine : prise en main, interruptions, encres et modes
;
; Le Gate Array interrompt six fois par trame. Chaque tranche peut changer
; des encres et le mode dans le bord gauche d'une ligne : voir rasters_... dans
; outils/genere_graphismes.py. La tranche 0 fait le travail de la trame.
;
; Page coupée : le CRTC fait quatre écrans par trame, 2 + 4 + 23 + 10 rangées = 312 lignes.
;   lignes -32 à -17 : rangée 0 de la mémoire, le titre, puis de la bordure
;   lignes -16 à 15  : rangée 1, le sous-titre, puis de la bordure
;   lignes 16 à 199  : rangées 2 à 23, à leur place, puis de la bordure
;   lignes 200 à 279 : rangée 24, le message, puis le retour du faisceau
; =============================================

systeme_ouvre:
        ld a,1                  ; les records travaillent avec le système, dans ce mode
        call SCR_SET_MODE
        ld bc,CONTOUR*257
        call SCR_SET_BORDER
        ld hl,encres_systeme
        xor a
.encre
        ld b,(hl)
        ld c,b
        inc hl
        push af
        push hl
        call SCR_SET_INK
        pop hl
        pop af
        inc a
        cp 4
        jr nz,.encre
        ld c,7                  ; un programme lancé par RUN doit réveiller la disquette
        ld de,&0040
        ld hl,&ABFF
        call KL_INIT_BACK
        call KM_DISARM_BREAK
        ld hl,commande_a        ; |A existe : il y a un lecteur de disquette
        call KL_FIND_COMMAND
        ld a,0
        jr nc,.sans
        inc a
.sans
        ld (disque_present),a
        ld a,2                  ; sans lecteur, les records vont sur cassette
        jr nc,.lecteur
        xor a
.lecteur
        ld (rec_lecteur),a

        ld c,0                  ; caractère de chaque touche, sans et avec SHIFT
.touche
        ld a,c
        push bc
        call KM_GET_TRANSLATE
        pop bc
        ld hl,touches
        call .range
        ld a,c
        push bc
        call KM_GET_SHIFT
        pop bc
        ld hl,touches_maj
        call .range
        inc c
        ld a,c
        cp 80
        jr nz,.touche

        ld hl,.copie            ; la ROM basse cache la mémoire sous &4000 : ce code travaille plus haut
        ld de,tampon_texte
        ld bc,.copie_fin-.copie
        ldir
        jp tampon_texte
.copie
        call KL_L_ROM_ENABLE    ; caractères de l'Amstrad
        push af
        ld hl,&3800+32*8
        ld de,police
        ld bc,64*8
        ldir
        pop af
        jp KL_ROM_RESTORE
.copie_fin
        assert tampon_texte>=&4000

.range
        cp 'a'                  ; toujours en majuscules
        jr c,.haut
        cp 'z'+1
        jr nc,.haut
        sub 32
.haut
        ld b,0
        add hl,bc
        ld (hl),a
        ret

commande_a:     db 'A'+128
encres_systeme: db 0,24,20,26

; ---------------------------------------------
; Prend la machine : nos interruptions, plus de ROM.
; ---------------------------------------------
systeme_prend:
        di
        ld hl,&0038
        ld de,sauve_vecteur
        ld bc,3
        ldir
        ld a,&C3
        ld (&0038),a
        ld hl,interruption
        ld (&0039),hl
        ld hl,rasters_vides
        ld (rasters_trame),hl
        ld bc,&7F00+ROM_COUPEES+1
        out (c),c
        ld bc,&BC07             ; image une rangée plus bas : les interruptions tombent bien
        out (c),c
        ld bc,&BD00+29
        out (c),c
        xor a
        ld (coupe_non),a
        inc a
        ld (palette_sale),a
        ei
        ret

; Rend la machine au système, pour la disquette ou la cassette.
systeme_rend:
        ld a,1
        ld (coupe_non),a
        ld a,(coupe)            ; le système ne sait pas couper l'image
        or a
        jr z,.entiere
        call attend_trame
        call attend_trame
.entiere
        di
        ld hl,sauve_vecteur
        ld de,&0038
        ld bc,3
        ldir
        ld bc,&BC07
        out (c),c
        ld bc,&BD00+30
        out (c),c
        exx                     ; le système garde l'état des ROM et le mode dans BC'
        out (c),c
        exx
        ei
        ret

; Quitte : comme si on allumait l'ordinateur.
systeme_quitte:
        di
        call ay_silence
        call systeme_rend
        di
        jp 0                    ; le système garde ici une copie du départ de la ROM

; ---------------------------------------------
; Interruption. Le chemin des tranches 1 à 5 a une durée fixe jusqu'aux rasters.
; ---------------------------------------------
interruption:
        push af
        push bc
        push de
        push hl
        ld b,&F5
        in a,(c)
        rra                     ; bit 0 = retour du faisceau
        jp c,.trame
        ld hl,tranche
        inc (hl)
        ld a,(hl)
        cp 6
        jp nc,.sortie
        add a,a
        ld e,a
        ld d,0
        ld hl,(rasters_trame)
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
; Ici, les changements tombent dans le bord gauche de l'écran. Une ligne dure 64 microsecondes. Cette boucle en prend 64 par ligne attendue.
.evenement
        ld a,(hl)
        inc hl
        or a
        jr z,.fin
.ligne
        dec a
        jr z,.change
        ld b,14
        djnz $
        nop
        jr .ligne
.change
        ld b,7
        djnz $
        nop
        nop
        nop
        ld b,&7F
        ld c,(hl)
        inc hl
        out (c),c
        ld c,(hl)
        inc hl
        out (c),c
        jr .evenement
; Fin de la tranche, sauf si l'octet suivant est 255 : règle l'écran et continue.
.fin
        ld a,(hl)
        inc a
        jr z,.coupe
        ld a,(tranche)
        cp 3
        jr nz,.sortie
        ld a,(coupe)
        or a
        jr nz,.sortie
        ld hl,crtc_entier
        call crtc_regle
.sortie
        ld a,(res_etat)
        or a
        call nz,serie_lit
        pop hl
        pop de
        pop bc
        pop af
        ei
        ret

; Réglage suivant de l'écran : exactement trois lignes, 192 microsecondes, depuis .evenement.
; L'adresse change après la première rangée : un CRTC de type 1 la relit pendant toute cette rangée.
.coupe
        inc hl
        push hl
        ld b,16
        djnz $
        nop
        nop
        ld hl,(coupe_table)
        ld e,4
.registre
        ld b,&BC
        ld c,(hl)
        out (c),c
        inc hl
        inc b
        ld c,(hl)
        out (c),c
        inc hl
        dec e
        jr nz,.registre
        ld (coupe_table),hl
        pop hl
        jr .evenement

; Tranche 0 : le faisceau remonte, rien n'est visible.
.trame
        xor a
        ld (tranche),a
        call coupe_trame
        ld a,(res_etat)
        or a
        call nz,serie_lit
        call encres_trame
        call lit_clavier
        call son_trame
        ld hl,trames
        inc (hl)
        ld hl,(horloge)
        inc hl
        ld (horloge),hl
        ld a,h
        or l
        jp nz,.sortie
        ld hl,horloge+2
        inc (hl)
        jp .sortie

; Passe de l'image normale à l'image coupée, ou l'inverse, sans changer la durée entre deux retours du faisceau.
coupe_trame:
        ld hl,(rasters)         ; les tranches et la coupe changent ensemble, entre deux images
        ld (rasters_trame),hl
        dec hl
        ld a,(coupe_non)
        xor 1
        and (hl)
        ld hl,coupe
        cp (hl)
        jr z,.pareil
        ld (hl),a
        ld hl,crtc_vers_coupe
        or a
        jr nz,.regle
        ld hl,crtc_vers_entier
.regle
        call crtc_regle
.pareil
        ld hl,crtc_rien
        ld a,(coupe)
        or a
        jr z,.table
        ld hl,crtc_hauteur      ; avant la rangée 0 : plus tard, la rangée 1 serait déjà montrée
        call crtc_regle
        ld hl,crtc_haut
.table
        ld (coupe_table),hl
        ret

; Registres du CRTC : numéro, valeur, ... 255.
crtc_regle:
        ld a,(hl)
        inc a
        ret z
        ld b,&BC
        ld c,(hl)
        out (c),c
        inc hl
        inc b
        ld c,(hl)
        out (c),c
        inc hl
        jr crtc_regle

crtc_haut:      db 4,1, 11,0, 12,&30, 13,40     ; écran du titre ; le suivant commence à la rangée 1
                db 4,3, 13,80, 11,0, 11,0       ; écran du sous-titre ; le suivant commence à la rangée 2
                db 4,22, 6,22, 7,127, 11,0      ; écran du milieu, sans retour du faisceau
                db 12,&33, 13,&C0, 7,4, 11,0    ; le suivant commence à la rangée 24
                db 4,9, 6,1, 11,0, 11,0         ; écran du message
                db 12,&30, 13,0, 11,0, 11,0     ; le suivant commence à la rangée 0
crtc_rien:                                      ; six fois : registre du curseur, sans effet
                db 11,0, 11,0, 11,0, 11,0
                db 11,0, 11,0, 11,0, 11,0
                db 11,0, 11,0, 11,0, 11,0
                db 11,0, 11,0, 11,0, 11,0
                db 11,0, 11,0, 11,0, 11,0
                db 11,0, 11,0, 11,0, 11,0
crtc_hauteur:   db 6,1, 255                     ; une seule rangée pour le titre, puis pour le sous-titre
crtc_entier:    db 4,38, 6,25, 7,29, 255
crtc_vers_coupe: db 4,34, 255                   ; l'écran normal finit à la ligne -33
crtc_vers_entier: db 4,13, 6,25, 7,29, 255      ; l'écran du message finit à la ligne -1

; Encres de la trame : palette, mer, flammes et bordure.
encres_trame:
        ld a,(palette_sale)
        or a
        jr z,.pareille
        xor a
        ld (palette_sale),a
        ld hl,(palette)
        ld bc,&7F00
.encre
        out (c),c
        ld a,(hl)
        inc hl
        out (c),a
        inc c
        ld a,c
        cp 16
        jr nz,.encre
.pareille
        ld bc,&7F00
        out (c),c               ; stylo 0 : les rasters le changent ensuite
        ld hl,(palette)
        ld a,(hl)
        out (c),a
        ld a,(mer_active)
        or a
        jr z,.feu
        ld a,(sans_mer)
        or a
        jr nz,.feu
        ld a,(trames)
        rrca
        rrca
        rrca
        rrca
        and 3
        ld e,a
        ld d,0
        ld hl,vagues
        add hl,de
        ld c,5
        call .deux
.feu
        ld a,(feu_actif)
        or a
        jr z,.bord
        ld a,(sans_tir)
        or a
        jr nz,.bord
        ld a,(trames)
        rrca
        rrca
        and 3
        ld e,a
        ld d,0
        ld hl,flammes
        add hl,de
        ld c,12
        call .deux
.bord
        ld c,16
        out (c),c
        ld hl,eclair            ; un tir au but éclaire la bordure
        ld a,(hl)
        or a
        jr z,.calme
        dec (hl)
        rrca
        jr nc,.calme
        ld a,(eclair_encre)
        jr .met
.calme
        ld a,(bordure)
.met
        out (c),a
        ret
; Stylos c et c+1 : encres (hl) et (hl+1).
.deux
        ld b,&7F
        out (c),c
        ld a,(hl)
        out (c),a
        inc hl
        inc c
        out (c),c
        ld a,(hl)
        out (c),a
        ret

vagues:         db &55,&57,&55,&44,&55          ; bleu vif, bleu ciel, bleu
flammes:        db &4E,&4A,&4C,&4A,&4E          ; orange, jaune, rouge vif

; Choisit les six tranches HL, la palette DE et les animations : A = 1 pour la mer et le feu.
ecran_regle:
        di
        ld (rasters),hl
        ld (palette),de
        ld (mer_active),a
        ld (feu_actif),a
        ld a,1
        ld (palette_sale),a
        ld a,CONTOUR_GA
        ld (bordure),a
        ei
        ret

; Efface l'écran entier.
ecran_efface:
        ld hl,ECRAN
        ld de,ECRAN+1
        ld bc,&3FFF
        ld (hl),0
        ldir
        ret

; Cache tout pendant le dessin d'un écran.
ecran_noir:
        ld hl,rasters_vides
        ld de,palette_noire
        xor a
        call ecran_regle
        call attend_trame
        call attend_trame
        jr ecran_efface

                db 0                    ; image normale
rasters_vides:  dw rien,rien,rien,rien,rien,rien
rien:           db 0,0
palette_noire:  ds 16,&54
palette_page:   db &44,&4A,&53,&4B      ; bleu, jaune, cyan, blanc
                ds 12,&54
