; =============================================
; Hasard : LFSR de 32 bits, période 2^32 - 1
; =============================================

; Mélange le moment de chaque action du joueur au générateur. Conserve tout.
seme_hasard:
	ifnd	TEST
	movem.l	d0-d1,-(sp)
	move.w	VHPOSR(a6),d0
	swap	d0
	move.w	trames(a5),d0
	eor.l	d0,alea(a5)
	bne.s	.fin
	addq.l	#1,alea(a5)		; zéro bloquerait le LFSR
.fin	movem.l	(sp)+,d0-d1
	endc
	rts

; Rend un octet au hasard dans d0. Conserve le reste.
octet_hasard:
	movem.l	d1,-(sp)
	move.l	alea(a5),d0
	moveq	#7,d1
.pas	lsr.l	#1,d0
	bcc.s	.suite
	eor.l	#$a3000000,d0
.suite	dbra	d1,.pas
	move.l	d0,alea(a5)
	and.l	#$ff,d0
	movem.l	(sp)+,d1
	rts

; Rend un nombre de 0 à 9 dans d0, sans favoriser de valeur.
hasard_10:
	bsr.s	octet_hasard
	and.w	#$0f,d0
	cmp.w	#10,d0
	bcc.s	hasard_10
	rts
