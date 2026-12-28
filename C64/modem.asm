; =============================================
; Modem SwiftLink (ACIA 6551 en $DE00) et lignes numérotées
; Protocole : Docker_Server/PROTOCOLE.md
;
; La NMI range chaque octet reçu dans RES_FILE. Une fois par trame,
; res_trame lit cette file : elle répond seule aux lignes R et P,
; et range les messages du jeu dans RES_MESSAGES.
; =============================================

ACIA_DATA   = $de00
ACIA_STATUS = $de01
ACIA_CMD    = $de02
ACIA_CTRL   = $de03
VEC_NMI     = $0318

ACIA_ACTIVE = $09           ; DTR, RTS, interruption en réception
ACIA_SANS_NMI = $0b
ACIA_COUPEE = $02           ; DTR au repos : le modem raccroche

SILENCE_MAX = 35            ; secondes ; le serveur envoie P toutes les 10 secondes
LIGNE_MAX   = 48
MESSAGE_LONG = 20           ; place d'un message : type, données, 0
MESSAGES_FIN = 240          ; 12 messages

; ---------------------------------------------
; Prépare la liaison. Carry à 1 = pas de modem.
; ---------------------------------------------
modem_ouvre:
    lda #0
    ldx #RES_NB_VARS-1
modem_efface:
    sta RES,x
    dex
    bpl modem_efface

    sta ACIA_STATUS         ; remise à zéro de l'ACIA
    ldx #$1e                ; sans ACIA, ces valeurs ne sont pas relues
    stx ACIA_CTRL
    cpx ACIA_CTRL
    bne modem_absent
    inx                     ; $1f : 38400 bauds sur SwiftLink, 8 bits, 1 stop
    stx ACIA_CTRL
    cpx ACIA_CTRL
    bne modem_absent

    lda VEC_NMI
    sta nmi_ancien
    lda VEC_NMI+1
    sta nmi_ancien+1
    lda #<nmi_modem
    sta VEC_NMI
    lda #>nmi_modem
    sta VEC_NMI+1
    lda #ACIA_COUPEE        ; coupe un appel resté ouvert
    sta ACIA_CMD
    ldy #25
    jsr pause
    lda #ACIA_ACTIVE
    sta ACIA_CMD
    ldy #25
    jsr pause
    lda res_tete            ; oublie les textes reçus
    sta res_queue
    lda #$80
    sta res_etat
    clc
    rts
modem_absent:
    sec
    rts

; Quitte le serveur, raccroche et rend la NMI.
modem_ferme:
    lda res_etat
    bne modem_ferme_oui
    rts
modem_ferme_oui:
    lda res_connecte
    beq modem_coupe
    lda res_perdu
    bne modem_coupe
    lda #0
    sta RES_DIT+1
    lda #$42                ; B : le serveur ferme la liaison
    jsr res_dit
    ldy #50
ferme_attend:
    jsr attend_trame
    lda res_perdu
    bne modem_coupe
    dey
    bne ferme_attend
    ldy #60                 ; pas de réponse : ordres du modem
    jsr pause
    ldx #0
    jsr modem_texte
    ldy #60
    jsr pause
    ldx #msg_ath-msg_plus
    jsr modem_texte
    ldy #10
    jsr pause
modem_coupe:
    lda #0
    sta res_etat
    lda #ACIA_COUPEE
    sta ACIA_CMD
    lda nmi_ancien
    sta VEC_NMI
    lda nmi_ancien+1
    sta VEC_NMI+1
    rts

; Envoie le texte msg_plus+X, fini par 0.
modem_texte:
    lda msg_plus,x
    beq modem_texte_fin
    jsr modem_envoie
    inx
    bne modem_texte
modem_texte_fin:
    rts
msg_plus:
    !text "+++", 0
msg_ath:
    !text "ATH", 13, 0
msg_atdt:
    !text "ATDT", 0

; Compose l'adresse RES_ADRESSE.
modem_appelle:
    ldx #msg_atdt-msg_plus
    jsr modem_texte
    ldx #0
appelle_car:
    lda RES_ADRESSE,x
    beq appelle_fin
    jsr modem_envoie
    inx
    bne appelle_car
appelle_fin:
    lda #13

; Envoie l'octet A. Conserve X et Y. Abandonne après 80 ms environ.
modem_envoie:
    pha
    lda #0
    sta res_delai
    lda #16
    sta res_delai+1
envoie_attend:
    lda ACIA_STATUS
    and #$10
    bne envoie_pret
    dec res_delai
    bne envoie_attend
    dec res_delai+1
    bne envoie_attend
envoie_pret:
    pla
    sta ACIA_DATA
    rts

nmi_modem:
    pha
    txa
    pha
    jsr acia_vide
    pla
    tax
    pla
    rti

