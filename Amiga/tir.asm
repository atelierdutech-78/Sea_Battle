; =============================================
; Tirs, viseur et vues du plateau
; =============================================

DELAI_TOUR	equ	45		; trames d'attente après un tir à l'eau

; Efface les tirs et remet les compteurs des deux camps au départ.
prepare_partie:
	clr.w	ia_dernier(a5)
	lea	connu(a5),a0
	move.w	#TAILLE_CONNU-1,d0
.connu	clr.b	(a0)+
	dbra	d0,.connu
	lea	camp_joueur(a5),a0
	bsr.s	.camp
	lea	camp_ordi(a5),a0
	bsr.s	.camp
	move.w	#4,pos_x(a5)		; viseur au centre
	move.w	#4,pos_y(a5)
	rts
.camp	move.b	#17,TOTAL(a0)
	lea	BAT_RESTE(a0),a1
	movem.l	a0,-(sp)
	lea	tailles,a0
	moveq	#NB_BATEAUX-1,d0
.bateau	move.b	(a0)+,(a1)+
	dbra	d0,.bateau
	movem.l	(sp)+,a0
	lea	TIRS(a0),a0
	moveq	#99,d0
.tir	clr.b	(a0)+
	dbra	d0,.tir
	rts

; Tire en (pos_x, pos_y) sur le camp en cours.
; Rend TIR_REFUSE, TIR_EAU, TIR_TOUCHE ou TIR_COULE dans d0.
tire:
	move.l	camp(a5),a0
	move.w	pos_y(a5),d1
	mulu	#10,d1
	add.w	pos_x(a5),d1
	lea	0(a0,d1.w),a1
	tst.b	TIRS(a1)
	bne.s	.refuse
	moveq	#0,d0
	move.b	FLOTTE(a1),d0
	bne.s	.touche
	move.b	#1,TIRS(a1)
	moveq	#TIR_EAU,d0
	rts
.touche	move.b	#2,TIRS(a1)
	subq.w	#1,d0
	move.w	d0,tir_num(a5)
	subq.b	#1,TOTAL(a0)
	add.w	d0,a0
	subq.b	#1,BAT_RESTE(a0)
	beq.s	.coule
	moveq	#TIR_TOUCHE,d0
	rts
.coule	moveq	#TIR_COULE,d0
	rts
.refuse	moveq	#TIR_REFUSE,d0
	rts

; Son et animation du tir. d0 = TIR_EAU, TIR_TOUCHE ou TIR_COULE.
montre_tir:
	movem.l	d2,-(sp)
	move.w	d0,d2
	add.w	d0,d0
	lea	sons_tir-2,a0
	move.w	0(a0,d0.w),d0
	bsr	joue_son
	tst.w	sans_tir(a5)
	bne.s	.fixe
	lea	anim_gerbe,a0
	cmp.w	#TIR_EAU,d2
	beq.s	.anime
	lea	anim_explo,a0
.anime	bsr	anime_tir
.fixe	movem.l	(sp)+,d2
	rts

; ---------------------------------------------
; Tour du joueur : rend la main après un tir à l'eau
; ou quand toute la flotte adverse est coulée.
; ---------------------------------------------
tour_joueur:
	movem.l	d2,-(sp)
.debut	bsr	montre_tirs
	bsr	oublie_saisie		; oublie les touches frappées pendant l'attente
	move.w	#T_A_VOUS,d0
	bsr	affiche_texte
	moveq	#SOURIS_PLATEAU,d0
	bsr	fixe_souris
.vise	bsr	viseur_montre
.attend	bsr	attend_action
	cmp.w	#ACT_VALIDE,d0
	beq.s	.tire
	cmp.w	#ACT_HASARD,d0
	beq.s	.attend
	bsr	action_vue
	bne.s	.flotte
	cmp.w	#ACT_CASE,d0
	beq.s	.vise
	cmp.w	#ACT_HORIZ,d0
	bcc.s	.attend
	bsr	applique_action
	bsr	borne_viseur
	bra.s	.vise

.flotte	bsr	regarde_flotte
	bra.s	.debut

.tire	moveq	#CAMP_ORDI,d0
	bsr	choisit_camp
	bsr	tire_adverse
	move.w	d0,d2
	beq.s	.refuse
	bsr	viseur_cache
	bsr	montre_tir
	bsr	montre_tirs
	cmp.w	#TIR_EAU,d2
	beq.s	.eau
	cmp.w	#TIR_COULE,d2
	beq.s	.coule
	move.w	#T_TOUCHE,d0
	bsr	affiche_texte
	bra.s	.vise
