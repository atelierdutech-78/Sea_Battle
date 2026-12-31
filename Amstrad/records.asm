; =============================================
; Records : tableau des 48 dernières parties, sauvegarde sur disquette ou cassette
;
; rec_image contient l'image exacte du fichier.
; Le format est le même sur C64, Amiga et PC (voir pc/src/records.rs) :
;   0-3 "BNR1"   4-5 parties jouées depuis le début, octet haut en premier
;   6 nombre de parties   7 somme des octets 4 à 6 et des parties
; puis 16 octets par partie, voir P_...
; Sur disquette, AMSDOS ajoute son en-tête de 128 octets devant.
; =============================================

REC_TOTAL       equ 4
REC_NB          equ 6
REC_SOMME       equ 7
P_GAGNE         equ 8           ; avant : le nom, 8 caractères complétés par des 0
P_TIRS          equ 9
P_MIN           equ 10
P_SEC           equ 11
P_RESEAU        equ 12          ; 1 = en réseau, 0 = contre l'ordinateur
REC_PAR_PAGE    equ 12
REC_Y           equ 42          ; première partie
REC_PAS         equ 9
REC_TOTAUX_Y    equ 156
REC_BAS_Y       equ 172
CASSETTE_CHOIX  equ 2
ERREUR_ABSENT   equ 146         ; AMSDOS : fichier introuvable
MOTEUR          equ &BE5F       ; AMSDOS : 1 = le moteur tourne

rec_vide:       db "BNR1"

; Retient l'heure du début de la bataille.
records_commence:
        di
        ld hl,(horloge)
        ld (rec_debut),hl
        ld hl,(horloge+2)
        ld (rec_debut+2),hl
        ei
        ret

; ---------------------------------------------
; Ajoute la partie finie. A = camp du perdant.
; ---------------------------------------------
records_ajoute:
        push af
        call rec_place          ; IX = partie vide
        ld a,(res_etat)
        or a
        jr z,.ordinateur
        ld (ix+P_RESEAU),1
        push ix
        pop de
        ld hl,res_adverse
        ld b,NOM_MAX
.nom
        ld a,(hl)
        or a
        jr z,.ordinateur
        ld (de),a
        inc hl
        inc de
        djnz .nom
.ordinateur
        pop af
        ld (ix+P_GAGNE),a       ; 1 si l'ordinateur ou l'adversaire perd
        ld hl,camp_ordi+TIRS    ; tirs du joueur
        ld bc,100*256
.case
        ld a,(hl)
        or a
        jr z,.vide
        inc c
.vide
        inc hl
        djnz .case
        ld (ix+P_TIRS),c

        di
        ld hl,(horloge)
        ld bc,(horloge+2)
        ei
        ld de,(rec_debut)       ; durée en trames : C, HL
        or a
        sbc hl,de
        ld a,c
        ld de,(rec_debut+2)
        sbc a,e
        ld c,a
        ld de,3000              ; une minute
        ld b,0
.minute
        ld a,b
        cp 100
        jr z,.maximum
        or a
        sbc hl,de
        ld a,c
        sbc a,0
        jr c,.reste
        ld c,a
        inc b
        jr .minute
.maximum
        ld b,99                 ; 99:59 au plus
        ld c,59
        jr .duree
.reste
        add hl,de
        ld de,50
        ld c,-1
.seconde
        inc c
        or a
        sbc hl,de
        jr nc,.seconde
.duree
        ld (ix+P_MIN),b
        ld (ix+P_SEC),c
        ld hl,rec_neuves
        ld a,(hl)
        cp REC_MAX
        ret z
        inc (hl)
        ret

; Ajoute une partie vide à la fin, et rend son adresse dans IX. La plus ancienne s'en va si le tableau est plein.
rec_place:
        ld hl,rec_image+REC_NB
        ld a,(hl)
        cp REC_MAX
        jr nz,.libre
        dec (hl)
        ld hl,rec_image+REC_ENTETE+P_TAILLE
        ld de,rec_image+REC_ENTETE
        ld bc,(REC_MAX-1)*P_TAILLE
        ldir
        ld hl,rec_image+REC_NB
.libre
        ld a,(hl)
        inc (hl)
        call rec_adresse
        push hl
        pop ix
        ld b,P_TAILLE
.zero
        ld (hl),0
        inc hl
        djnz .zero
        ld hl,rec_image+REC_TOTAL+1     ; octet haut en premier
        inc (hl)
        ret nz
        dec hl
        inc (hl)
        ret

