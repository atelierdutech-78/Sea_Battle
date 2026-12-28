; =============================================
; Textes par numéro, dans la langue en cours
;
; langues.asm est produit par outils/langues.py : numéros T_..., textes et titres.
; =============================================

; Affiche en ligne 24 le texte numéro A.
affiche_texte:
    jsr texte_adresse
    jmp affiche_msg

; Rend l'adresse du texte numéro A : A = octet bas, X = octet haut.
texte_adresse:
    asl                     ; 128 textes au plus
    tay
    ldx langue
    lda langue_lo,x
    sta SRC
    lda langue_hi,x
    sta SRC+1
    iny
    lda (SRC),y
    tax
    dey
    lda (SRC),y
    rts
