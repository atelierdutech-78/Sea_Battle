; =============================================
; BATAILLE NAVALE - Amiga 500 et suivants (PAL)
; Assembleur 68000, syntaxe Devpac / vasm
;
; Contre l'ordinateur, ou à deux par le serveur. Mêmes règles que la version C64.
; =============================================

	section	code,code		; le programme commence au début de la première section
	include	"constantes.asm"
	include	"graphismes.asm"	; fichiers calculés par outils/construit.py
	include	"textes.asm"
	include	"sons.asm"

	section	code,code
debut:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	variables,a5
	move.l	sp,pile_depart(a5)
	bsr	systeme_ouvre
	tst.l	d0
	beq.s	.ferme
	lea	images_rle,a0
	lea	images,a1
	move.l	#TAILLE_IMAGES,d0
	bsr	decompresse
	ifd	TEST
	bsr	essai_ouvre
	endc
	bsr	systeme_prend
	move.l	#1,alea(a5)
	move.w	#160,souris_x(a5)
	move.w	#128,souris_y(a5)
	move.w	#LANGUE_DEPART,langue(a5)
	bsr	change_langue
	ifd	TEST
	bsr	essai_regles
	endc
	bsr.s	jeu
	bsr	modem_coupe
	bsr	son_coupe
	bsr	systeme_rend
	ifd	TEST
	bsr	essai_ferme
	endc
.ferme	bsr	systeme_ferme
	movem.l	(sp)+,d0-d7/a0-a6
	moveq	#0,d0
	rts

; ---------------------------------------------
; Boucle du jeu. Rend la main quand le joueur quitte.
; ---------------------------------------------
jeu:
	move.l	sp,pile_titre(a5)
	bsr	ecran_langue
; ESC ramène ici, quel que soit l'appelant.
retour_titre:
	move.l	pile_titre(a5),sp
	clr.w	fin_vue(a5)
	bsr	son_coupe
	bsr	ecran_titre
	tst.w	d0
	beq.s	.partie
	cmp.w	#1,d0
	beq.s	.quitte
	bsr	reseau_jeu
	bra.s	retour_titre
.partie	bsr	ecran_jeu
	clr.w	pos_x(a5)		; premier bateau en A1, horizontal
	clr.w	pos_y(a5)
	clr.w	dir(a5)
	bsr	place_joueur
	moveq	#CAMP_ORDI,d0
	bsr	place_hasard
	ifd	TEST
	bsr	essai_flotte
	endc
	bsr	prepare_partie
	bsr	records_commence
.tours	bsr	tour_joueur
	moveq	#CAMP_ORDI,d0
	tst.b	camp_ordi+TOTAL(a5)
	beq.s	.finie
	bsr	tour_ordi
	moveq	#CAMP_JOUEUR,d0
	tst.b	camp_joueur+TOTAL(a5)
	bne.s	.tours
.finie	bsr	records_ajoute
	bsr	ecran_fin
	bra.s	.partie
.quitte	rts

	include	"systeme.asm"
	include	"graphique.asm"
	include	"son.asm"
	include	"saisie.asm"
	include	"hasard.asm"
	include	"plateau.asm"
	include	"placement.asm"
	include	"tir.asm"
	include	"ordinateur.asm"
	include	"modem.asm"
	include	"reseau.asm"
	include	"ecrans.asm"
	include	"records.asm"
	include	"essai.asm"

	section	donnees,data
images_rle:	incbin	"images.rle"
decor_titre:	incbin	"titre.rle"
decor_jeu:	incbin	"jeu.rle"
decor_aide:	incbin	"aide.rle"
	section	variables,bss
	even
variables:	ds.b	TAILLE_VARS
	even
sauve_fond:	ds.b	FENETRE_H*RANGEE	; image sous la fenêtre des réglages
sauve_travail:	ds.b	FENETRE_H*RANGEE
