; =============================================
; Écran titre, langue, réglages, aide et écran de fin
; =============================================

NB_MENU_TITRE   equ 7
NB_REGLAGES     equ 4
MENU_X          equ 14          ; octet des textes d'un menu
LOGO_Y          equ 4
AUCUNE_ENTREE   equ 255

; Ouvre une page en mode 1, encore noire : titre du jeu, puis nom de la page, texte A.
page_ouvre:
        push af
        call ecran_noir
        ld a,1
        ld (au_titre),a
        ld a,JAUNE
        ld (couleur),a
        ld a,T_TITRE
        call texte_adresse
        ld e,TITRE_Y
        call texte_centre
        pop af
        call texte_adresse
        ld e,SOUS_TITRE_Y
        jp texte_centre

; Montre la page dessinée.
page_montre:
        ld hl,rasters_page
        ld de,palette_page
        xor a
        jp ecran_regle

; Dessine le décor du titre avec le logo de la langue A, encore noir.
decor_du_titre:
        push af
        ld a,1
        ld (au_titre),a
        call ecran_noir
        ld hl,image_titre
        call image_ecran
        pop af
        call logo
        jp musique_lance

montre_titre:
        ld hl,rasters_titre
        ld de,palette_titre
        ld a,1
        call ecran_regle
        xor a                   ; ici, l'encre des flammes est celle de la fumée
        ld (feu_actif),a
        ret

; ---------------------------------------------
; Écran titre. Rend A = 0 pour jouer, 1 pour quitter, 2 pour le réseau.
; ---------------------------------------------
ecran_titre:
        ld a,(langue)
        call decor_du_titre
        ld a,T_TITRE_BAS
        call affiche_texte
        call montre_titre
        ld a,1                  ; contre l'ordinateur
        ld b,NB_MENU_TITRE
        ld hl,menu_titre
        call menu_choisit
.choisi                         ; 0 = aide, 1 = ordinateur, 2 = réseau, 3 = langue, 4 = réglages, 5 = records, autre = quitter
        or a
        jr z,.aide
        dec a
        jr z,.joue
        dec a
        jr z,.reseau
        dec a
        jr z,.langue
        dec a
        jr z,.reglages
        dec a
        jr z,.records
        ld a,1
        ret
.aide
        call ecran_aide
        or a
        jr nz,.choisi           ; F2 à F6 depuis l'aide
        jr ecran_titre
.reglages
        call page_reglages
        jr ecran_titre
.records
        call ecran_records
        jr ecran_titre
.langue
        call ecran_langue
        jr ecran_titre
.reseau
        ld a,2
        ret
.joue
        call son_coupe
        xor a
        ret

; ---------------------------------------------
; Choix de la langue. ESC garde la langue en cours.
; ---------------------------------------------
ecran_langue:
        ld a,(langue)
        ld (logo_langue),a
        call decor_du_titre
        ld a,JAUNE
        ld (couleur),a
        ld a,T_LANGUE_TITRE
        call texte_adresse
        ld e,MENU_TITRE_Y
        call texte_centre
        ld a,T_LANGUE_BAS
        call affiche_texte
        call montre_titre
        ld hl,langue_logo
        ld (menu_dessin),hl
        ld a,(langue)
        ld b,NB_LANGUES
        ld hl,menu_langue
        call menu_choisit
        cp NB_LANGUES
        jr nc,change_langue
        ld (langue),a
; Prépare la table des textes de la langue en cours.
change_langue:
        ld a,(langue)
        add a,a
        ld e,a
        ld d,0
        ld hl,langues
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld (texte_table),hl
        ret

; Le grand titre suit la langue choisie dans le menu.
langue_logo:
        ld hl,logo_langue
        ld a,(menu_choix)
        cp (hl)
        ret z
        ld (hl),a
        push af
        ld e,LOGO_Y
        ld c,52
        call efface_lignes
        pop af

; ---------------------------------------------
; Grand titre de la langue A : deux mots, avec leur ombre.
; ---------------------------------------------
logo:
        add a,a
        ld e,a
        ld d,0
        ld hl,logos
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld e,LOGO_Y
        call .mot
        ld e,LOGO_Y+26
.mot
        push hl
        ld b,-1                 ; largeur du mot : lettres et espaces
.largeur
        ld a,(hl)
        inc hl
        cp 255
        jr z,.mesure
        push hl
        push de
        call .lettre
        pop de
        ld a,(hl)
        pop hl
        inc a
        add a,b
        ld b,a
        jr .largeur
.mesure
        ld (mot_logo),a         ; 255 : d'abord l'ombre
        pop hl
        ld a,80
        sub b
        srl a
        ld d,a
        push hl
        push de
        inc d
        inc e
        inc e
        call .passe
        pop de
        pop hl
        xor a
        ld (mot_logo),a
