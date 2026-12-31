; =============================================
; Saisie : clavier et joystick
;
; Clavier  : curseurs, W A S D ou Z Q S D ; lettre A-J (ligne), chiffre 1-9 et 0 (colonne),
;            SHIFT + A et SHIFT + D pour les lignes A et D,
;            ESPACE = tourner, RETURN = valider, R = hasard,
;            ESC = quitter, f1 à f6 du pavé = menu du titre
; Joystick : direction = déplacer, feu bref = valider,
;            feu tenu + direction = orienter le bateau, ou changer de vue
; =============================================

DELAI_PREMIER   equ 15          ; trames avant la répétition
DELAI_SUIVANT   equ 5

; Attend la prochaine trame. En réseau, traite les octets reçus. Conserve tout.
attend_trame:
        push af
        push hl
        ld hl,trames
        ld a,(hl)
.attend
        cp (hl)
        jr z,.attend
        ld a,(res_etat)
        or a
        jr z,.fin
        push bc
        push de
        call res_trame
        pop de
        pop bc
.fin
        pop hl
        pop af
        ret

; Attend A trames.
pause:
        call attend_trame
        dec a
        jr nz,pause
        ret

; Oublie les touches en attente.
oublie_saisie:
        xor a
        ld (nb_touches),a
        ret

; ---------------------------------------------
; Lit les dix rangées du clavier, dans l'interruption.
; ---------------------------------------------
lit_clavier:
        ld hl,clavier
        ld de,clavier_avant
        ld bc,10
        ldir
        ld hl,clavier
        ld bc,&F40E             ; registre 14 du circuit sonore : le clavier
        out (c),c
        ld bc,&F6C0
        out (c),c
        ld c,0
        out (c),c
        ld bc,&F792             ; port A en lecture
        out (c),c
        ld c,&40
.rangee
        ld b,&F6
        out (c),c
        ld b,&F4
        in a,(c)
        ld (hl),a
        inc hl
        inc c
        ld a,c
        cp &4A
        jr nz,.rangee
        ld bc,&F782
        out (c),c
        ld bc,&F600
        out (c),c

        ld hl,clavier           ; cherche les nouvelles touches
        ld c,0                  ; numéro de la touche
.compare
        push hl
        ld de,10
        ld a,(hl)
        add hl,de
        cpl
        and (hl)                ; 0 maintenant, 1 avant
        pop hl
        inc hl
        ld b,8
.bit
        rrca
        call c,.nouvelle
        inc c
        djnz .bit
        ld a,c
        cp 80
        jr nz,.compare

        ld a,(touche_tenue)     ; seuls les curseurs se répètent
        dec a
        ret m
        ld c,a
        call touche_enfoncee
        jr z,.tenue
        xor a
        ld (touche_tenue),a
        ret
.tenue
        ld hl,touche_delai
        dec (hl)
        ret nz
        ld (hl),DELAI_SUIVANT
        jr ajoute_touche

.nouvelle
        push af
        ld a,c
        cp T_SHIFT
        jr z,.passe
        cp 23                   ; CTRL
        jr z,.passe
        cp 72                   ; joystick : rangée 9, sauf DEL
        jr c,.garde
        cp T_DEL
        jr nz,.passe
.garde
        push bc
        push hl
        call ajoute_touche
        pop hl
        pop bc
        ld a,c
        cp 3
        jr c,.curseur
        cp T_CURS_GAUCHE
        jr nz,.passe
.curseur
        inc a
        ld (touche_tenue),a
        ld a,DELAI_PREMIER
        ld (touche_delai),a
.passe
        pop af
        ret

; Z = 1 si la touche C est enfoncée. Conserve C.
touche_enfoncee:
        ld a,c
        rrca
        rrca
        rrca
        and 15
        ld l,a
        ld h,0
        ld de,clavier
        add hl,de
        ld a,c
        and 7
        ld b,a
        ld a,(hl)
        inc b
.bit
        rrca
        djnz .bit
        ld a,0                  ; le bit est dans la retenue : 0 = enfoncée
        adc a,a
        ret

; Ajoute la touche C à la file, avec SHIFT dans le bit 7.
ajoute_touche:
        ld a,(clavier+2)
        cpl
        and 32                  ; SHIFT
        add a,a
        add a,a
        or c
        ld c,a
        ld a,(nb_touches)
        cp 16
        ret nc
        ld e,a
        inc a
        ld (nb_touches),a
        ld d,0
        ld hl,file_touches
        add hl,de
        ld (hl),c
        ret

; Prend la plus ancienne touche dans A. Retenue = 0 s'il n'y en a pas.
prend_touche:
        ld a,(nb_touches)
        or a
        ret z
        di
        dec a
        ld (nb_touches),a
        ld hl,file_touches
        ld a,(hl)
        push af
        ld d,h
        ld e,l
        inc hl
        ld bc,15
        ldir
        pop af
        ei
        scf
        ret

; Caractère de la touche A, selon le clavier. SHIFT est dans le bit 7. Rendu dans A.
caractere_touche:
        ld hl,touches
        bit 7,a
        jr z,.table
        ld hl,touches_maj
.table
        and 127
        ld e,a
        ld d,0
        add hl,de
        ld a,(hl)
        ret