; HL = adresse de la partie A.
rec_adresse:
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,rec_image+REC_ENTETE
        add hl,de
        ret

; ---------------------------------------------
; Page des records, depuis le titre.
; ---------------------------------------------
ecran_records:
        ld a,T_REC_BAS          ; message à montrer
        ld (rec_message),a
.ouvre
        call rec_derniere       ; les parties les plus récentes
        ld (rec_page),a
        ld a,T_REC_TITRE
        call page_ouvre
        ld hl,textes_records
        call ecrit_textes
        call rec_dessine
        call page_montre
        jr .message
.montre
        call rec_dessine
.message
        ld a,(rec_message)
        call affiche_texte
        ld a,T_REC_BAS
        ld (rec_message),a
        call oublie_saisie
.attend
        call attend_trame
        call prend_touche
        jr c,.touche
        call lit_joystick
.action
        cp ACT_VALIDE
        ret z
        cp ACT_HAUT
        jr z,.haut
        cp ACT_BAS
        jr nz,.attend
        call rec_derniere
        ld hl,rec_page
        cp (hl)
        jr z,.attend
        inc (hl)
        jr .montre
.haut
        ld hl,rec_page
        ld a,(hl)
        or a
        jr z,.attend
        dec (hl)
        jr .montre
.touche
        and 127
        ld b,ACT_HAUT
        cp T_CURS_HAUT
        jr z,.trouvee
        inc b
        cp T_CURS_BAS
        jr z,.trouvee
        ld b,ACT_VALIDE
        cp T_RETURN
        jr z,.trouvee
        cp T_ENTER
        jr z,.trouvee
        cp T_ESPACE
        jr z,.trouvee
        cp T_ESC
        jr z,.trouvee
        cp 4                    ; f6
        jr z,.trouvee
        call caractere_touche
        ld c,0
        cp 'S'
        jr z,.sauve
        inc c
        cp 'C'
        jr z,.disque
        cp 'L'
        jr nz,.attend
        jr .disque
.trouvee
        ld a,b
        jr .action
.sauve
        ld a,(rec_image+REC_NB) ; rien à sauver
        or a
        jr nz,.disque
        ld a,SON_REFUS
        call joue_son
        ld a,T_REC_VIDE
        ld (rec_message),a
        jp .message
.disque
        ld a,c
        ld (rec_charge),a
        call rec_disque
        ld (rec_message),a
        jp .ouvre

; Rend dans A le numéro de la dernière page.
rec_derniere:
        ld a,(rec_image+REC_NB)
        or a
        ret z
        dec a
        ld b,-1
.page
        inc b
        sub REC_PAR_PAGE
        jr nc,.page
        ld a,b
        ret

rec_dessine:
        ld e,REC_Y
        ld c,REC_TOTAUX_Y+8-REC_Y
        call efface_lignes
        ld de,tampon            ; PAGE 1/1
        ld a,T_REC_PAGE
        call texte_copie
        ld a,' '
        ld (de),a
        inc de
        ld a,(rec_page)
        call .chiffre
        ld a,'/'
        ld (de),a
        inc de
        call rec_derniere
        call .chiffre
        xor a
        ld (de),a
        ld a,CYAN
        ld (couleur),a
        ld hl,tampon
        ld de,58*256+REC_BAS_Y
        call texte

        ld a,(rec_image+REC_NB) ; totaux
        ld b,a
        ld c,0                  ; parties gagnées
        or a
        jr z,.compte
        ld hl,rec_image+REC_ENTETE+P_GAGNE
        ld de,P_TAILLE
.une
        ld a,(hl)
        add a,c
        ld c,a
        add hl,de
        djnz .une
.compte
        ld a,(rec_image+REC_NB)
        ld b,a
        ld de,tampon
        push bc
        ld a,b
        ld b,T_REC_PARTIES
        call .total
        call .espaces
        pop bc
        push bc
        ld a,c
        ld b,T_REC_GAGNEES
        call .total
        call .espaces
        pop bc
        ld a,b
        sub c
        ld b,T_REC_PERDUES
        call .total
        ld hl,tampon
        ld e,REC_TOTAUX_Y
        call texte_centre

        ld a,(rec_image+REC_NB)
        or a
        jr nz,.liste
        ld a,BLANC
        ld (couleur),a
        ld a,T_REC_VIDE
        call texte_adresse
        ld e,90
        jp texte_centre