.refuse	move.w	#SON_REFUS,d0
	bsr	joue_son
	move.w	#T_DEJA,d0
	bsr	affiche_texte
	bra.s	.attend
.coule	move.w	tir_num(a5),d0
	add.w	d0,d0
	lea	msg_coule,a0
	move.w	0(a0,d0.w),d0
	bsr	affiche_texte
	move.l	camp(a5),a0
	tst.b	TOTAL(a0)
	bne	.vise
	moveq	#80,d0
	bsr	pause
	bra.s	.fin
.eau	move.w	#T_EAU,d0
	bsr	texte_adverse
	bsr	affiche_texte
	moveq	#DELAI_TOUR,d0
	bsr	pause
.fin	movem.l	(sp)+,d2
	rts

borne_viseur:
	moveq	#9,d1
	cmp.w	pos_x(a5),d1
	bcc.s	.y
	move.w	d1,pos_x(a5)
.y	cmp.w	pos_y(a5),d1
	bcc.s	.fin
	move.w	d1,pos_y(a5)
.fin	rts

; ---------------------------------------------
; Vues
; ---------------------------------------------

; Rend Z à 0 si l'action d0 demande de changer de vue. Conserve d0.
action_vue:
	cmp.w	#ACT_TOURNE,d0
	beq.s	.oui
	cmp.w	#ACT_HORIZ,d0
	beq.s	.feu
	cmp.w	#ACT_VERT,d0
	bne.s	.non
.feu	tst.w	valeur(a5)		; feu tenu : seul le premier geste compte
	bne.s	.non
.oui	moveq	#1,d1
	rts
.non	moveq	#0,d1
	rts

; Montre la flotte du joueur jusqu'au prochain changement de vue.
regarde_flotte:
	moveq	#CAMP_JOUEUR,d0
	moveq	#1,d1
	bsr.s	montre_camp
	move.w	#T_MA_FLOTTE,d0
	bsr	affiche_texte
	moveq	#SOURIS_LIBRE,d0
	bsr	fixe_souris
.attend	bsr	attend_action
	bsr.s	action_vue
	beq.s	.attend
	rts

montre_tirs:
	moveq	#CAMP_ORDI,d0
	moveq	#0,d1
; Dessine le camp d0. d1 = 0 : seulement les bateaux coulés.
montre_camp:
	movem.l	d2-d5/a2,-(sp)
	move.w	d1,d5
	bsr	choisit_camp
	move.l	a0,a2
	bsr	viseur_cache
	bsr	efface_plateau
	moveq	#0,d2
.bateau	lea	bobs_ch,a0		; épave
	tst.b	BAT_RESTE(a2)
	beq.s	.dessine
	tst.w	d5
	beq.s	.suivant
	lea	bobs_nh,a0
.dessine
	move.w	d2,d0
	bsr	dessine_bateau
.suivant
	addq.l	#1,a2
	addq.w	#1,d2
	cmp.w	#NB_BATEAUX,d2
	bne.s	.bateau

; Marque les tirs, sauf sur les bateaux coulés.
	move.l	camp(a5),a2
	moveq	#0,d3			; ligne
.ligne	moveq	#0,d2			; colonne
.case	move.b	TIRS(a2),d0
	beq.s	.apres
	lea	bob_rond,a0
	subq.b	#1,d0
	beq.s	.marque
	moveq	#0,d0
	move.b	FLOTTE(a2),d0
	move.l	camp(a5),a1
	add.w	d0,a1
	tst.b	BAT_RESTE-1(a1)
	beq.s	.apres
	lea	bob_flamme,a0
.marque	move.w	d2,d0
	move.w	d3,d1
	bsr	pose_case
.apres	addq.l	#1,a2
	addq.w	#1,d2
	cmp.w	#10,d2
	bne.s	.case
	addq.w	#1,d3
	cmp.w	#10,d3
	bne.s	.ligne
	bsr	montre_plateau
	moveq	#1,d0
	bsr	tableau_bord
	movem.l	(sp)+,d2-d5/a2
	rts

	section	donnees,data
sons_tir:	dc.w	SON_EAU,SON_TOUCHE,SON_COULE
msg_coule:	dc.w	T_COULE_PA,T_COULE_CR,T_COULE_SM,T_COULE_SM,T_COULE_TO
	section	code,code
