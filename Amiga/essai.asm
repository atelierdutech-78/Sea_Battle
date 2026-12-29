; =============================================
; Essais automatiques : assemblé seulement avec -dTEST, par outils/verifie_jeu.py.
;
; essai.bin joue à la place du joueur, une commande à la fois quand le jeu attend une action :
;   code de touche ($80 en plus = avec SHIFT)   $f0,n = attend n trames   $f1 = photo
;   $f2,x (2 octets),y = place la souris   $f3 = clic gauche   $f4 = clic droit
;   $f6,x,y = avance les compteurs de la souris (multiples de 4)
;   $f7,n = ESC dans n trames, même quand le jeu attend le serveur
;   $f5,n = photo dans n trames   $fe, en premier = essai des règles   $ff = fin
; Une photo contient l'écran, la liste du copper, les trois sprites, puis sur 32 bits
; les voies de Paula qui ont joué depuis la photo précédente.
; Le tout est écrit dans SYS:essai.out en quittant.
; =============================================

	ifd	TEST

TAILLE_ESSAI	equ	3000000
NB_FLOTTES	equ	1000
NB_PARTIES	equ	400

essai_ouvre:
	move.l	4.w,a6
	lea	essai_dos,a1
	moveq	#0,d0
	jsr	OpenLibrary(a6)
	move.l	d0,base_dos(a5)
	move.l	#TAILLE_ESSAI,d0
	moveq	#0,d1
	jsr	-198(a6)		; AllocMem
	move.l	d0,essai_tampon
	move.l	d0,essai_place
	move.l	#essai_commandes,essai_pos
	rts

essai_ferme:
	move.l	base_dos(a5),a6
	move.l	#essai_nom,d1
	move.l	#1006,d2
	jsr	-30(a6)			; Open
	move.l	d0,d4
	beq.s	.fin
	move.l	d4,d1
	move.l	essai_tampon,d2
	move.l	essai_place,d3
	sub.l	d2,d3
	jsr	-48(a6)			; Write
	move.l	d4,d1
	jsr	-36(a6)			; Close
.fin	move.l	4.w,a6
	move.l	essai_tampon,a1
	move.l	#TAILLE_ESSAI,d0
	jsr	-210(a6)		; FreeMem
	move.l	base_dos(a5),a1
	jsr	CloseLibrary(a6)
	rts

essai_trame:
	move.w	INTREQR(a6),d0
	and.w	#$0780,d0		; une voie demande une interruption quand elle joue
	or.w	d0,essai_voies
	move.w	d0,INTREQ(a6)
	tst.w	essai_esc
	beq.s	.pas_esc
	subq.w	#1,essai_esc
	bne.s	.pas_esc
	move.b	#$45,file_touches(a5)
	move.w	#1,nb_touches(a5)
.pas_esc
	tst.w	essai_photo
	beq.s	.fin
	subq.w	#1,essai_photo
	bne.s	.fin
	bsr.s	essai_capture
.fin	rts

essai_capture:
	movem.l	d0/a0-a1,-(sp)
	bsr	attend_blit
	move.l	essai_place,a1
	lea	ecran,a0
	move.w	#TAILLE_ECRAN/4-1,d0
	bsr.s	.copie
	lea	copper,a0
	move.w	#TAILLE_COP/4-1,d0
	bsr.s	.copie
	lea	spr_pointeur,a0
	moveq	#21,d0
	bsr.s	.copie
	lea	spr_viseur_g,a0
	moveq	#21,d0
	bsr.s	.copie
	lea	spr_viseur_d,a0
	moveq	#21,d0
	bsr.s	.copie
	clr.w	(a1)+
	move.w	essai_voies,(a1)+
	clr.w	essai_voies
	move.l	a1,essai_place
	movem.l	(sp)+,d0/a0-a1
	rts
.copie	move.l	(a0)+,(a1)+
	dbra	d0,.copie
	rts

; Appelé par lit_action, une fois par trame.
essai_saisie:
	movem.l	d0-d1/a0-a1,-(sp)
	tst.w	essai_attente
	beq.s	.lit
	subq.w	#1,essai_attente
	bra	.fin
.lit	move.w	#6,essai_attente	; laisse le jeu réagir
	move.l	essai_pos,a0
	moveq	#0,d1
	move.b	(a0)+,d1
	cmp.b	#$ff,d1
	beq	.quitte
	cmp.b	#$f0,d1
	bcc.s	.commande
	lea	file_touches(a5),a1
	move.w	nb_touches(a5),d0
	move.b	d1,0(a1,d0.w)
	addq.w	#1,nb_touches(a5)
	bra	.avance