.liste
        ld a,(rec_page)         ; première partie de la page : * 12
        add a,a
        add a,a
        ld b,a
        add a,a
        add a,b
        ld (rec_place_n),a
        ld a,REC_Y
        ld (rec_y),a
        ld b,REC_PAR_PAGE
.partie
        ld a,(rec_place_n)
        ld hl,rec_image+REC_NB
        cp (hl)
        ret nc
        push bc
        call rec_ecrit
        ld hl,rec_place_n
        inc (hl)
        ld hl,rec_y
        ld a,(hl)
        add a,REC_PAS
        ld (hl),a
        pop bc
        djnz .partie
        ret
.chiffre
        add a,'1'
        ld (de),a
        inc de
        ret
.espaces
        ld a,' '
        ld b,3
.espace
        ld (de),a
        inc de
        djnz .espace
        ret
; Écrit en DE le nombre A, un espace et le texte B.
.total
        push bc
        ld l,a
        ld h,0
        ld c,0
        call ecrit_nombre
        pop bc
        ld a,' '
        ld (de),a
        inc de
        ld a,b
        jp texte_copie

; Écrit la partie rec_place_n à la ligne rec_y.
rec_ecrit:
        ld a,(rec_place_n)
        call rec_adresse
        push hl
        pop ix
        ld a,(rec_image+REC_TOTAL)      ; numéro : total - nombre + place + 1, modulo 1000
        ld h,a
        ld a,(rec_image+REC_TOTAL+1)
        ld l,a
        ld a,(rec_image+REC_NB)
        ld e,a
        ld d,0
        or a
        sbc hl,de
        ld a,(rec_place_n)
        ld e,a
        inc e
        add hl,de
        ld de,1000
.mille
        or a
        sbc hl,de
        jr nc,.mille
        add hl,de
        ld c,' '
        ld de,tampon
        call ecrit_nombre
        ld bc,0*256+CYAN
        call .tampon
        ld bc,10*256+BLANC
        ld a,(ix+P_RESEAU)
        or a
        ld a,T_REC_ORDI
        jr z,.texte_nom
        push bc
        push ix                 ; un nom de 8 lettres n'a pas de 0
        pop hl
        ld de,tampon
        ld bc,8
        ldir
        xor a
        ld (de),a
        pop bc
        call .tampon
        jr .resultat
.texte_nom
        call .texte
.resultat
        ld bc,34*256+JAUNE
        ld a,(ix+P_GAGNE)
        or a
        ld a,T_REC_GAGNE
        jr nz,.gagnee
        ld bc,34*256+CYAN
        ld a,T_REC_PERDU
.gagnee
        call .texte
        ld l,(ix+P_TIRS)
        ld h,0
        ld c,' '
        ld de,tampon
        call ecrit_nombre
        ld bc,54*256+BLANC
        call .tampon
        ld de,tampon
        ld a,(ix+P_MIN)
        call .deux
        ld a,':'
        ld (de),a
        inc de
        ld a,(ix+P_SEC)
        call .deux
        xor a
        ld (de),a
        ld bc,66*256+BLANC
; Écrit tampon à l'octet B, couleur C.
.tampon
        ld hl,tampon
.ecrit
        ld a,c
        ld (couleur),a
        ld d,b
        ld a,(rec_y)
        ld e,a
        jp texte
.texte
        push bc
        call texte_adresse
        pop bc
        jr .ecrit
.deux
        ld b,'0'-1
.dix
        inc b
        sub 10
        jr nc,.dix
        add a,10+'0'
        ld c,a
        ld a,b
        ld (de),a
        inc de
        ld a,c
        ld (de),a
        inc de
        ret

; ---------------------------------------------
; Sauve (rec_charge = 0) ou charge (1). Rend dans A le message à montrer.
; ---------------------------------------------
rec_disque:
        call rec_page_disque
        ld a,T_CONFIRME
        call affiche_texte
        call page_montre
        ld a,(rec_lecteur)
        ld b,4
        ld hl,menu_disques
        call menu_choisit
        cp 3
        ld b,T_REC_BAS
        jp nc,.rend
        ld (rec_lecteur),a
        call rec_page_disque
        ld a,(rec_lecteur)
        cp CASSETTE_CHOIX
        jr z,.cassette
        ld hl,textes_insere
        call ecrit_textes
        ld b,T_DISQUE_A
        ld a,(rec_lecteur)
        add a,b                 ; T_DISQUE_B suit
        jr .support
.cassette
        ld a,(rec_charge)
        or a
        ld a,T_ENREGISTRE
        jr z,.consigne
        ld a,T_LECTURE
