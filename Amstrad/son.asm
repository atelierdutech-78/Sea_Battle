; =============================================
; Son : circuit AY-3-8912, musique du titre et effets
;
; Une voix, 12 octets : note suivante (2), début (2), trames restantes,
; trame de l'instrument (2), période (2), volume, 2 libres.
; =============================================

; Joue l'effet A. Conserve tout.
joue_son:
        push af
        push bc
        push de
        push hl
        ld c,a
        ld a,(sans_effets)
        or a
        jr nz,.fin
        ld a,c                  ; six octets par effet
        add a,a
        ld l,a
        add a,a
        add a,l
        ld l,a
        ld h,0
        ld de,effets
        add hl,de
        ld a,1
        call son_lance
.fin
        pop hl
        pop de
        pop bc
        pop af
        ret

musique_lance:
        ld a,(sans_musique)
        or a
        ret nz
        ld a,(son_joue)         ; déjà en route : elle continue
        cp 2
        ret z
        ld hl,musique_titre
        ld a,2
; Lance les trois voix de la table HL. A = 1 pour un effet, 2 pour la musique.
son_lance:
        di
        ld (son_joue),a
        ld de,voix
        ld b,3
.voix
        push bc
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        ld c,a
        ld a,(hl)
        ld (de),a
        inc hl
        inc de
        ld b,a
        ld a,c                  ; début
        ld (de),a
        inc de
        ld a,b
        ld (de),a
        inc de
        ex de,hl
        ld (hl),1               ; lit la première note à la prochaine trame
        inc hl
        ld b,7
.zero
        ld (hl),0
        inc hl
        djnz .zero
        ex de,hl
        pop bc
        djnz .voix
        ei
        ret

son_coupe:
        di
        xor a
        ld (son_joue),a
        ld hl,voix
        ld b,36
.zero
        ld (hl),a
        inc hl
        djnz .zero
        call ay_silence
        ei
        ret

; Trois volumes à zéro.
ay_silence:
        ld de,&0800
        call ay_ecrit
        ld de,&0900
        call ay_ecrit
        ld de,&0A00
        call ay_ecrit
        ld de,&073F

; Écrit E dans le registre D du circuit sonore. Conserve DE et HL.
ay_ecrit:
        ld b,&F4
        out (c),d
        ld bc,&F6C0
        out (c),c
        ld c,0
        out (c),c
        ld b,&F4
        out (c),e
        ld bc,&F680
        out (c),c
        ld c,0
        out (c),c
        ret

; ---------------------------------------------
; Une trame de son, dans l'interruption.
; ---------------------------------------------
son_trame:
        ld a,(son_joue)
        or a
        ret z
        push ix
        ld a,&3F                ; mixeur : tout est coupé
        ld (ay_mixeur),a
        ld ix,voix
        ld c,0                  ; numéro de la voix
.voix
        push bc
        call .une
        pop bc
        ld de,12
        add ix,de
        inc c
        ld a,c
        cp 3
        jr nz,.voix
        ld d,6
        ld a,(ay_bruit)
        ld e,a
        call ay_ecrit
        ld d,7
        ld a,(ay_mixeur)
        ld e,a
        call ay_ecrit
        pop ix
        ret

.une
        ld a,(ix+1)
        or a
        jp z,.muette
        dec (ix+4)
        jr nz,.joue
.note
        ld l,(ix+0)
        ld h,(ix+1)
        ld a,(hl)
        inc hl
        or a
        jr nz,.nouvelle
        ld a,(hl)               ; 0 = fin, 1 = recommence
        or a
        jr z,.finie
        ld a,(ix+2)
        ld (ix+0),a
        ld a,(ix+3)
        ld (ix+1),a
        jr .note
.finie
        ld (ix+1),0
        jp .muette
.nouvelle
        ld (ix+4),a
        ld a,(hl)
        inc hl
        ld e,(hl)
        inc hl
        ld (ix+0),l
        ld (ix+1),h
        or a                    ; 0 : l'instrument précédent continue
        jr z,.joue
        dec a
        add a,a
        ld l,a
        ld h,0
        push de
        ld de,instruments
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld (ix+5),a
        ld (ix+6),h
        pop de
        ld l,e
        ld h,0
        add hl,hl
        ld de,periodes
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld (ix+7),a
        ld (ix+8),h

.joue
        ld l,(ix+5)
        ld h,(ix+6)
        ld a,h
        or a
        jp z,.muette
        ld a,(hl)
        cp 128
        jr z,.muette            ; instrument fini
        inc hl
        ld e,(hl)
        inc hl
        ld (ix+5),l
        ld (ix+6),h
        ld b,a
        bit 4,b                 ; bruit
        jr z,.sans_bruit
        ld a,e
        ld (ay_bruit),a
        ld a,c                  ; ouvre le bruit de la voix : bit 3 + voix
        ld hl,masques_bruit
        call .ouvre
.sans_bruit
        bit 5,b                 ; note
        jr z,.volume
        ld hl,masques_son
        call .ouvre
        ld l,(ix+7)
        ld h,(ix+8)
        bit 6,b                 ; glissement signé, ajouté à la période
        jr z,.periode
        ld a,e
        ld d,0
        bit 7,a
        jr z,.positif
        dec d
.positif
        ld e,a
        add hl,de
        ld a,h                  ; 12 bits au plus
        cp 16
        jr c,.borne
        ld hl,&0FFF
.borne
        ld (ix+7),l
        ld (ix+8),h
.periode
        push bc
        ld a,c
        add a,a
        ld d,a
        ld e,l
        push bc
        call ay_ecrit
        pop bc
        inc d
        ld e,h
        call ay_ecrit
        pop bc
.volume
        ld a,b
        and 15
        ld e,a
.ecrit
        ld a,c
        add a,8
        ld d,a
        jp ay_ecrit
.muette
        ld e,0
        jr .ecrit
; Met à 0 dans le mixeur le bit de la voix C lu dans la table HL. Conserve BC et DE.
.ouvre
        push de
        ld e,c
        ld d,0
        add hl,de
        pop de
        ld a,(ay_mixeur)
        and (hl)
        ld (ay_mixeur),a
        ret
masques_son:    db %111110,%111101,%111011
masques_bruit:  db %110111,%101111,%011111