.passe
        ld a,(hl)
        inc hl
        cp 255
        ret z
        push hl
        push de
        push de
        call .lettre
        pop de
        ld c,(hl)               ; largeur
        inc hl
        ld b,6
        push bc
.rangee
        push bc
        push de
        ld a,(hl)
        inc hl
        push hl
.point
        add a,a
        jr nc,.vide
        push af
        call .bloc
        pop af
.vide
        inc d
        dec c
        jr nz,.point
        pop hl
        pop de
        ld a,e
        add a,4
        ld e,a
        pop bc
        djnz .rangee
        pop bc
        pop de
        ld a,d
        add a,c
        inc a
        ld d,a
        pop hl
        jr .passe
; Un point du grand titre : un octet sur quatre lignes.
.bloc
        push bc
        call adresse_ecran
        ld a,(mot_logo)         ; 255 = noir de l'ombre
        or a
        jr nz,.noir
        ld a,&C0                ; stylo 1, jaune
.noir
        ld b,4
.ligne
        ld (hl),a
        call .descend
        djnz .ligne
        pop bc
        ret
.descend
        ld c,a
        call ligne_suivante
        ld a,c
        ret
; HL = lettre A du grand titre : largeur, puis six rangées.
.lettre
        ld e,a
        add a,a
        add a,a
        add a,a
        sub e                   ; * 7
        ld e,a
        ld d,0
        ld hl,lettres_logo
        add hl,de
        ret

; ---------------------------------------------
; Réglages. La page est la même depuis le titre et pendant la bataille.
; ---------------------------------------------
page_reglages:
        ld a,T_REGLAGES
        call page_ouvre
        ld a,T_CONFIRME
        call affiche_texte
        call page_montre
        ld c,0
.montre
        push bc
        ld hl,textes_reglages   ; texte selon l'état : actif, puis coupé
        ld de,menu_reglages+2
        ld bc,reglages
.texte
        ld a,(hl)
        cp 255
        jr z,.pret
        ld a,(bc)
        inc bc
        or a
        ld a,(hl)
        inc hl
        jr z,.actif
        ld a,(hl)
.actif
        inc hl
        ld (de),a
        inc de
        jr .texte
.pret
        pop bc
        ld a,c
        ld b,NB_REGLAGES+1
        ld hl,menu_reglages
        call menu_choisit
        cp NB_REGLAGES
        ret nc
        ld c,a
        ld b,0
        ld hl,reglages
        add hl,bc
        ld a,(hl)
        xor 1
        ld (hl),a
        push bc
        ld a,(son_joue)
        ld b,a
        ld a,c
        or a
        jr nz,.pas_musique
        ld a,(hl)
        or a
        jr nz,.silence
        ld a,(rec_message)      ; pendant la bataille, il n'y a pas de musique
        cp AUCUNE_ENTREE
        call nz,musique_lance
        jr .suite
.silence
        ld a,b
        cp 2
        call z,son_coupe
.pas_musique
.suite
        pop bc
        jr .montre

; F5 pendant la bataille : montre la page, puis redessine le jeu comme avant.
reglages_bataille:
        ld a,(viseur)
        ld b,a
        ld a,(msg_num)
        ld c,a
        push bc
        ld hl,panneau_etat
        ld de,rec_lu+200
        ld bc,NB_BATEAUX
        ldir
        ld hl,vue_bat
        ld de,rec_lu
        ld bc,200
        ldir
        ld a,AUCUNE_ENTREE
        ld (rec_message),a
        call son_coupe
        call page_reglages
        xor a
        ld (rec_message),a
        call ecran_jeu
        ld hl,rec_lu
        ld de,vue_bat
        ld bc,200
        ldir
        pop bc
        ld a,b
        ld (viseur),a
        push bc
        call plateau_montre
        ld b,0                  ; bateaux du tableau de bord
.bateau
        ld e,b
        ld d,0
        ld hl,rec_lu+200
        add hl,de
        ld c,(hl)
        ld hl,panneau_etat
        add hl,de
        ld (hl),c
        push bc
        ld a,b
        call tableau_bord.dessine
        pop bc
        inc b
        ld a,b
        cp NB_BATEAUX
        jr nz,.bateau
        pop bc
        ld a,c
        call affiche_texte
        jp oublie_saisie

; ---------------------------------------------
; Fait choisir une entrée. A = choix de départ, B = nombre d'entrées,
; HL = ligne, pas, puis numéros des textes.
; menu_dessin est appelée à chaque changement et menu_apres après les textes ; 0 = rien.
; Rend le choix dans A, ou 255 pour ESC.
; ---------------------------------------------
menu_choisit:
        ld (menu_choix),a
        ld a,b
        ld (menu_nb),a
        ld a,(hl)
        ld (menu_y),a
        inc hl
        ld a,(hl)
        ld (menu_pas),a
        inc hl
        ld (menu_textes),hl
        call oublie_saisie
        ld c,0