.consigne
        ld b,a
        ld a,BLANC
        ld (couleur),a
        ld a,b
        call texte_adresse
        ld de,60
        call texte
        ld a,T_CASSETTE
.support
        ld b,a
        ld a,CYAN
        ld (couleur),a
        ld a,b
        call texte_adresse
        ld de,2*256+100
        call texte
        ld a,T_FICHIER
        call texte_adresse
        ld de,2*256+118
        call texte
        ld a,T_CONFIRME
        call affiche_texte
        call page_montre
        call rec_confirme
        ld b,T_REC_BAS
        jp nz,.rend

        call disque_debut
        jr nc,.erreur
        ld a,(rec_charge)
        or a
        jr nz,.charge
        ld a,(rec_lecteur)      ; sauver : un fichier est-il déjà là ?
        cp CASSETTE_CHOIX
        jr z,.ecrit
        call rec_ouvre
        jr c,.existe
        cp ERREUR_ABSENT
        jr z,.ecrit
        jr .erreur
.existe
        call CAS_IN_ABANDON
        call disque_fin
        ld a,T_EXISTE
        call affiche_texte
        call rec_confirme
        ld b,T_REC_BAS
        jr nz,.rend
        call disque_debut
        jr nc,.erreur
.ecrit
        call rec_sauve
        jr nc,.erreur
        xor a
        ld (rec_neuves),a
        ld b,T_SAUVES
        jr .ferme

.charge
        call rec_ouvre
        jr c,.lit
        ld b,T_ABSENT
        cp ERREUR_ABSENT
        jr z,.echec
        jr .erreur
.lit
        ld hl,TAILLE_REC        ; plus long qu'un fichier juste
        or a
        sbc hl,bc
        jr c,.abime
        ld (rec_long),bc
        ld hl,rec_lu
        call CAS_IN_DIRECT
        jr nc,.lecture_fausse
        call CAS_IN_CLOSE
        call rec_verifie
        ld b,T_ABIME
        jr nz,.echec
        call rec_reprend
        ld b,T_CHARGES
.ferme
        push bc
        call disque_fin
        pop bc
.rend
        ld a,b
        ret
.abime
        call CAS_IN_ABANDON
        ld b,T_ABIME
        jr .echec
.lecture_fausse
        call CAS_IN_ABANDON
.erreur
        ld b,T_DISQUE_ERREUR
.echec
        push bc
        call disque_fin
        ld a,SON_REFUS
        call joue_son
        pop bc
        ld a,b
        ret

; Page avec SAUVER ou CHARGER en titre.
rec_page_disque:
        ld a,(rec_charge)
        or a
        ld a,T_SAUVER_TITRE
        jp z,page_ouvre
        ld a,T_CHARGER_TITRE
        jp page_ouvre

; Attend RETURN ou le feu. Rend Z = 0 avec ESC.
rec_confirme:
        call oublie_saisie
.attend
        call attend_action
        cp ACT_VALIDE
        ret z
        cp ACT_QUITTE
        jr nz,.attend
        or a
        ret

; ---------------------------------------------
; Le système reprend la machine pour l'accès au disque ou à la cassette.
; Retenue à 0 = le support choisi n'existe pas.
; ---------------------------------------------
disque_debut:
        ld a,T_PATIENTE
        call affiche_texte
        call son_coupe
        call attend_trame
        call systeme_rend
        ld a,1                  ; pas de message du système à l'écran
        call CAS_NOISY
        ld a,(rec_lecteur)
        cp CASSETTE_CHOIX
        jr z,.cassette
        ld a,(disque_present)
        or a
        ret z
        ld hl,commande_disc
        xor a
        call commande
        ld hl,commande_erreurs  ; une erreur revient au jeu, sans question du système
        ld a,255
        call commande
        ld a,(rec_lecteur)
        or a
        ld hl,commande_a
        jr z,.lecteur
        ld hl,commande_b
.lecteur
        xor a
        call commande
        scf
        ret
.cassette
        ld a,(disque_present)
        or a
        scf
        ret z
        ld hl,commande_tape
        xor a
        call commande
        scf
        ret

; Lance la commande externe HL. A = valeur à lui donner.
commande:
        push af
        call KL_FIND_COMMAND
        pop de
        ret nc
        ld a,d
        jp &001B                ; KL FAR PCHL : C = ROM, HL = adresse

