; =============================================
; Prise et rendu de la machine
;
; Le jeu coupe toutes les interruptions et lit les circuits lui-même.
; En quittant, il remet le système dans l'état où il l'a trouvé.
; =============================================

; exec
OpenLibrary	equ	-552
CloseLibrary	equ	-414
OpenDevice	equ	-444
CloseDevice	equ	-450
DoIO		equ	-456
FindTask	equ	-294
WaitPort	equ	-384
GetMsg		equ	-372
ReplyMsg	equ	-378
Forbid		equ	-132
Permit		equ	-138
AllocSignal	equ	-330
FreeSignal	equ	-336
; graphics
OpenFont	equ	-72
CloseFont	equ	-78
LoadView	equ	-222
WaitBlit	equ	-228
WaitTOF		equ	-270
OwnBlitter	equ	-456
DisownBlitter	equ	-462
Supervisor	equ	-30		; exec
; console.device
RawKeyConvert	equ	-48

; Prépare tout avant de prendre la machine. Rend d0 = 0 en cas d'échec.
systeme_ouvre:
	move.l	4.w,a6
	sub.l	a1,a1
	jsr	FindTask(a6)
	move.l	d0,a4
	tst.l	$ac(a4)			; pr_CLI : 0 = lancé depuis le Workbench
	bne.s	.cli
	lea	$5c(a4),a0
	jsr	WaitPort(a6)
	lea	$5c(a4),a0
	jsr	GetMsg(a6)
	move.l	d0,msg_wb(a5)
.cli	lea	nom_gfx,a1
	moveq	#33,d0
	jsr	OpenLibrary(a6)
	move.l	d0,base_gfx(a5)
	beq.s	.echec
	bsr	lit_vbr
	bsr	lit_police
	bsr	lit_clavier
	bsr	arrete_disquette
	moveq	#1,d0
.echec	rts

; À partir du 68010, les vecteurs d'interruption peuvent être ailleurs qu'en 0.
lit_vbr:
	movem.l	a5-a6,-(sp)
	move.l	4.w,a6
	moveq	#0,d0
	btst	#0,297(a6)		; AttnFlags : 68010 ou plus
	beq.s	.range
	lea	.superviseur,a5
	jsr	Supervisor(a6)
.range	movem.l	(sp)+,a5-a6
	move.l	d0,vbr(a5)
	rts
.superviseur
	dc.w	$4e7a,$0801		; movec vbr,d0
	rte

; Copie les 256 caractères 8 x 8 de Topaz dans police.
lit_police:
	movem.l	d2-d5/a2-a4/a6,-(sp)
	move.l	base_gfx(a5),a6
	lea	attr_topaz,a0
	jsr	OpenFont(a6)
	tst.l	d0
	beq	.fin
	move.l	d0,a4
	lea	police(a5),a2
	moveq	#0,d5			; caractère
.un	moveq	#0,d0
	move.b	33(a4),d0		; tf_HiChar
	cmp.w	d0,d5
	bhi.s	.vide
	moveq	#0,d1
	move.b	32(a4),d1		; tf_LoChar
	move.w	d5,d0
	sub.w	d1,d0
	bcs.s	.vide
	lsl.w	#2,d0
	move.l	40(a4),a0		; tf_CharLoc
	move.w	0(a0,d0.w),d1		; place en points
	move.w	d1,d2
	and.w	#7,d2
	lsr.w	#3,d1
	move.l	34(a4),a3		; tf_CharData
	add.w	d1,a3
	moveq	#7,d4
.ligne	move.b	(a3),d3
	lsl.w	#8,d3
	move.b	1(a3),d3
	lsl.w	d2,d3
	lsr.w	#8,d3
	move.b	d3,(a2)+
	add.w	38(a4),a3		; tf_Modulo
	dbra	d4,.ligne
	bra.s	.suite
.vide	clr.l	(a2)+
	clr.l	(a2)+
.suite	addq.w	#1,d5
	cmp.w	#256,d5
	bne.s	.un
	move.l	a4,a1
	jsr	CloseFont(a6)
.fin	movem.l	(sp)+,d2-d5/a2-a4/a6
	rts

; Demande au système le caractère de chaque touche : le clavier peut être
; américain, français, allemand... Remplit touches, puis touches_maj avec SHIFT.
lit_clavier:
	movem.l	d2/a2-a3/a6,-(sp)
	move.l	4.w,a6
	lea	nom_console,a0
	moveq	#-1,d0			; seulement la bibliothèque
	moveq	#0,d1
	lea	requete,a1
	jsr	OpenDevice(a6)
	tst.l	d0
	bne.s	.fin
	lea	touches(a5),a3
	clr.w	evenement+8
.table	moveq	#0,d2
	move.l	requete+20,a6
.une	lea	evenement,a0
	move.w	d2,6(a0)
	lea	tampon(a5),a1
	moveq	#8,d1
	sub.l	a2,a2			; clavier par défaut
	jsr	RawKeyConvert(a6)
	moveq	#0,d1
	cmp.l	#1,d0
	bne.s	.range
	move.b	tampon(a5),d1
	cmp.b	#'a',d1
	bcs.s	.range
	cmp.b	#'z',d1
	bhi.s	.range
	sub.b	#32,d1			; majuscule
