; =============================================
; Son : quatre voies de Paula
;
; une_trame appelle son_trame une fois par trame. Chaque voix lit une liste
; de notes (trames, instrument, volume, note), produite par outils/genere_sons.py.
; =============================================

; Lance l'effet d0 (SON_...). Une voix absente de l'effet continue son travail.
joue_son:
	tst.w	sans_effets(a5)
	bne.s	.coupe
	movem.l	d2/a2,-(sp)
	lea	effets,a0
	add.w	d0,a0
	lea	voix(a5),a2
	moveq	#3,d2
.voix	move.l	(a0)+,d0
	beq.s	.libre
	move.l	d0,V_NOTE(a2)
	move.w	#1,V_TRAMES(a2)
.libre	lea	TAILLE_VOIX(a2),a2
	dbra	d2,.voix
	movem.l	(sp)+,d2/a2
.coupe	rts

; Lance la musique du titre, sauf si elle joue déjà ou si elle est coupée.
musique_lance:
	movem.l	a2,-(sp)
	tst.w	sans_musique(a5)
	bne.s	.fin
	lea	voix(a5),a2
	tst.l	V_DEBUT(a2)
	bne.s	.fin
	lea	musique_titre,a0
	moveq	#3,d1
.voix	move.l	(a0)+,d0
	move.l	d0,V_NOTE(a2)
	move.l	d0,V_DEBUT(a2)
	move.w	#1,V_TRAMES(a2)
	lea	TAILLE_VOIX(a2),a2
	dbra	d1,.voix
.fin	movem.l	(sp)+,a2
	rts

; Coupe tout.
son_coupe:
	lea	voix(a5),a0
	moveq	#4*TAILLE_VOIX/2-1,d0
.vide	clr.w	(a0)+
	dbra	d0,.vide
	move.w	#$000f,DMACON(a6)
	moveq	#0,d0
	move.w	d0,AUD0LC+8(a6)
	move.w	d0,AUD0LC+$18(a6)
	move.w	d0,AUD0LC+$28(a6)
	move.w	d0,AUD0LC+$38(a6)
	rts

; Avance toutes les voix d'une trame.
son_trame:
	movem.l	d2-d5/a2-a3,-(sp)
	lea	voix(a5),a2
	lea	AUD0LC(a6),a3
	moveq	#0,d5			; voies à relancer
	moveq	#0,d4
.voix	move.l	V_NOTE(a2),d0
	beq	.suite
	subq.w	#1,V_TRAMES(a2)
	bne	.suite
	move.l	d0,a0
.lit	moveq	#0,d0
	move.b	(a0),d0
	bne.s	.note
	tst.b	1(a0)			; fin, ou retour au début
	beq.s	.arret
	move.l	V_DEBUT(a2),a0
	bra.s	.lit
.arret	clr.l	V_NOTE(a2)
	bra.s	.suite
.note	move.w	d0,V_TRAMES(a2)
	moveq	#0,d1
	move.b	1(a0),d1		; instrument, 0 = laisse sonner
	beq.s	.avance
	bset	d4,d5
	moveq	#0,d2
	bset	d4,d2
	move.w	d2,DMACON(a6)
	subq.w	#1,d1
	mulu	#6,d1
	lea	instruments,a1
	add.w	d1,a1
	move.l	(a1)+,(a3)		; adresse et longueur
	move.w	(a1)+,4(a3)
	moveq	#0,d1
	move.b	3(a0),d1
	add.w	d1,d1
	lea	periodes,a1
	move.w	0(a1,d1.w),6(a3)
	moveq	#0,d1
	move.b	2(a0),d1
	move.w	d1,8(a3)
.avance	addq.l	#4,a0
	move.l	a0,V_NOTE(a2)
.suite	lea	TAILLE_VOIX(a2),a2
	lea	16(a3),a3
	addq.w	#1,d4
	cmp.w	#4,d4
	bne	.voix

	tst.w	d5
	beq.s	.fin
	bsr.s	attend_lignes		; Paula doit voir la voie s'arrêter
	move.w	d5,d0
	or.w	#$8000,d0
	move.w	d0,DMACON(a6)
	bsr.s	attend_lignes		; puis lire l'adresse
	lea	AUD0LC(a6),a3		; ensuite, la voie répète du silence
	moveq	#0,d4
.muet	btst	d4,d5
	beq.s	.autre
	move.l	#silence,(a3)
	move.w	#1,4(a3)
.autre	lea	16(a3),a3
	addq.w	#1,d4
	cmp.w	#4,d4
	bne.s	.muet
.fin	movem.l	(sp)+,d2-d5/a2-a3
	rts

; Attend 8 lignes de balayage.
attend_lignes:
	moveq	#7,d1
.une	move.b	VHPOSR(a6),d0
.meme	cmp.b	VHPOSR(a6),d0
	beq.s	.meme
	dbra	d1,.une
	rts
