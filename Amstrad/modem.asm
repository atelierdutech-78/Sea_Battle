; =============================================
; Port série, modem Hayes et lignes numérotées
; Protocole : Docker_Server/PROTOCOLE.md
;
; Deux interfaces sont reconnues :
;   1  RS232C d'Amstrad et compatibles : Z80 DART en &FADC, 8253 en &FBDC, 4800 bauds
;   2  USIfAC : données en &FBD0, état en &FBD1 ; sa vitesse n'est pas changée
; Le DART garde seulement trois octets : l'interruption les range 300 fois par
; seconde dans res_file. Une fois par trame, res_trame lit cette file : elle répond
; seule aux lignes R et P, et range les messages du jeu dans res_messages.
; =============================================

DART_DONNEE     equ &FADC
DART_ORDRE      equ &FADD
MINUTEUR_TX     equ &FBDC
MINUTEUR_RX     equ &FBDD
MINUTEUR_MODE   equ &FBDF
DIVISEUR        equ 26          ; 2 MHz / 16 / 26 = 4808 bauds
USIFAC_DONNEE   equ &FBD0
USIFAC_ETAT     equ &FBD1
SILENCE_MAX     equ 35          ; secondes ; le serveur envoie P toutes les 10 secondes

; ---------------------------------------------
; Cherche une interface et prépare la liaison. Retenue à 1 = pas de modem.
; ---------------------------------------------
modem_ouvre:
        xor a
        ld (res_etat),a         ; l'interruption ne lit plus le port
        ld hl,res_etat
        ld b,res_fin-res_etat
.zero
        ld (hl),a
        inc hl
        djnz .zero
        call serie_cherche
        ret c
        ld a,1
        ld (res_etat),a
        ld b,3                  ; le modem doit répondre OK
.essai
        push bc
        ld hl,msg_at
        call modem_texte
        ld b,50
.attend
        call attend_trame
        ld a,(res_ok)
        or a
        jr nz,.pret
        djnz .attend
        pop bc
        djnz .essai
        scf
        ret
.pret
        pop bc
        or a
        ret

serie_cherche:
        ld bc,DART_ORDRE        ; DART : après une remise à zéro, l'émetteur est vide
        ld a,&18
        out (c),a
        nop
        nop
        nop
        nop
        in a,(c)
        and 7
        cp 4
        jr nz,.usifac
        ld hl,reglages_dart
        ld a,8
.reglage
        ld e,(hl)
        inc hl
        out (c),e
        dec a
        jr nz,.reglage
        ld bc,MINUTEUR_MODE     ; compteurs 0 et 1 : mode 3
        ld a,&36
        out (c),a
        ld a,&76
        out (c),a
        ld bc,MINUTEUR_TX
        call .diviseur
        ld bc,MINUTEUR_RX
        call .diviseur
        ld a,1
        jr .trouvee
.diviseur
        ld a,DIVISEUR
        out (c),a
        xor a
        out (c),a
        ret
.usifac
        ld de,2100              ; état : 1 = rien, 255 = un octet attend ; vide la mémoire de l'interface
.vide
        ld bc,USIFAC_ETAT
        in a,(c)
        cp 1
        jr z,.deux
        inc a
        jr nz,.absente
        dec c
        in a,(c)
        dec de
        ld a,d
        or e
        jr nz,.vide
.absente
        scf
        ret
.deux
        inc a
.trouvee
        ld (serie_type),a
        or a
        ret
; Registre, valeur : 16 x la vitesse et 1 stop, réception 8 bits, émission 8 bits avec DTR et RTS, sans interruption.
reglages_dart:  db 4,&44,3,&C1,5,&EA,1,0

; Range dans la file les octets reçus. Appelée par l'interruption.
serie_lit:
        ld a,(serie_type)
        dec a
        jr nz,.usifac
.dart
        ld bc,DART_ORDRE
        in a,(c)
        rra
        ret nc
        dec c
        in a,(c)
        call .range
        jr .dart
.usifac
        ld e,40                 ; pas plus de 40 octets à la fois