.range	move.b	d1,(a3)+
	addq.w	#1,d2
	cmp.w	#64,d2
	bne.s	.une
	bchg	#0,evenement+9		; IEQUALIFIER_LSHIFT
	beq.s	.table
	move.l	4.w,a6
	lea	requete,a1
	jsr	CloseDevice(a6)
.fin	movem.l	(sp)+,d2/a2-a3/a6
	rts

; Arrête le moteur de DF0: : sans interruptions, le système ne le ferait plus.
arrete_disquette:
	moveq	#0,d0
; Arrête le moteur de l'unité d0.
arrete_moteur:
	movem.l	d2/a2-a3/a6,-(sp)
	move.l	d0,d2
	move.l	4.w,a6
	lea	port,a2
	moveq	#-1,d0
	jsr	AllocSignal(a6)
	move.b	d0,15(a2)
	bmi.s	.fin
	move.b	#4,8(a2)		; NT_MSGPORT
	sub.l	a1,a1
	jsr	FindTask(a6)
	move.l	d0,16(a2)
	lea	20(a2),a0		; liste vide
	move.l	a0,8(a0)
	addq.l	#4,a0
	clr.l	(a0)
	move.l	a0,-(a0)
	lea	requete,a3
	move.l	a2,14(a3)
	move.w	#48,18(a3)
	lea	nom_trackdisk,a0
	moveq	#0,d0
	move.w	d2,d0
	moveq	#0,d1
	move.l	a3,a1
	jsr	OpenDevice(a6)
	tst.l	d0
	bne.s	.signal
	move.w	#9,28(a3)		; TD_MOTOR
	clr.l	36(a3)			; arrêt
	move.l	a3,a1
	jsr	DoIO(a6)
	move.l	a3,a1
	jsr	CloseDevice(a6)
.signal	moveq	#0,d0
	move.b	15(a2),d0
	jsr	FreeSignal(a6)
.fin	movem.l	(sp)+,d2/a2-a3/a6
	rts

; Prend l'écran, le blitter et les circuits. Rend a6 = CUSTOM.
systeme_prend:
	move.l	base_gfx(a5),a6
	move.l	34(a6),vue_systeme(a5)	; gb_ActiView
	sub.l	a1,a1
	jsr	LoadView(a6)
	jsr	WaitTOF(a6)
	jsr	WaitTOF(a6)
	jsr	OwnBlitter(a6)
	jsr	WaitBlit(a6)
	move.l	4.w,a6
	jsr	Forbid(a6)
	lea	CUSTOM,a6
	move.w	DMACONR(a6),sauve_dma(a5)
	move.w	INTENAR(a6),sauve_int(a5)
	move.w	ADKCONR(a6),sauve_adk(a5)
	move.w	#$7fff,INTENA(a6)
	bsr	attend_vbl
	move.w	#$7fff,INTREQ(a6)
	move.w	#$7fff,DMACON(a6)
	move.w	#$00ff,ADKCON(a6)
	move.w	#$ff00,POTGO(a6)
	move.w	#0,COLOR00(a6)
	move.w	#$8240,DMACON(a6)	; blitter
	move.w	JOY0DAT(a6),souris_brute(a5)
	move.b	CIAA_SDR,clavier_dernier(a5)
	rts

; Rend la machine au système, puis répond au Workbench.
systeme_rend:
	bsr	attend_blit
	bsr	attend_vbl
	move.w	#$7fff,DMACON(a6)
	move.w	#$7fff,INTENA(a6)
	move.w	#$7fff,INTREQ(a6)
	move.l	base_gfx(a5),a4
	move.l	38(a4),COP1LC(a6)	; gb_copinit
	move.l	50(a4),COP2LC(a6)	; gb_LOFlist
	move.w	d0,COPJMP1(a6)
	move.w	sauve_adk(a5),d0
	or.w	#$8000,d0
	move.w	d0,ADKCON(a6)
	move.w	sauve_dma(a5),d0
	or.w	#$8000,d0
	move.w	d0,DMACON(a6)
	move.w	sauve_int(a5),d0
	or.w	#$c000,d0
	move.w	d0,INTENA(a6)
	move.l	4.w,a6
	jsr	Permit(a6)
	move.l	a4,a6
	jsr	DisownBlitter(a6)
	move.l	vue_systeme(a5),a1
	jsr	LoadView(a6)
	jsr	WaitTOF(a6)
	jsr	WaitTOF(a6)
	rts

systeme_ferme:
	move.l	4.w,a6
	move.l	base_gfx(a5),d0
	beq.s	.wb
	move.l	d0,a1
	jsr	CloseLibrary(a6)
.wb	move.l	msg_wb(a5),d0
	beq.s	.fin
	move.l	d0,-(sp)
	jsr	Forbid(a6)		; le Workbench attend la fin du programme pour le décharger
	move.l	(sp)+,a1
	jsr	ReplyMsg(a6)
.fin	rts

	section	donnees,data
attr_topaz:
	dc.l	nom_topaz
	dc.w	8
	dc.b	0,1			; FPF_ROMFONT
evenement:
	dc.l	0
	dc.b	1,0			; IECLASS_RAWKEY
	dc.w	0,0
	dc.l	0,0,0
nom_gfx:	dc.b	"graphics.library",0
nom_topaz:	dc.b	"topaz.font",0
nom_console:	dc.b	"console.device",0
nom_trackdisk:	dc.b	"trackdisk.device",0
	even
	section	variables,bss
requete:	ds.b	64
port:		ds.b	36
	section	code,code
