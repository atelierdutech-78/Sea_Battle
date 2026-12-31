; =============================================
; Jeu à deux par le serveur
;
; Le serveur juge les tirs. Le jeu réutilise tour_joueur et tour_ordi :
; tire_adverse envoie le tir, choisit_adverse attend celui de l'adversaire.
; =============================================

RAISON_AUCUNE   equ 0
RAISON_PARTI    equ 1
RAISON_PERDU    equ 2
RAISON_CODE     equ 3
RAISON_PLEIN    equ 4
RAISON_REFUS    equ 5
RAISON_APPEL    equ 6
RAISON_MODEM    equ 7

DELAI_REPONSE   equ 20          ; trames sans réponse avant d'expliquer l'attente
RES_MENU_Y      equ 34
RES_MENU_PAS    equ 24
NB_MENU_RESEAU  equ 6
CHAMP_LIGNE     equ 24          ; caractères par ligne de l'adresse

; Un champ vide reprend sa valeur de départ. Un nom non tapé suit la langue.
res_defauts:
        ld a,(res_adresse)
        or a
        jr nz,.nom
        ld hl,adresse_defaut
        ld de,res_adresse
        call copie_texte
.nom
        ld a,(res_nom)
        or a
        jr z,.remet
        ld a,(nom_saisi)
        or a
        ret nz
.remet
        xor a
        ld (nom_saisi),a
        ld de,res_nom
        ld a,T_NOM_DEFAUT
        jp texte_copie

; ---------------------------------------------
; Menu réseau. Rend la main avec RETOUR ou ESC.
; ---------------------------------------------
reseau_jeu:
        ld (res_pile),sp
        xor a
        ld (res_raison),a
        ld (res_choix),a
        ld (res_code),a
res_menu:
        xor a                   ; la liaison a pu finir dans les réglages
        ld (rec_message),a
        ld a,T_RESEAU_TITRE
        call page_ouvre
        call page_montre
        call musique_lance
.suite
        call res_defauts
        ld a,(res_raison)
        ld hl,raison_textes
        call texte_table_a
        call affiche_texte
        ld a,(res_raison)
        or a
        jr z,.choisit
        ld a,SON_REFUS
        call joue_son
        xor a
        ld (res_raison),a
.choisit
        ld hl,res_champs
        ld (menu_apres),hl
        ld a,(res_choix)
        ld b,NB_MENU_RESEAU
        ld hl,menu_reseau
        call menu_choisit
        cp 5                    ; RETOUR, ou 255 pour ESC
        ret nc
        ld (res_choix),a
        cp 2
        jp c,res_joue
        jr z,.code
        cp 3
        jr z,.nom
        ld hl,champ_adresse
        call champ_saisit
        jr .suite
.nom
        ld hl,champ_nom
        call champ_saisit
        ld a,1
        ld (nom_saisi),a
        jr .suite
.code
        xor a
        ld (res_code),a
        ld hl,champ_code
        call champ_saisit
        jr c,.annule
        ld a,(res_code+CODE_MAX-1)      ; champ_saisit remplit le reste de zéros
        or a
        jp nz,res_joue
        ld a,RAISON_CODE
        ld (res_raison),a
.annule
        xor a
        ld (res_code),a
        jr .suite

; Appelée par menu_choisit après ses textes : nom, adresse et code.
res_champs:
        ld hl,champ_nom
        call champ_montre
        ld hl,champ_adresse
        call champ_montre
        ld hl,champ_code

; ---------------------------------------------
; Champ de texte : lettres et chiffres, et ". - :" pour l'adresse.
; HL = variable (2), longueur, octet, ligne.
; ---------------------------------------------
champ_montre:
        call champ_choisit
; Écrit le champ choisi, sur une ou deux lignes de 24 caractères, puis efface la suite.
champ_ecrit:
        ld a,BLANC
        ld (couleur),a
        ld hl,(champ_adr)
        ld a,(champ_x)
        ld d,a
        ld a,(champ_y)
        ld e,a
        ld a,(champ_max)
        inc a                   ; place du curseur
        ld b,a
        ld c,CHAMP_LIGNE
        ld a,(champ_curseur)
        ld (compteur),a
.car
        ld a,(hl)
        or a
        jr z,.fini
        inc hl
        jr .ecrit
.fini
        ld a,(compteur)         ; une fois : le curseur
        or a
        ld a,' '
        jr z,.ecrit
        xor a
        ld (compteur),a
        ld a,'_'
.ecrit
        push hl
        push de
        push bc
        call caractere
        pop bc
        pop de
        pop hl
        inc d
        inc d
        dec c
        jr nz,.meme
        ld c,CHAMP_LIGNE
        ld a,(champ_x)
        ld d,a
        ld a,e
        add a,10
        ld e,a