.suite
        ld bc,USIFAC_ETAT
        in a,(c)
        dec a
        ret z
        dec c
        in a,(c)
        call .range
        dec e
        jr nz,.suite
        ret
.range
        ld hl,res_tete
        ld b,(hl)
        inc (hl)
        ld l,b
        ld h,res_file/256
        ld (hl),a
        ret

; Envoie l'octet A. Conserve tout. Abandonne si l'émetteur reste plein.
modem_envoie:
        push bc
        push de
        push af
        ld a,(serie_type)
        dec a
        jr nz,.usifac
        ld de,2000
.attend
        ld bc,DART_ORDRE
        in a,(c)
        and 4
        jr nz,.pret
        dec de
        ld a,d
        or e
        jr nz,.attend
.pret
        pop af
        ld bc,DART_DONNEE
        out (c),a
        pop de
        pop bc
        ret
.usifac
        pop af
        ld bc,USIFAC_DONNEE
        out (c),a
        pop de
        pop bc
        ret

; Envoie le texte HL, fini par 0.
modem_texte:
        ld a,(hl)
        or a
        ret z
        call modem_envoie
        inc hl
        jr modem_texte

; Compose l'adresse res_adresse.
modem_appelle:
        ld hl,msg_atdt
        call modem_texte
        ld hl,res_adresse
        call modem_texte
        ld a,13
        jr modem_envoie

; Quitte le serveur, raccroche et ferme le port.
modem_ferme:
        ld a,(res_etat)
        or a
        ret z
        ld a,(res_connecte)
        or a
        jr z,.coupe
        ld a,(res_perdu)
        or a
        jr nz,.coupe
        ld a,'B'                ; le serveur ferme la liaison
        call res_dit_seul
        ld b,50
.attend
        call attend_trame
        ld a,(res_perdu)
        or a
        jr nz,.coupe
        djnz .attend
        ld a,60                 ; pas de réponse : ordres du modem
        call pause
        ld hl,msg_plus
        call modem_texte
        ld a,60
        call pause
.coupe
        ld hl,msg_ath           ; annule aussi un appel en cours
        call modem_texte
        ld a,10
        call pause
        xor a
        ld (res_etat),a
        ld a,(serie_type)
        dec a
        ret nz
        ld bc,DART_ORDRE        ; DTR au repos
        ld a,5
        out (c),a
        ld a,&68
        out (c),a
        ret

msg_at:         db 13,"AT",13,0
msg_atdt:       db "ATDT",0
msg_plus:       db "+++",0
msg_ath:        db "ATH",13,0

; ---------------------------------------------
; Appelée à chaque trame par attend_trame. Change tout sauf IX et IY.
; ---------------------------------------------
res_trame:
        ld hl,res_queue
        ld a,(res_tete)
        cp (hl)
        jr z,.vide
        ld e,(hl)
        inc (hl)
        ld d,res_file/256
        ld a,(de)
        call res_octet
        jr res_trame
.vide
        ld hl,res_trames
        inc (hl)
        ld a,(hl)
        cp 50
        ret nz
        ld (hl),0
        ld a,(res_connecte)
        or a
        ret z
        ld hl,res_silence
        inc (hl)
        ld a,(hl)
        cp SILENCE_MAX
        ret c
        ld (res_perdu),a
        ret

; Traite l'octet reçu A.
res_octet:
        ld b,a
        xor a
        ld (res_trames),a
        ld (res_silence),a
        ld a,(res_dans)
        or a
        jr nz,.dedans
        ld a,b
        cp '>'
        jr z,.neuve
; Hors d'une ligne : cherche OK, CONNECT et CARRIER (de NO CARRIER).
        ld hl,res_pos_ok
        ld de,msg_ok
        ld c,2
        call .cherche
        jr nz,.pas_ok
        ld (res_ok),a
.pas_ok
        ld hl,res_pos_connect
        ld de,msg_connect
        ld c,7
        call .cherche
        jr nz,.pas_connect
        ld (res_connecte),a
.pas_connect
        ld hl,res_pos_carrier
        ld de,msg_carrier
        ld c,7
        call .cherche
        ret nz
        ld (res_perdu),a
        ret