; Range dans la file tous les octets reçus par l'ACIA.
acia_vide:
    lda ACIA_STATUS
    and #$08
    beq acia_fin
    lda ACIA_DATA
    ldx res_tete
    sta RES_FILE,x
    inc res_tete
    jmp acia_vide
acia_fin:
    rts

; ---------------------------------------------
; Appelée à chaque trame par attend_trame. Conserve A, X et Y.
; ---------------------------------------------
res_trame:
    pha
    txa
    pha
    tya
    pha
res_lit:
    ldx res_queue
    cpx res_tete
    beq res_vide
    lda RES_FILE,x
    inc res_queue
    jsr res_octet
    jmp res_lit
res_vide:
    inc res_trames
    lda res_trames
    cmp #50
    bne res_trame_fin
    lda #0
    sta res_trames
; Une seconde sans octet. La touche RESTORE peut cacher une NMI de l'ACIA,
; et l'ACIA attendrait sans fin : lit une fois sans NMI.
    lda #ACIA_SANS_NMI
    sta ACIA_CMD
    jsr acia_vide
    lda #ACIA_ACTIVE
    sta ACIA_CMD
    lda res_connecte
    beq res_trame_fin
    inc res_silence
    lda res_silence
    cmp #SILENCE_MAX
    bcc res_trame_fin
    sta res_perdu
res_trame_fin:
    pla
    tay
    pla
    tax
    pla
    rts

; Traite l'octet reçu A.
res_octet:
    ldx #0
    stx res_trames
    stx res_silence
    cmp #$3e                ; ">" ouvre une ligne
    beq ligne_ouvre
    ldx res_dans
    beq hors_ligne
    cmp #13
    beq ligne_ferme
    ldx res_long
    cpx #LIGNE_MAX
    bcs ligne_trop
    sta RES_LIGNE,x
    inc res_long
    rts
ligne_ouvre:
    lda res_dans
    beq ligne_neuve
    lda res_long            ; la ligne précédente est coupée
    beq ligne_neuve
    jsr res_redemande
ligne_neuve:
    lda #1
    sta res_dans
    lda #0
    sta res_long
    rts
ligne_trop:
    lda #0
    sta res_dans
    jmp res_redemande

; Hors d'une ligne : cherche CONNECT et CARRIER (de NO CARRIER).
hors_ligne:
    ldx res_pos_connect
    cmp msg_connect,x
    beq connect_suite
    ldx #0
    cmp msg_connect
    bne connect_note
connect_suite:
    inx
    cpx #7
    bne connect_note
    stx res_connecte
    ldx #0
connect_note:
    stx res_pos_connect
    ldx res_pos_carrier
    cmp msg_carrier,x
    beq carrier_suite
    ldx #0
    cmp msg_carrier
    bne carrier_note
carrier_suite:
    inx
    cpx #7
    bne carrier_note
    stx res_perdu
    ldx #0
carrier_note:
    stx res_pos_carrier
    rts
msg_connect:
    !text "CONNECT"
msg_carrier:
    !text "CARRIER"

; Une ligne complète est dans RES_LIGNE : numéro, type, données, contrôle.
ligne_ferme:
    lda #0
    sta res_dans
    sta res_s1
    sta res_s2
    lda res_long
    sec
    sbc #4
    bcc ligne_fausse
    cmp #3
    bcc ligne_fausse
    sta res_long            ; longueur sans le contrôle
    ldx #0
ligne_somme:
    lda RES_LIGNE,x
    jsr res_ajoute
    inx
    cpx res_long
    bne ligne_somme
    lda res_s1
    jsr res_hexa
    cmp RES_LIGNE,x
    bne ligne_fausse
    tya
    cmp RES_LIGNE+1,x
    bne ligne_fausse
    lda res_s2
    jsr res_hexa
    cmp RES_LIGNE+2,x
    bne ligne_fausse
    tya
    cmp RES_LIGNE+3,x
    beq ligne_juste
ligne_fausse:
    jmp res_redemande

ligne_juste:
    lda RES_LIGNE           ; numéro
    jsr res_chiffre
    asl
    asl
    asl
    asl
    sta res_num
    lda RES_LIGNE+1
    jsr res_chiffre
    ora res_num
    sta res_num
    lda RES_LIGNE+2
    cmp #$52                ; R
    bne ligne_pas_r
    jmp res_renvoie
ligne_pas_r:
    cmp #$50                ; P
    bne ligne_comptee
    lda #0
    sta res_demande
    lda res_num
    cmp res_attendu
    beq ligne_repond
    jsr res_redemande
ligne_repond:
    lda #$4b                ; K
    ldx res_prochain
    jmp res_hors_compte

ligne_comptee:
    lda res_num
    sec
    sbc res_attendu
    beq ligne_attendue
    bpl ligne_fausse        ; une ligne manque
    rts                     ; déjà vue