; Reprend la machine.
disque_fin:
        ld a,(disque_present)
        or a
        jr z,.reprend
        ld hl,commande_disc
        xor a
        call commande
        di
        ld bc,&FA7E             ; arrête le moteur : AMSDOS ne pourra plus le faire
        xor a
        out (c),a
        ld (MOTEUR),a
.reprend
        call systeme_prend
        call oublie_saisie
        jp musique_lance

commande_b:     db 'B'+128
commande_disc:  db "DIS",'C'+128
commande_tape:  db "TAP",'E'+128
commande_erreurs: db 129        ; BIOS SET MESSAGE
rec_nom:        db "BNRECORD.DAT"
REC_NOM_LONG    equ $-rec_nom

; Ouvre le fichier. Retenue à 1 = ouvert, longueur dans BC. Sinon, A = numéro de l'erreur.
rec_ouvre:
        ld b,REC_NOM_LONG
        ld hl,rec_nom
        ld de,tampon_disque
        jp CAS_IN_OPEN

; Écrit le fichier. Retenue à 0 en cas d'erreur.
rec_sauve:
        ld ix,rec_image
        call rec_somme
        ld (rec_image+REC_SOMME),a
        ld b,REC_NOM_LONG
        ld hl,rec_nom
        ld de,tampon_disque
        call CAS_OUT_OPEN
        ret nc
        ld a,(rec_image+REC_NB)
        call rec_adresse        ; fin du tableau
        ld de,65536-rec_image
        add hl,de
        ex de,hl                ; DE = longueur
        ld hl,rec_image
        ld bc,0
        ld a,2                  ; fichier binaire
        call CAS_OUT_DIRECT
        jr nc,.abandonne
        call CAS_OUT_CLOSE
        ret c
.abandonne
        call CAS_OUT_ABANDON
        or a
        ret

; Contrôle le fichier lu, de longueur rec_long. Rend Z = 1 s'il est juste.
rec_verifie:
        ld hl,rec_lu
        ld de,rec_vide
        ld b,4
.signature
        ld a,(de)
        cp (hl)
        ret nz
        inc hl
        inc de
        djnz .signature
        ld a,(rec_lu+REC_NB)
        cp REC_MAX+1
        jr nc,.faux
        ld c,a
        ld a,(rec_lu+REC_TOTAL) ; pas plus de parties que le total
        or a
        jr nz,.total
        ld a,(rec_lu+REC_TOTAL+1)
        cp c
        jr c,.faux
.total
        ld a,c
        call rec_adresse
        ld de,65536-rec_image
        add hl,de
        ld de,(rec_long)
        or a
        sbc hl,de
        ret nz
        ld ix,rec_lu
        call rec_somme
        ld hl,rec_lu+REC_SOMME
        cp (hl)
        ret
.faux
        or 1
        ret

; Rend dans A la somme du tableau IX.
rec_somme:
        ld a,(ix+REC_NB)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld b,h
        ld c,l
        ld a,(ix+4)
        add a,(ix+5)
        add a,(ix+6)
        ld e,a
        push ix
        pop hl
        ld a,l
        add a,REC_ENTETE
        ld l,a
        jr nc,.octet
        inc h
.octet
        ld a,b
        or c
        ld a,e
        ret z
        add a,(hl)
        ld e,a
        inc hl
        dec bc
        jr .octet

; Prend le tableau lu, puis remet à la fin les parties pas encore sauvées.
rec_reprend:
        ld a,(rec_neuves)
        ld b,a
        ld a,(rec_image+REC_NB)
        sub b
        call rec_adresse
        ld de,rec_neuf
        ld bc,REC_MAX*P_TAILLE  ; copie tout, même la suite inutile
        ldir
        ld hl,rec_lu
        ld de,rec_image
        ld bc,TAILLE_REC
        ldir
        ld hl,rec_neuf
        ld a,(rec_neuves)
        or a
        ret z
        ld b,a
.remet
        push bc
        push hl
        call rec_place
        push ix
        pop de
        pop hl
        ld bc,P_TAILLE
        ldir
        pop bc
        djnz .remet
        ret

textes_records:
        db 2,30,CYAN,T_REC_ENTETE
        db 2,REC_BAS_Y,BLANC,T_REC_SAUVE
        db 28,REC_BAS_Y,BLANC,T_REC_CHARGE
        db 255
textes_insere:
        db 2,56,BLANC,T_INSERE_1
        db 2,74,CYAN,T_INSERE_2
        db 255
menu_disques:
        db 56,20,T_DISQUE_A,T_DISQUE_B,T_CASSETTE,T_RETOUR