.meme
        djnz .car
        ret

champ_choisit:
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld (champ_adr),de
        ld a,(hl)
        ld (champ_max),a
        inc hl
        ld a,(hl)
        ld (champ_x),a
        inc hl
        ld a,(hl)
        ld (champ_y),a
        ret

; Fait saisir le champ HL. Retenue à 0 avec RETURN ou le feu, à 1 avec ESC.
champ_saisit:
        call champ_choisit
        ld a,T_SAISIE
        call affiche_texte
        call oublie_saisie
        ld hl,(champ_adr)
        call longueur
        ld (champ_long),a
        ld c,a
        ld b,0
        add hl,bc
        ld b,a
        ld a,(champ_max)
        sub b
        inc a
        ld b,a
.zero
        ld (hl),0
        inc hl
        djnz .zero
.montre
        ld a,1
        ld (champ_curseur),a
        call champ_ecrit
        xor a
        ld (champ_curseur),a
.attend
        call attend_trame
        call prend_touche
        jr c,.touche
        call lit_joystick
        cp ACT_VALIDE
        jr nz,.attend
.valide
        call champ_ecrit        ; sans le curseur
        call seme_hasard
        or a
        ret
.touche
        ld c,a
        and 127
        cp T_RETURN
        jr z,.valide
        cp T_ENTER
        jr z,.valide
        cp T_ESC
        jr z,.quitte
        cp T_DEL
        jr z,.efface
        cp 16                   ; CLR
        jr z,.efface
        call champ_car
        or a
        jr z,.attend
        ld c,a
        ld hl,champ_long
        ld a,(champ_max)
        cp (hl)
        jr z,.attend
        ld e,(hl)
        inc (hl)
        ld d,0
        ld hl,(champ_adr)
        add hl,de
        ld (hl),c
        jr .montre
.quitte
        call champ_ecrit
        scf
        ret
.efface
        ld hl,champ_long
        ld a,(hl)
        or a
        jr z,.attend
        dec (hl)
        ld e,(hl)
        ld d,0
        ld hl,(champ_adr)
        add hl,de
        ld (hl),0
        jr .montre

; Rend dans A le caractère de la touche C pour le champ choisi, ou 0.
champ_car:
        ld a,c
        and 127
        ld b,10                 ; les chiffres, même sur un clavier français
        ld hl,rangee_chiffres
.chiffre
        cp (hl)
        jr z,.trouve
        inc hl
        djnz .chiffre
        ld a,c
        call caractere_touche
        cp '0'
        jr c,.signe
        cp '9'+1
        ret c
        cp 'A'
        jr c,.signe
        cp 'Z'+1
        ret c
.non
        xor a
        ret
.trouve
        ld a,b                  ; 10 = touche 1, 1 = touche 0
        neg
        add a,'0'+11
        cp '9'+1
        ret c
        ld a,'0'
        ret
.signe
        ld b,a
        ld a,(champ_max)
        cp ADRESSE_MAX
        jr nz,.non
        ld a,b
        cp '-'
        ret z
        cp '.'
        ret z
        cp ':'
        ret z
        jr .non
rangee_chiffres: db 64,65,57,56,49,48,41,40,33,32

; ---------------------------------------------
; Appelle le serveur et trouve un adversaire.
; res_choix : 0 = au hasard, 1 = créer, 2 = rejoindre
; ---------------------------------------------
res_joue:
        ld a,T_APPEL
        call affiche_texte
        call oublie_saisie
        call modem_ouvre
        ld a,RAISON_MODEM
        jp c,res_abandonne
        call modem_appelle
        ld bc,1000              ; 20 secondes
.attend
        call attend_trame
        ld a,(res_connecte)
        or a
        jr nz,.reussi
        ld a,(res_perdu)
        or a
        jr nz,.echec
        push bc
        call res_stop
        pop bc
        dec bc
        ld a,b
        or c
        jr nz,.attend
.echec
        ld a,RAISON_APPEL
        jp res_abandonne

.reussi
        ld a,15
        call pause
        ld de,res_envoi+1       ; version, puis nom
        ld a,'1'
        ld (de),a
        inc de
        ld hl,res_nom
        call copie_texte
        ld a,'H'
        call res_dit
        ld a,'H'
        call res_attends
        ld a,(res_msg+2)        ; "H1S" : le serveur comprend S
        cp 'S'
        jr nz,.ancien
        ld (res_confirme),a
        call confirme_tir       ; annonce les suivants
.ancien
        xor a
        ld (res_envoi+1),a
        ld a,(res_choix)
        cp 2
        jr nz,.choix
        ld hl,res_code
        ld de,res_envoi+1
        call copie_texte
