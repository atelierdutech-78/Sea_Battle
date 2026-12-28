; =============================================
; Essai de liaison par modem émulé (SwiftLink)
; Commodore 64 Ultimate, ACIA 6551 en $DE00
;
; La réception passe par NMI et une file de 256 octets : en lecture
; simple, l'interruption du KERNAL fait perdre des caractères.
;
; - "RING" reçu : répond ATA.
; - Ligne "!texte" reçue : renvoie "?texte".
; - Texte déposé en ORDRE_TEXTE, puis ORDRE mis à 1 : envoyé au modem.
; Piloté par reseau/essai_liaison.py
;
; Avec APPEL_AUTO (texte ATDT au label numero), le programme appelle
; l'autre machine, envoie NB_LIGNES lignes et compte les bonnes réponses.
; Voir reseau/essai_vice.py
; =============================================

ACIA_DATA   = $de00
ACIA_STATUS = $de01
ACIA_CMD    = $de02
ACIA_CTRL   = $de03
SCREEN      = $0400
CHROUT      = $ffd2

TXT         = $fb

ORDRE       = $c000
ORDRE_TEXTE = $c001         ; fini par 0
recu_pos    = $c080         ; prochain octet dans recu_buf
nb_ring     = $c081
nb_echo     = $c082
nb_erreurs  = $c083
signature   = $c084         ; 2 octets, "BN" quand le programme tourne
ring_pos    = $c086
ligne_etat  = $c087         ; 1 = dans une ligne "!..."
ligne_long  = $c088
octet       = $c089
file_tete   = $c08a         ; écrit par la NMI
file_queue  = $c08b         ; lu par le programme
nb_nmi      = $c08c
nb_bons     = $c08d         ; mode APPEL_AUTO
nb_mauvais  = $c08e
auto_etat   = $c08f         ; 0 = attend CONNECT, 1 = attend l'accueil, 2 = échange, 3 = fini
auto_num    = $c090
connect_pos = $c091
auto_delai  = $c092         ; horloge du KERNAL au dernier envoi
ligne_buf   = $c0a0
recu_buf    = $c100         ; 256 derniers octets reçus
file        = $c200
VEC_NMI     = $0318
LIGNE_MAX   = 60

* = $0801
    !word fin_basic
    !word 10
    !byte $9e
    !text "2061"
    !byte 0
fin_basic:
    !word 0

    ldx #0
    txa
efface:
    sta ORDRE,x
    sta recu_buf,x
    inx
    bne efface
titre:
    lda msg_titre,x
    beq titre_fin
    jsr CHROUT
    inx
    bne titre
titre_fin:
    sta ACIA_STATUS         ; remise à zéro de l'ACIA
    lda #$1f                ; 38400 bauds sur SwiftLink, 8 bits, 1 stop
    sta ACIA_CTRL
    lda #<nmi
    sta VEC_NMI
    lda #>nmi
    sta VEC_NMI+1
    lda #$09                ; DTR et RTS actifs, interruption en réception
    sta ACIA_CMD
    lda #$42
    sta signature
    lda #$4e
    sta signature+1
!ifdef APPEL_AUTO {
    lda #<numero
    ldx #>numero
    jsr envoie_texte
}

boucle:
    ldx file_queue
    cpx file_tete
    beq pas_recu
    lda file,x
    inc file_queue
    jsr recoit
    jmp boucle
pas_recu:
!ifdef APPEL_AUTO {
    jsr auto_temps
}
    lda ORDRE
    beq boucle
    lda #<ORDRE_TEXTE
    ldx #>ORDRE_TEXTE
    jsr envoie_texte
    lda #0
    sta ORDRE
    beq boucle              ; toujours pris

; Réception : vide l'ACIA dans la file.
nmi:
    pha
    txa
    pha
    inc nb_nmi
nmi_lit:
    lda ACIA_STATUS
    tax
    and #$07                ; parité, trame, débordement
    beq nmi_sans_erreur
    inc nb_erreurs
nmi_sans_erreur:
    txa
    and #$08
    beq nmi_fin
    lda ACIA_DATA
    ldx file_tete
    sta file,x
    inc file_tete
    jmp nmi_lit
nmi_fin:
    pla
    tax
    pla
    rti

recoit:
    sta octet
    ldx recu_pos
    sta recu_buf,x
    and #$3f
    sta SCREEN+10*40,x
    inc recu_pos