; Compare l'octet B au texte DE de C lettres. HL = lettres déjà vues. Z = 1 et A non nul quand il est complet.
.cherche
        push de
        ld a,(hl)
        add a,e
        ld e,a
        ld a,d
        adc a,0
        ld d,a
        ld a,(de)
        pop de
        cp b
        jr z,.suite
        ld (hl),0
        ld a,(de)
        cp b
        ret nz
.suite
        inc (hl)
        ld a,(hl)
        cp c
        ret nz
        ld (hl),0
        ret

.dedans
        ld a,b
        cp 13
        jr z,ligne_ferme
        cp '>'
        jr z,.coupee
        ld hl,res_long
        ld a,(hl)
        cp LIGNE_MAX
        jr nc,.trop
        inc (hl)
        ld e,a
        ld d,0
        ld hl,res_ligne
        add hl,de
        ld (hl),b
        ret
.coupee
        ld a,(res_long)         ; la ligne précédente est coupée
        or a
        call nz,res_redemande
.neuve
        ld a,1
        ld (res_dans),a
        xor a
        ld (res_long),a
        ret
.trop
        xor a
        ld (res_dans),a
        jp res_redemande

msg_ok:         db "OK"
msg_connect:    db "CONNECT"
msg_carrier:    db "CARRIER"

; Une ligne complète est dans res_ligne : numéro, type, données, contrôle.
ligne_ferme:
        xor a
        ld (res_dans),a
        ld (res_s1),a
        ld (res_s2),a
        ld a,(res_long)
        sub 4
        jr c,.fausse
        cp 3
        jr c,.fausse
        ld (res_long),a         ; longueur sans le contrôle
        ld b,a
        ld hl,res_ligne
.somme
        ld a,(hl)
        call res_ajoute
        inc hl
        djnz .somme
        ld a,(res_s1)
        call .controle
        jr nz,.fausse
        ld a,(res_s2)
        call .controle
        jr z,.juste
.fausse
        jp res_redemande
; Compare deux chiffres hexadécimaux en HL à l'octet A.
.controle
        call res_hexa
        ld a,d
        cp (hl)
        inc hl
        ret nz
        ld a,e
        cp (hl)
        inc hl
        ret

.juste
        ld hl,res_ligne
        call .chiffre
        add a,a
        add a,a
        add a,a
        add a,a
        ld b,a
        call .chiffre
        or b
        ld (res_num),a
        ld b,a
        ld a,(hl)
        cp 'R'
        jp z,res_renvoie
        cp 'P'
        jr nz,.comptee
        xor a
        ld (res_demande),a
        ld a,(res_attendu)
        cp b
        call nz,res_redemande
        ld a,(res_prochain)
        ld d,a
        ld a,'K'
        jp res_hors_compte
.chiffre
        ld a,(hl)
        inc hl
        cp 'A'
        jr c,.simple
        sub 7
.simple
        and 15
        ret

.comptee
        ld a,(res_attendu)
        ld c,a
        ld a,b
        sub c
        jr z,.attendue
        jp p,res_redemande      ; une ligne manque
        ret                     ; déjà vue
.attendue
        ld a,(hl)
        cp 'X'
        jr nz,.pas_x
        ld (res_parti),a
        jr .acceptee
.pas_x
        cp 'N'
        jr nz,.pas_n
        ld (res_encore),a
        jr .acceptee
.pas_n
        ld b,a
        ld a,(res_nb)
        cp NB_MESSAGES
        ret nc                  ; plus de place : le prochain P la redemandera
        inc a
        ld (res_nb),a
        ld a,b
        cp 'V'
        jr nz,.range
        ld (res_fini),a
.range
        ld a,(res_ecrit)
        call place_message
        ex de,hl                ; DE = place du message
        ld hl,res_ligne+2
        ld a,(res_long)
        sub 2
        cp MESSAGE_LONG
        jr c,.longueur
        ld a,MESSAGE_LONG-1
.longueur
        ld c,a
        ld b,0
        ldir
        xor a
        ld (de),a
        ld hl,res_ecrit
        call message_suivant