.entree
        push bc
        ld a,c
        call menu_ligne
        ld c,8
        call efface_lignes
        pop bc
        push bc
        ld a,c
        call menu_entree
        pop bc
        inc c
        ld a,(menu_nb)
        cp c
        jr nz,.entree
        ld hl,(menu_apres)
        call appelle_hl
.attend
        call attend_action
        ld hl,menu_choix
        ld c,(hl)
        cp ACT_VALIDE
        jr z,.choisi
        cp ACT_QUITTE
        jr z,.quitte
        cp ACT_FONCTION
        jr z,.fonction
        cp ACT_BAS
        jr z,.bas
        cp ACT_HAUT
        jr nz,.attend
        ld a,c
        or a
        jr z,.attend
        dec (hl)
        jr .change
.bas
        ld a,(menu_nb)
        dec a
        cp c
        jr z,.attend
        inc (hl)
.change
        ld a,c                  ; ancienne entrée, puis nouvelle
        call menu_entree
        ld a,(menu_choix)
        call menu_entree
        ld hl,(menu_dessin)
        call appelle_hl
        jr .attend
.fonction
        ld hl,(menu_textes)     ; seulement au titre
        ld a,(hl)
        cp T_F1
        jr nz,.attend
        ld a,(valeur)
        ld c,a
        jr .choisi
.quitte
        ld c,255
.choisi
        ld hl,0
        ld (menu_dessin),hl
        ld (menu_apres),hl
        ld a,c
        ret

; Appelle le sous-programme HL, sauf si HL = 0.
appelle_hl:
        ld a,h
        or l
        ret z
        jp (hl)

; E = ligne d'écran de l'entrée A. Conserve C.
menu_ligne:
        ld b,a
        inc b
        ld a,(menu_pas)
        ld e,a
        ld a,(menu_y)
        sub e
.pas
        add a,e
        djnz .pas
        ld e,a
        ret

; Écrit l'entrée A : en jaune avec une flèche si elle est choisie.
menu_entree:
        ld c,a
        call menu_ligne
        ld a,(menu_choix)
        cp c
        ld b,BLANC
        ld a,' '
        jr nz,.couleur
        ld b,JAUNE
        ld a,'>'
.couleur
        ld hl,couleur
        ld (hl),b
        push bc
        push de
        ld d,MENU_X-4
        call caractere
        pop de
        pop bc
        ld a,c
        ld c,e
        ld hl,(menu_textes)
        call texte_table_a
        push bc
        call texte_adresse
        pop bc
        ld e,c
        ld d,MENU_X
        jp texte

; ---------------------------------------------
; Page d'aide. Rend 0 pour revenir au titre, ou le choix d'une touche F2 à F6.
; ---------------------------------------------
ecran_aide:
        ld a,T_MENU_AIDE
        call page_ouvre
        ld hl,textes_aide
        call ecrit_textes
        ld a,T_AIDE_BAS
        call affiche_texte
        call page_montre
        call oublie_saisie
.attend
        call attend_action
        cp ACT_FONCTION
        jr z,.fonction
        cp ACT_VALIDE
        jr z,.fin
        cp ACT_QUITTE
        jr z,.fin
        cp ACT_TOURNE
        jr nz,.attend
.fin
        xor a
        ret
.fonction
        ld a,(valeur)
        ret

; ---------------------------------------------
; Écran de fin. A = camp du perdant.
; Montre la flotte de l'ordinateur, puis l'autre à chaque changement de vue.
; ---------------------------------------------
ecran_fin:
        ld (fin_camp),a
        call choisit_camp       ; compte les tirs reçus
        ld bc,TIRS
        add hl,bc
        ld bc,100*256
.case
        ld a,(hl)
        or a
        jr z,.vide
        inc c
.vide
        inc hl
        djnz .case
        ld a,c
        ld (nb_tirs),a
        ld a,(fin_camp)
        or a
        ld a,SON_PERDU
        jr z,.son
        ld a,SON_GAGNE
.son
        call joue_son
        ld a,1                  ; ESC et F5 sont traités ici
        ld (au_titre),a
        ld a,CAMP_ORDI
        ld (compteur),a
        call .resultat
.montre
        ld a,(compteur)
        ld b,a
        ld c,1
        call montre_camp
        ld e,18                 ; nom de la flotte, à la place des chiffres
        ld c,8
        call efface_lignes
        ld a,JAUNE
        ld (couleur),a
        ld a,(compteur)
        or a
        ld a,T_VUE_JOUEUR
        jr z,.nom
        ld a,T_VUE_ORDI
        call texte_adverse
.nom
        call texte_adresse
        ld de,PLATEAU_X*256+18
        call texte
        call texte_fin
        call oublie_saisie
