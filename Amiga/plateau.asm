; =============================================
; Affichage du plateau, des bateaux et du tableau de bord
; =============================================

PANNEAU_MOT	equ	13		; zone du tableau de bord : mots 13 à 19
PANNEAU_H	equ	203
LEGENDE_REGLAGES_Y	equ	PANNEAU_Y+187	; un clic sur cette ligne ouvre les réglages

; Écran de jeu : décor, chiffres, lettres et légende.
ecran_jeu:
	movem.l	d2-d3/a2-a3,-(sp)
	lea	decor_jeu,a0
	lea	palette_jeu,a1
	lea	abysse,a2
	lea	gris,a3
	moveq	#0,d0
	bsr	ecran_prepare
	move.w	#1,feu_actif(a5)
	move.w	#T_TITRE,d0
	bsr	texte_adresse
	tst.w	res_etat(a5)
	beq.s	.titre
	move.w	#T_CONTRE,d0		; en réseau : le nom de l'adversaire
	bsr	texte_adresse
	lea	tampon(a5),a1
	bsr	copie_texte
	move.b	#' ',(a1)+
	lea	res_adverse(a5),a0
	bsr	copie_texte
	lea	tampon(a5),a0
.titre	lea	style_menu,a2
	move.w	#160,d0
	moveq	#3,d1
	bsr	texte_centre
	lea	style_blanc,a2
	lea	chiffres,a3
	moveq	#0,d2
.chiffre
	move.w	d2,d0
	mulu	#CASE,d0
	add.w	#PLATEAU_X+CASE/2,d0
	moveq	#14,d1
	move.l	a3,a0
	bsr	texte_centre
	addq.l	#2,a3
	addq.w	#1,d2
	cmp.w	#10,d2
	bne.s	.chiffre
	moveq	#0,d2
.lettre	move.w	d2,d1
	mulu	#CASE,d1
	add.w	#PLATEAU_Y+5,d1
	moveq	#2,d0
	lea	tampon(a5),a0
	move.w	d2,d3
	add.w	#'A',d3
	move.b	d3,(a0)
	clr.b	1(a0)
	bsr	texte
	addq.w	#1,d2
	cmp.w	#10,d2
	bne.s	.lettre
	lea	textes_panneau,a0
	bsr	ecrit_textes
	lea	bob_flamme,a0
	move.w	#PANNEAU_X-2,d0
	move.w	#PANNEAU_Y+139,d1
	bsr	bob
	lea	bob_rond,a0
	add.w	#19,d1
	bsr	bob
	bsr	attend_blit
	bsr	ecran_montre
	movem.l	(sp)+,d2-d3/a2-a3
	rts

plateau_zone:
	moveq	#0,d0
	moveq	#PLATEAU_Y-1,d1
	moveq	#13,d2
	move.w	#10*CASE+1,d3
	rts
efface_plateau:
	movem.l	d2-d3,-(sp)
	bsr.s	plateau_zone
	bsr	efface_zone
	movem.l	(sp)+,d2-d3
	rts
montre_plateau:
	movem.l	d2-d3,-(sp)
	bsr.s	plateau_zone
	bsr	montre_zone
	movem.l	(sp)+,d2-d3
	rts

; Dessine le bateau d0 du camp en cours dans le plateau.
; a0 = tables de bobs : cinq horizontaux, puis cinq verticaux.
dessine_bateau:
	movem.l	d2/a2,-(sp)
	move.l	camp(a5),a1
	move.w	d0,d2
	add.w	d2,d2
	add.w	d2,d2
	moveq	#0,d1
	add.w	d0,a1
	tst.b	BAT_DIR(a1)
	beq.s	.sens
	lea	20(a0),a0
.sens	move.l	0(a0,d2.w),a0
	moveq	#0,d0
	move.b	BAT_X(a1),d0
	move.b	BAT_Y(a1),d1
	bsr.s	pose_case
	movem.l	(sp)+,d2/a2
	rts

; Dessine le bob a0 dans la case d0 = colonne, d1 = ligne.
pose_case:
	mulu	#CASE,d0
	add.w	#PLATEAU_X,d0
	mulu	#CASE,d1
	add.w	#PLATEAU_Y,d1
	bra	bob

; Tableau de bord : l'état des cinq bateaux du camp en cours.
; d0 = 1 : les bateaux en cours de partie, sinon tous intacts.
tableau_bord:
	movem.l	d2-d4/a2-a3,-(sp)
	move.w	d0,d4
	moveq	#PANNEAU_MOT,d0
	moveq	#18,d1
	moveq	#7,d2
	move.w	#PANNEAU_H,d3
	bsr	efface_zone
	move.l	camp(a5),a2
	lea	places_panneau,a3
	moveq	#0,d2
.un	lea	bobs_pn,a0
	tst.w	d4
	beq.s	.intact
	tst.b	BAT_RESTE(a2)
	bne.s	.intact
	lea	bobs_pc,a0
.intact	move.l	0(a0,d2.w),a0
	move.w	(a3)+,d0
	move.w	(a3)+,d1
	bsr	bob
	addq.l	#1,a2
	addq.w	#4,d2
	cmp.w	#4*NB_BATEAUX,d2
	bne.s	.un
	moveq	#PANNEAU_MOT,d0
	moveq	#18,d1
	moveq	#7,d2
	move.w	#PANNEAU_H,d3
	bsr	montre_zone
	movem.l	(sp)+,d2-d4/a2-a3
	rts

	section	donnees,data
; Porte-avions, croiseur, sous-marin, sous-marin, torpilleur
tailles:	dc.b	5,4,3,3,2
chiffres:	dc.b	"1",0,"2",0,"3",0,"4",0,"5",0,"6",0,"7",0,"8",0,"9",0,"10",0
	even
textes_panneau:
	dc.w	PANNEAU_X,PANNEAU_Y
	dc.l	style_blanc
	dc.w	T_LEGENDE_PA
	dc.w	PANNEAU_X,PANNEAU_Y+34
	dc.l	style_blanc
	dc.w	T_LEGENDE_CR
	dc.w	PANNEAU_X,PANNEAU_Y+68
	dc.l	style_blanc
	dc.w	T_LEGENDE_SM
	dc.w	PANNEAU_X,PANNEAU_Y+102
	dc.l	style_blanc
	dc.w	T_LEGENDE_TO
	dc.w	PANNEAU_X+22,PANNEAU_Y+145
	dc.l	style_or
	dc.w	T_LEGENDE_TOUCHE
	dc.w	PANNEAU_X+22,PANNEAU_Y+164
	dc.l	style_cyan
	dc.w	T_LEGENDE_EAU
	dc.w	PANNEAU_X+4,PANNEAU_Y+178
	dc.l	style_bleu
	dc.w	T_LEGENDE_STOP
	dc.w	PANNEAU_X+4,LEGENDE_REGLAGES_Y
	dc.l	style_bleu
	dc.w	T_LEGENDE_REGLAGES
	dc.w	-1
places_panneau:
	dc.w	PANNEAU_X+4,PANNEAU_Y+12,PANNEAU_X+4,PANNEAU_Y+46
	dc.w	PANNEAU_X+4,PANNEAU_Y+80,PANNEAU_X+52,PANNEAU_Y+80,PANNEAU_X+4,PANNEAU_Y+114
	section	code,code