; ---------------------------------------------
; Attend une action et la rend dans A. Le paramètre est dans valeur.
; ESC revient au titre ou au menu réseau, sauf dans les écrans du titre.
; F5 ouvre les réglages pendant la bataille.
; ---------------------------------------------
attend_action:
        call attend_trame
        ld a,(res_etat)
        or a
        call nz,attend_reseau
        call lit_action
        or a
        jr z,attend_action
        call seme_hasard
        ld b,a
        ld a,(au_titre)
        or a
        ld a,b
        ret nz
        cp ACT_FONCTION
        jr nz,.autre
        ld a,(valeur)
        cp FONCTION_REGLAGES
        jr nz,attend_action
        call reglages_bataille
        jr attend_action
.autre
        cp ACT_QUITTE
        ret nz
        ld a,(res_etat)
        or a
        jp nz,res_quitte
        jp retour_titre

lit_action:
        call prend_touche
        jp nc,lit_joystick
        ld c,a
        and 127
        ld b,a
        ld hl,touches_jeu
.speciale
        ld a,(hl)
        cp 255
        jr z,.lettre
        inc hl
        cp b
        jr z,.trouvee
        inc hl
        inc hl
        jr .speciale
.trouvee
        ld a,(hl)
        inc hl
        ld b,(hl)
        ld hl,valeur
        ld (hl),b
        ret
.lettre
        ld a,b                  ; lettre selon le clavier
        call caractere_touche
        ld b,a
        bit 7,c
        jr nz,.rangee           ; SHIFT : toujours une ligne
        ld hl,lettres_jeu
.cherche
        ld a,(hl)
        inc hl
        or a
        jr z,.rangee
        cp b
        ld a,(hl)
        ret z
        inc hl
        jr .cherche
.rangee
        ld a,b
        sub 'A'
        jr c,.rien
        cp 10
        jr nc,.rien
        ld (valeur),a
        ld a,ACT_LIGNE
        ret
.rien
        xor a
        ret

; ---------------------------------------------
lit_joystick:
        ld a,(clavier+9)
        cpl
        ld b,a
        and 15
        ld c,a                  ; direction : 1 haut, 2 bas, 4 gauche, 8 droite
        ld a,b
        and %110000
        jr z,.leve
        ld a,1
        ld (feu_tenu),a
        ld a,c
        or a
        jr z,.neutre
        ld a,(feu_tourne)
        ld (valeur),a
        or a
        jr z,.oriente
        ld a,(joy_dir)          ; même direction tenue : une seule action
        cp c
        jr z,.rien
.oriente
        ld a,c
        ld (joy_dir),a          ; évite un déplacement au relâchement
        ld a,DELAI_PREMIER
        ld (joy_delai),a
        ld a,1
        ld (feu_tourne),a
        ld a,c
        and 3
        ld a,ACT_HORIZ
        ret z
        inc a
        ret
.neutre
        ld (joy_dir),a
.rien
        xor a
        ret
.leve
        ld hl,feu_tenu
        ld a,(hl)
        or a
        jr z,.deplace
        ld (hl),0
        ld hl,feu_tourne
        ld a,(hl)
        ld (hl),0
        or a
        jr nz,.rien
        ld a,ACT_VALIDE
        ret
.deplace
        ld b,DELAI_PREMIER
        ld a,(joy_dir)
        cp c
        jr nz,.nouvelle
        or a
        ret z
        ld hl,joy_delai
        dec (hl)
        jr nz,.rien
        ld b,DELAI_SUIVANT
.nouvelle
        ld a,c
        ld (joy_dir),a
        ld a,b
        ld (joy_delai),a
        ld b,ACT_HAUT
.bit
        srl c
        ld a,b
        ret c
        inc b
        ld a,b
        cp ACT_DROITE+1
        jr nz,.bit
        jr .rien

; Touche, action, valeur. 255 = fin.
touches_jeu:
        db T_CURS_HAUT,ACT_HAUT,0,T_CURS_BAS,ACT_BAS,0,T_CURS_GAUCHE,ACT_GAUCHE,0,T_CURS_DROITE,ACT_DROITE,0
        db T_RETURN,ACT_VALIDE,0,T_ENTER,ACT_VALIDE,0,T_ESPACE,ACT_TOURNE,0,T_ESC,ACT_QUITTE,0
        db 13,ACT_FONCTION,0,14,ACT_FONCTION,1,5,ACT_FONCTION,2,20,ACT_FONCTION,3,12,ACT_FONCTION,4,4,ACT_FONCTION,5
        db 64,ACT_COLONNE,0,65,ACT_COLONNE,1,57,ACT_COLONNE,2,56,ACT_COLONNE,3,49,ACT_COLONNE,4
        db 48,ACT_COLONNE,5,41,ACT_COLONNE,6,40,ACT_COLONNE,7,33,ACT_COLONNE,8,32,ACT_COLONNE,9
        db 255
; Lettre, action. Z et Q : claviers français.
lettres_jeu:
        db 'W',ACT_HAUT,'Z',ACT_HAUT,'S',ACT_BAS,'A',ACT_GAUCHE,'Q',ACT_GAUCHE,'D',ACT_DROITE,'R',ACT_HASARD,0