.commande
	bne.s	.pas_f0
	move.b	(a0)+,d1
	and.w	#$ff,d1
	move.w	d1,essai_attente
	bra	.avance
.pas_f0	cmp.b	#$f1,d1
	bne.s	.pas_f1
	bsr	essai_capture
	bra.s	.avance
.pas_f1	cmp.b	#$f2,d1
	bne.s	.pas_f2
	move.b	(a0)+,d0
	lsl.w	#8,d0
	move.b	(a0)+,d0
	move.w	d0,souris_x(a5)
	moveq	#0,d0
	move.b	(a0)+,d0
	move.w	d0,souris_y(a5)
	move.w	#DELAI_POINTEUR,souris_vue(a5)
	bra.s	.avance
.pas_f2	cmp.b	#$f3,d1
	bne.s	.pas_f3
	move.w	#1,clic_gauche(a5)
	bra.s	.avance
.pas_f3	cmp.b	#$f4,d1
	bne.s	.pas_f4
	move.w	#1,clic_droit(a5)
	bra.s	.avance
.pas_f4	cmp.b	#$f6,d1
	bne.s	.pas_f6
	move.w	JOY0DAT(a6),d1
	add.b	(a0),d1
	ror.w	#8,d1
	add.b	1(a0),d1		; octet fort : vertical
	ror.w	#8,d1
	addq.l	#2,a0
	move.w	d1,$036(a6)		; JOYTEST
	bra.s	.avance
.pas_f6	cmp.b	#$f7,d1
	bne.s	.pas_f7
	move.b	(a0)+,d1
	and.w	#$ff,d1
	move.w	d1,essai_esc
	bra.s	.avance
.pas_f7	move.b	(a0)+,d1
	and.w	#$ff,d1
	move.w	d1,essai_photo
.avance	move.l	a0,essai_pos
.fin	movem.l	(sp)+,d0-d1/a0-a1
	rts
.quitte	move.l	pile_titre(a5),sp	; comme la fin de jeu
	rts

; Flotte connue de l'ordinateur : A1 à droite, C1 en bas, C3, E5, J9.
essai_flotte:
	moveq	#CAMP_ORDI,d0
	bsr	ouvre_camp
	lea	essai_places,a2
.un	move.b	(a2)+,pos_x+1(a5)
	move.b	(a2)+,pos_y+1(a5)
	move.b	(a2)+,dir+1(a5)
	bsr	pose_bateau
	cmp.w	#NB_BATEAUX,num(a5)
	bne.s	.un
	rts

; Essai des règles, sans affichage : flottes au hasard, puis parties de l'ordinateur seul.
essai_regles:
	move.l	essai_pos,a0
	cmp.b	#$fe,(a0)
	bne	.non
	addq.l	#1,essai_pos
	move.l	#$12345678,alea(a5)
	move.l	essai_place,a2
	move.w	#NB_FLOTTES-1,d7
.flotte	moveq	#CAMP_ORDI,d0
	bsr	place_hasard
	lea	camp_ordi(a5),a0
	bsr.s	.copie
	dbra	d7,.flotte
	move.w	#NB_PARTIES-1,d7
.partie	moveq	#CAMP_JOUEUR,d0
	bsr	place_hasard
	bsr	prepare_partie
	lea	camp_joueur(a5),a0
	bsr.s	.copie
	move.l	a2,a0			; numéro du tir de chaque case, 0 = pas jouée
	moveq	#99,d0
.vide	clr.b	(a0)+
	dbra	d0,.vide
	moveq	#0,d6
.tir	bsr	ia_choisit
	bsr	ia_tire
	addq.w	#1,d6
	move.w	pos_y(a5),d0
	mulu	#10,d0
	add.w	pos_x(a5),d0
	move.b	d6,0(a2,d0.w)
	cmp.w	#120,d6
	bcc.s	.trop
	tst.b	camp_joueur+TOTAL(a5)
	bne.s	.tir
.trop	lea	100(a2),a2
	dbra	d7,.partie
	move.l	a2,essai_place
.non	rts
.copie	moveq	#99,d0
.octet	move.b	(a0)+,(a2)+
	dbra	d0,.octet
	rts

	section	donnees,data
essai_dos:	dc.b	"dos.library",0
essai_nom:	dc.b	"SYS:essai.out",0
essai_places:	dc.b	0,0,0,0,2,1,2,2,0,4,4,1,8,9,0
essai_commandes:	incbin	"essai.bin"
	even
	section	variables,bss
	even
essai_tampon:	ds.l	1
essai_place:	ds.l	1
essai_pos:	ds.l	1
essai_attente:	ds.w	1
essai_photo:	ds.w	1
essai_esc:	ds.w	1
essai_voies:	ds.w	1
	section	code,code

	endc