ligne_attendue:
    lda RES_LIGNE+2
    cmp #$58                ; X
    beq ligne_parti
    cmp #$4e                ; N
    beq ligne_encore
    ldy res_nb
    cpy #MESSAGES_FIN/MESSAGE_LONG
    beq ligne_fin           ; plus de place : le prochain P la redemandera
    cmp #$56                ; V
    bne ligne_range
    sta res_fini
ligne_range:
    ldx res_ecrit
    ldy #2
range_car:
    lda RES_LIGNE,y
    sta RES_MESSAGES,x
    inx
    iny
    cpy res_long
    beq range_fin
    cpy #MESSAGE_LONG+1
    bne range_car
range_fin:
    lda #0
    sta RES_MESSAGES,x
    lda res_ecrit
    jsr message_suivant
    sta res_ecrit
    inc res_nb
    bne ligne_acceptee      ; toujours pris
ligne_parti:
    sta res_parti
    bne ligne_acceptee      ; toujours pris
ligne_encore:
    sta res_encore
ligne_acceptee:
    inc res_attendu
    lda #0
    sta res_demande
ligne_fin:
    rts

message_suivant:
    clc
    adc #MESSAGE_LONG
    cmp #MESSAGES_FIN
    bcc message_place
    lda #0
message_place:
    rts

; Prend le message le plus ancien : carry à 1, texte dans RES_MSG.
res_prend:
    lda res_nb
    clc
    beq prend_fin
    dec res_nb
    ldx res_lu
    ldy #0
prend_car:
    lda RES_MESSAGES,x
    sta RES_MSG,y
    inx
    iny
    cpy #MESSAGE_LONG
    bne prend_car
    lda res_lu
    jsr message_suivant
    sta res_lu
    sec
prend_fin:
    rts

; Le serveur demande les lignes à partir de res_num.
res_renvoie:
    lda res_prochain
    sec
    sbc res_num
    beq renvoie_fin
    cmp #5                  ; quatre lignes gardées
    bcs renvoie_perdu
renvoie_ligne:
    lda res_num
    jsr res_emet
    inc res_num
    lda res_num
    cmp res_prochain
    bne renvoie_ligne
renvoie_fin:
    rts
renvoie_perdu:
    sta res_perdu
    rts

; Demande la ligne attendue, une seule fois par trou.
res_redemande:
    lda res_demande
    bne renvoie_fin
    inc res_demande
    lda #$52                ; R
    ldx res_attendu

; Envoie une ligne sans données, non comptée. A = type, X = numéro.
res_hors_compte:
    pha
    txa
    jsr emet_debut
    pla
    jsr emet_car
    jmp emet_fin

; Envoie la ligne comptée de type A. Données en RES_DIT+1, finies par 0.
res_dit:
    sta RES_DIT
    lda res_prochain
    jsr place_sortie
    ldy #0
dit_car:
    lda RES_DIT,y
    sta RES_SORTIE,x
    beq dit_fin
    inx
    iny
    bne dit_car
dit_fin:
    lda res_prochain
    inc res_prochain

; Envoie la ligne gardée de numéro A.
res_emet:
    pha
    jsr emet_debut
    pla
    jsr place_sortie
emet_suite:
    lda RES_SORTIE,x
    beq emet_fin
    jsr emet_car
    inx
    bne emet_suite
emet_fin:
    lda res_s2              ; emet_car change les sommes
    pha
    lda res_s1
    jsr emet_hexa
    pla
    jsr emet_hexa
    lda #13
    jmp modem_envoie

emet_debut:
    pha
    lda #0
    sta res_s1
    sta res_s2
    lda #$3c                ; "<"
    jsr modem_envoie
    pla
emet_hexa:
    jsr res_hexa
    jsr emet_car
    tya
emet_car:
    jsr res_ajoute
    jmp modem_envoie

; X = place de la ligne A dans RES_SORTIE : 4 places de 32 octets.
place_sortie:
    and #3
    asl
    asl
    asl
    asl
    asl
    tax
    rts

; Ajoute A aux deux sommes de contrôle. Conserve A, X et Y.
res_ajoute:
    pha
    clc
    adc res_s1
    sta res_s1
    clc
    adc res_s2
    sta res_s2
    pla
    rts

; Octet A vers deux chiffres hexadécimaux : A, puis Y. Conserve X.
res_hexa:
    pha
    and #$0f
    jsr hexa_un
    tay
    pla
    lsr
    lsr
    lsr
    lsr
hexa_un:
    cmp #10
    bcc hexa_chiffre
    adc #6                  ; carry à 1 : ajoute 7
hexa_chiffre:
    adc #$30
    rts

; Chiffre hexadécimal A vers sa valeur.
res_chiffre:
    cmp #$41
    bcc chiffre_simple
    sbc #7
chiffre_simple:
    and #$0f
    rts
