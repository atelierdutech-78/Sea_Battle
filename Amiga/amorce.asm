; Secteur d'amorçage de la disquette : lance AmigaDOS, qui lit S/Startup-Sequence.
	section	code,code
	lea	nom_dos(pc),a1
	jsr	-96(a6)			; FindResident
	tst.l	d0
	beq.s	.echec
	move.l	d0,a0
	move.l	22(a0),a0		; rt_Init
	moveq	#0,d0
	rts
.echec	moveq	#-1,d0
	rts
nom_dos:	dc.b	"dos.library",0
	even