.choix
        ld a,(res_choix)
        ld hl,res_types
        call texte_table_a
        call res_dit
        xor a
        ld (res_code),a
        ld a,(res_choix)
        dec a
        jr nz,.reunit
        ld a,'C'                ; montre le code
        call res_attends
        ld a,T_CREER
        call page_ouvre
        ld a,CYAN
        ld (couleur),a
        ld a,T_DONNEZ
        call texte_adresse
        ld e,80
        call texte_centre
        ld a,JAUNE
        ld (couleur),a
        ld hl,res_msg+1
        ld e,100
        call texte_centre
        call page_montre
.reunit
        ld a,T_ATTENTE
        call affiche_texte
        ld a,'D'                ; deux joueurs réunis
        call res_attends

; ---------------------------------------------
; Une partie. Le nom de l'adversaire est dans res_msg.
; ---------------------------------------------
res_manche:
        ld hl,res_msg+1
        ld de,res_adverse
        ld bc,NOM_MAX
        ldir
        xor a
        ld (de),a
        call son_coupe
        call ecran_jeu
        xor a
        ld (pos_x),a
        ld (pos_y),a
        ld (dir),a
        call place_joueur

        ld hl,camp_joueur+BAT_X ; F : colonne, ligne, sens de chaque bateau
        ld de,res_envoi+1
        ld b,NB_BATEAUX
.bateau
        push hl
        push bc
        ld bc,5
        call .champ
        call .champ
        call .champ
        pop bc
        pop hl
        inc hl
        djnz .bateau
        xor a
        ld (de),a
        ld a,'F'
        call res_dit
        ld a,T_ATTENTE
        call affiche_texte
        ld a,'G'
        call res_attends
        ld a,CAMP_ORDI          ; flotte adverse inconnue
        call ouvre_camp
        call prepare_partie
        call records_commence
        ld a,(res_msg+1)
        cp '1'
        jr nz,.adverse
.joueur
        call tour_joueur
        ld a,(camp_ordi+TOTAL)
        or a
        jr z,.finie
.adverse
        call tour_ordi
        ld a,(camp_joueur+TOTAL)
        or a
        jr nz,.joueur
.finie
        ld a,'V'                ; flotte adverse
        call res_attends
        ld a,CAMP_ORDI
        call choisit_camp
        xor a
        ld (num),a
        ld hl,res_msg+2
.devoile
        call res_pose
        ld a,(num)
        cp NB_BATEAUX
        jr nz,.devoile
        xor a
        ld (res_info),a
        ld a,(camp_ordi+TOTAL)
        or a
        ld a,CAMP_ORDI          ; camp du perdant
        jr z,.perdant
        xor a
.perdant
        push af
        call records_ajoute
        pop af
        call ecran_fin
        xor a
        ld (res_fini),a
        ld (res_encore),a
        call res_verifie
        ld a,'N'                ; nouvelle partie
        call res_dit_seul
        ld a,T_ATTENTE
        call affiche_texte
        ld a,'D'
        call res_attends
        jp res_manche
.champ
        ld a,(hl)
        add a,'0'
        ld (de),a
        inc de
        add hl,bc
        ret

; Pose le bateau num du camp choisi, lu en HL. Avance HL.
res_pose:
        ld de,pos_x
        ld b,3                  ; pos_x, pos_y et dir se suivent
.chiffre
        ld a,(hl)
        and 15
        ld (de),a
        inc hl
        inc de
        djnz .chiffre
        push hl
        call pose_bateau
        pop hl
        ret

; ---------------------------------------------
; Tir du joueur en (pos_x, pos_y). Même retour que tire.
; ---------------------------------------------
tire_adverse:
        ld a,(res_etat)
        or a
        jp z,tire
        call case_visee
        push hl
        ld de,TIRS
        add hl,de
        ld a,(hl)
        pop hl
        or a
        ld a,TIR_REFUSE
        ret nz
        push hl
        ld hl,res_envoi+1
        ld a,(pos_x)
        add a,'0'
        ld (hl),a
        inc hl
        ld a,(pos_y)
        add a,'0'
        ld (hl),a
        inc hl
        ld (hl),0
        ld a,'T'
        call res_dit
        ld b,DELAI_REPONSE      ; le serveur garde ce tir tant que l'autre joueur regarde le précédent
.vite
        call attend_trame
        ld a,(res_nb)
        or a
        jr nz,.repond
        djnz .vite
        ld a,T_REGARDE
        call affiche_texte
.repond
        ld a,'T'
        call res_attends
        pop hl                  ; case de la flotte
        push hl
        ld de,TIRS
        add hl,de
        ld (hl),1
        ld a,(res_msg+3)
        cp '0'
        jr nz,.touche
        pop hl
        ld a,TIR_EAU
        ret