!ifdef APPEL_AUTO {
    jmp auto_recoit
}
    lda octet
    ldx ring_pos
    cmp msg_ring,x
    beq ring_suite
    ldx #0
    stx ring_pos
    cmp msg_ring
    bne pas_ring
ring_suite:
    inc ring_pos
    lda ring_pos
    cmp #4
    bne pas_ring
    lda #0
    sta ring_pos
    inc nb_ring
    lda #<msg_ata
    ldx #>msg_ata
    jmp envoie_texte
pas_ring:
    lda octet
    ldx ligne_etat
    bne dans_ligne
    cmp #$21                ; "!" ouvre une ligne
    bne recoit_fin
    inc ligne_etat
    lda #0
    sta ligne_long
recoit_fin:
    rts
dans_ligne:
    cmp #13
    beq ligne_finie
    ldx ligne_long
    cpx #LIGNE_MAX
    beq ligne_abandon
    sta ligne_buf,x
    inc ligne_long
    rts
ligne_abandon:
    lda #0
    sta ligne_etat
    rts
ligne_finie:
    ldx ligne_long
    sta ligne_buf,x
    lda #0
    sta ligne_buf+1,x
    sta ligne_etat
    inc nb_echo
    lda #$3f                ; "?"
    jsr envoie
    lda #<ligne_buf
    ldx #>ligne_buf

; Envoie le texte A (octet bas), X (octet haut), fini par 0.
envoie_texte:
    sta TXT
    stx TXT+1
    ldy #0
envoie_car:
    lda (TXT),y
    beq envoie_fin
    jsr envoie
    iny
    bne envoie_car
envoie_fin:
    rts

envoie:
    pha
attend_vide:
    lda ACIA_STATUS
    and #$10
    beq attend_vide
    pla
    sta ACIA_DATA
    rts

!ifdef APPEL_AUTO {
NB_LIGNES   = 100
; Traite l'octet reçu.
auto_recoit:
    lda auto_etat
    beq auto_connect
    cmp #2
    bne auto_fin
    lda octet
    ldx ligne_etat
    bne auto_ligne
    cmp #$3f                ; "?" ouvre une réponse
    bne auto_fin
    inc ligne_etat
    lda #0
    sta ligne_long
auto_fin:
    rts
auto_ligne:
    ldx ligne_long
    cmp auto_texte+1,x      ; compare avec la ligne envoyée
    bne auto_faux
    inc ligne_long
    cmp #13
    bne auto_fin
    inc nb_bons
    jmp auto_suivant
auto_faux:
    inc nb_mauvais
    jmp auto_suivant
auto_connect:
    ldx connect_pos
    lda octet
    cmp msg_connect,x
    beq auto_connect_ok
    ldx #0
    stx connect_pos
    rts
auto_connect_ok:
    inx
    stx connect_pos
    cpx #7
    bne auto_fin
    inc auto_etat
    lda $a2
    sta auto_delai
    rts

; Trois secondes après CONNECT, commence. Une réponse attendue trois
; secondes compte comme mauvaise.
auto_temps:
    lda auto_etat
    beq auto_fin
    cmp #3
    beq auto_fin
    lda $a2
    sec
    sbc auto_delai
    cmp #180
    bcc auto_fin
    lda auto_etat
    cmp #2
    beq auto_faux
    inc auto_etat
    jmp auto_envoie
auto_suivant:
    inc auto_num
    lda auto_num
    cmp #NB_LIGNES
    bne auto_envoie
auto_fini:                  ; repère lu par essai_vice.py
    inc auto_etat
    rts
auto_envoie:
    lda #0
    sta ligne_etat
    lda auto_num
    lsr
    lsr
    lsr
    lsr
    ora #$40
    sta auto_texte+6
    lda auto_num
    and #$0f
    ora #$40
    sta auto_texte+7
    lda $a2
    sta auto_delai
    lda #<auto_texte
    ldx #>auto_texte
    jmp envoie_texte
auto_texte:
    !text "!VICE XX ABCDEFGHIJ0123456789", 13, 0
msg_connect:
    !text "CONNECT"
}
msg_titre:
    !byte 147
    !text "ESSAI DE LIAISON MODEM", 13, 13
    !text "BATAILLE NAVALE EN RESEAU", 13, 13
    !text "OCTETS RECUS :", 0
msg_ring:
    !text "RING"
msg_ata:
    !text "ATA", 13, 0