.acceptee
        ld hl,res_attendu
        inc (hl)
        xor a
        ld (res_demande),a
        ret

message_suivant:
        inc (hl)
        ld a,(hl)
        cp NB_MESSAGES
        ret nz
        ld (hl),0
        ret

; Rend dans HL la place du message A : A * 20.
place_message:
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        ld d,h
        ld e,l
        add hl,hl
        add hl,hl
        add hl,de
        ld de,res_messages
        add hl,de
        ret

; Prend le message le plus ancien dans res_msg. Retenue à 0 = aucun message.
res_prend:
        ld hl,res_nb
        ld a,(hl)
        or a
        ret z
        dec (hl)
        ld a,(res_lu)
        call place_message
        ld de,res_msg
        ld bc,MESSAGE_LONG
        ldir
        ld hl,res_lu
        call message_suivant
        scf
        ret

; Le serveur demande les lignes à partir de res_num.
res_renvoie:
        ld a,(res_num)
        ld b,a
        ld a,(res_prochain)
        sub b
        ret z
        cp NB_SORTIES+1
        jr nc,.perdu
.ligne
        ld a,b
        push bc
        call res_emet
        pop bc
        inc b
        ld a,(res_prochain)
        cp b
        jr nz,.ligne
        ret
.perdu
        ld (res_perdu),a
        ret

; Demande la ligne attendue, une seule fois par trou.
res_redemande:
        ld hl,res_demande
        ld a,(hl)
        or a
        ret nz
        inc (hl)
        ld a,(res_attendu)
        ld d,a
        ld a,'R'

; Envoie une ligne sans données, non comptée. A = type, D = numéro.
res_hors_compte:
        push af
        ld a,d
        call emet_debut
        pop af
        call emet_car
        jr emet_fin

; Envoie la ligne comptée de type A, sans données.
res_dit_seul:
        ld hl,res_envoi+1
        ld (hl),0
; Envoie la ligne comptée de type A. Données en res_envoi+1, finies par 0.
res_dit:
        ld (res_envoi),a
        ld a,(res_prochain)
        call place_sortie
        ex de,hl
        ld hl,res_envoi
        call copie_texte
        ld hl,res_prochain
        ld a,(hl)
        inc (hl)

; Envoie la ligne gardée de numéro A.
res_emet:
        push af
        call emet_debut
        pop af
        call place_sortie
.suite
        ld a,(hl)
        or a
        jr z,emet_fin
        call emet_car
        inc hl
        jr .suite
emet_fin:
        ld hl,(res_s1)          ; emet_car change les sommes
        ld a,l
        push hl
        call emet_hexa
        pop hl
        ld a,h
        call emet_hexa
        ld a,13
        jp modem_envoie

; Envoie "<" et le numéro A.
emet_debut:
        ld hl,0
        ld (res_s1),hl
        push af
        ld a,'<'
        call modem_envoie
        pop af
emet_hexa:
        call res_hexa
        ld a,d
        call emet_car
        ld a,e
; Envoie l'octet A et l'ajoute aux sommes. Conserve BC, DE et HL.
emet_car:
        call res_ajoute
        jp modem_envoie

; HL = place de la ligne A dans res_sorties.
place_sortie:
        and NB_SORTIES-1
        rrca
        rrca
        rrca
        ld e,a
        ld d,0
        ld hl,res_sorties
        add hl,de
        ret

; Ajoute A aux deux sommes de contrôle. Conserve tout.
res_ajoute:
        push hl
        push af
        ld hl,res_s1
        add a,(hl)
        ld (hl),a
        inc hl
        add a,(hl)
        ld (hl),a
        pop af
        pop hl
        ret

; Octet A vers deux chiffres hexadécimaux : D, puis E. Conserve BC et HL.
res_hexa:
        push af
        and 15
        call .un
        ld e,a
        pop af
        rrca
        rrca
        rrca
        rrca
        and 15
        call .un
        ld d,a
        ret
.un
        add a,'0'
        cp '9'+1
        ret c
        add a,7
        ret