.touche
        ld (hl),2
        pop hl
; Bateau encore inconnu : avec le numéro 6, montre_camp lit TOTAL à la place
; de BAT_RESTE. TOTAL n'est pas nul tant qu'un bateau reste.
        ld (hl),NB_BATEAUX+1
        ld hl,camp_ordi+TOTAL
        dec (hl)
        cp '2'
        ld a,TIR_TOUCHE
        ret nz
        ld hl,(pos_x)
        push hl
        ld a,(res_msg+4)
        and 15
        ld (num),a
        ld (tir_num),a
        ld e,a
        ld d,0
        ld hl,camp_ordi+BAT_RESTE
        add hl,de
        ld (hl),0
        ld hl,res_msg+5
        call res_pose
        pop hl
        ld (pos_x),hl
        ld a,TIR_COULE
        ret

; Choisit la case du tir adverse, dans pos_x et pos_y.
choisit_adverse:
        ld a,(res_etat)
        or a
        jp z,ia_choisit
        ld a,'O'
        call res_attends
        ld a,(res_msg+1)
        and 15
        ld (pos_x),a
        ld a,(res_msg+2)
        and 15
        ld (pos_y),a
        ret

; Le dernier tir reçu est montré : l'adversaire peut tirer de nouveau.
confirme_tir:
        ld a,(res_etat)
        or a
        ret z
        ld a,(res_confirme)
        or a
        ret z
        ld a,'S'
        jp res_dit_seul

; ---------------------------------------------
; Attente et fin de liaison
; ---------------------------------------------

; Attend un message de type A. Ignore les autres, sauf une erreur.
res_attends:
        ld (res_type),a
.trame
        call attend_trame
.message
        call res_prend
        jr nc,.rien
        ld a,(res_msg)
        ld hl,res_type
        cp (hl)
        ret z
        cp 'E'
        jr nz,.message
        ld a,(res_msg+1)
        cp '3'
        ld b,RAISON_CODE
        jr z,.erreur
        cp '7'
        ld b,RAISON_PLEIN
        jr z,.erreur
        ld b,RAISON_REFUS
.erreur
        ld a,b
        jr res_abandonne
.rien
        call res_verifie
        call res_stop
        jr .trame

; Quitte la partie si la touche ESC est frappée. Oublie les autres.
res_stop:
        call prend_touche
        ret nc
        and 127
        cp T_ESC
        jr nz,res_stop
        jr res_quitte

; Quitte la partie si l'adversaire est parti ou si la liaison est coupée.
res_verifie:
        ld a,(res_parti)
        or a
        ld a,RAISON_PARTI
        jr nz,res_abandonne
        ld a,(res_perdu)
        or a
        ret z
        ld a,RAISON_PERDU
        jr res_abandonne

res_quitte:
        xor a                   ; RAISON_AUCUNE

; Raccroche et revient au menu réseau, quel que soit l'appelant.
res_abandonne:
        ld sp,(res_pile)
        ld (res_raison),a
        call viseur_cache
        call son_coupe
        call modem_ferme
        jp res_menu

; Appelée par attend_action pendant une partie en réseau.
attend_reseau:
        ld a,(res_fini)
        or a
        jr z,res_verifie
        ld b,2                  ; écran de fin : informe sans quitter
        ld a,(res_parti)
        ld hl,res_perdu
        or (hl)
        jr nz,.info
        dec b
        ld a,(res_encore)
        or a
        ret z
.info
        ld hl,res_info
        ld a,(hl)
        cp b
        ret z
        ld (hl),b
; Écrit le message de l'écran de fin.
texte_fin:
        ld a,(res_etat)
        or a
        ld a,T_FIN
        jr z,.ecrit
        ld a,(res_info)
        ld hl,textes_info
        call texte_table_a
.ecrit
        jp affiche_texte

textes_info:    db T_FIN,T_ENCORE,T_PARTI
raison_textes:  db T_MENU_BAS,T_PARTI_MENU,T_PERDUE,T_CODE_FAUX,T_PLEIN,T_REFUS,T_ECHEC,T_MODEM
menu_reseau:
        db RES_MENU_Y,RES_MENU_PAS,T_HASARD,T_CREER,T_REJOINDRE,T_NOM,T_SERVEUR,T_RETOUR
champ_code:
        dw res_code
        db CODE_MAX,66,RES_MENU_Y+2*RES_MENU_PAS
champ_nom:
        dw res_nom
        db NOM_MAX,28,RES_MENU_Y+3*RES_MENU_PAS
champ_adresse:
        dw res_adresse
        db ADRESSE_MAX,28,RES_MENU_Y+4*RES_MENU_PAS
res_types:      db "ACJ"

        include "serveur.asm"