.attend
        call attend_action
        cp ACT_VALIDE
        ret z
        cp ACT_QUITTE
        jr z,.quitte
        cp ACT_FONCTION
        jr z,.fonction
        call action_vue
        jr nc,.attend
        ld hl,compteur
        ld a,(hl)
        xor 1
        ld (hl),a
        jr .montre
.fonction
        ld a,(valeur)
        cp FONCTION_REGLAGES
        jr nz,.attend
        ld a,(compteur)
        push af
        call reglages_bataille
        ld a,1
        ld (au_titre),a
        pop af
        ld (compteur),a
        call .resultat
        jr .montre
.quitte
        ld a,(res_etat)
        or a
        jp nz,res_quitte
        jp retour_titre
; Résultat sous le titre. En réseau, il remplace le nom de l'adversaire.
.resultat
        ld a,(fin_camp)
        or a
        ld a,T_PERDU
        jr z,.texte
        ld a,T_GAGNE
.texte
        ld de,tampon
        call texte_copie
        ld a,(nb_tirs)
        ld l,a
        ld h,0
        ld c,0
        call ecrit_nombre
        ld e,SOUS_TITRE_Y
        ld c,8
        call efface_lignes
        ld a,BLANC
        ld (couleur),a
        ld hl,tampon
        ld e,SOUS_TITRE_Y
        jp texte_centre

; Écrit HL (0 à 999) et un 0 en DE. C = caractère à la place des zéros de tête, 0 = rien.
; Laisse DE sur le 0 final.
ecrit_nombre:
        ld a,-1
        push de
        ld de,-100
.cent
        inc a
        add hl,de
        jr c,.cent
        sbc hl,de               ; retenue = 0 : remet 100
        pop de
        call .chiffre
        ld a,l
        ld b,-1
.dix
        inc b
        sub 10
        jr nc,.dix
        add a,10
        push af
        ld a,b
        call .chiffre
        pop af
        add a,'0'
        ld (de),a
        inc de
        xor a
        ld (de),a
        ret
.chiffre
        or a
        jr z,.zero
        add a,'0'
        ld c,'0'
        jr .met
.zero
        ld a,c
        or a
        ret z
.met
        ld (de),a
        inc de
        ret

menu_titre:
        db MENU_TITRE_Y,8
        db T_F1,T_F3,T_F5,T_F7,T_MENU_REGLAGES,T_F2,T_QUITTER   ; T_F2 à T_F7 : noms des touches du C64
menu_langue:
        db MENU_TITRE_Y+12,8
        db T_LANGUE_0,T_LANGUE_1,T_LANGUE_2,T_LANGUE_3,T_LANGUE_4
menu_reglages:                  ; textes écrits par page_reglages
        db 52,20
        ds NB_REGLAGES
        db T_RETOUR
textes_reglages:                ; actif, coupé
        db T_MUSIQUE_OUI,T_MUSIQUE_NON,T_EFFETS_OUI,T_EFFETS_NON
        db T_MER_OUI,T_MER_NON,T_TIRS_OUI,T_TIRS_NON,255
AX      equ 2
BX      equ 40
textes_aide:                    ; octet, ligne, couleur, texte
        db AX,20,JAUNE,T_AIDE_CLAVIER
        db AX,31,CYAN,T_AIDE_CURSEURS,BX,31,BLANC,T_AIDE_DEPLACE
        db AX,41,CYAN,T_AIDE_CASE,BX,41,BLANC,T_AIDE_CHOISIT
        db AX,51,CYAN,T_AIDE_SHIFT,BX,51,BLANC,T_AIDE_LIGNES
        db AX,61,CYAN,T_AIDE_RETURN,BX,61,BLANC,T_AIDE_TIRE
        db AX,71,CYAN,T_AIDE_ESPACE,BX,71,BLANC,T_AIDE_TOURNE
        db AX,81,CYAN,T_AIDE_R,BX,81,BLANC,T_AIDE_HASARD
        db AX,91,CYAN,T_AIDE_STOP,BX,91,BLANC,T_AIDE_QUITTE
        db AX,104,JAUNE,T_AIDE_JOYSTICK
        db AX,115,CYAN,T_AIDE_DIRECTION,BX,115,BLANC,T_AIDE_DEPLACE
        db AX,125,CYAN,T_AIDE_FEU,BX,125,BLANC,T_AIDE_TIRE
        db AX,135,CYAN,T_AIDE_FEU_DIR,BX,135,BLANC,T_AIDE_TOURNE
        db AX,148,JAUNE,T_AIDE_REGLES
        db AX,159,BLANC,T_AIDE_REGLE_1
        db AX,169,BLANC,T_AIDE_REGLE_2
        db AX,179,CYAN,T_AIDE_F
        db 255
