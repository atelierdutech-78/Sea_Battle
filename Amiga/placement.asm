; =============================================
; Placement des bateaux
; =============================================

; Choisit le camp d0 (CAMP_JOUEUR ou CAMP_ORDI). Rend son adresse dans a0.
choisit_camp:
	lea	camp_joueur(a5),a0
	tst.w	d0
	beq.s	.oui
	lea	camp_ordi(a5),a0
.oui	move.l	a0,camp(a5)
	move.b	d0,NUM_CAMP(a0)
	rts

; Choisit le camp d0 et vide sa flotte.
ouvre_camp:
	bsr.s	choisit_camp
	moveq	#99,d0
.vide	clr.b	(a0)+			; FLOTTE est au début
	dbra	d0,.vide
	clr.w	num(a5)
	rts

; Pour le bateau en cours, rend a0 = première case, a1 = pas, d1 = cases.
premiere_case:
	move.l	camp(a5),a0
	move.w	pos_y(a5),d1
	mulu	#10,d1
	add.w	pos_x(a5),d1
	add.w	d1,a0
	sub.l	a1,a1
	addq.w	#1,a1
	tst.w	dir(a5)
	beq.s	.sens
	lea	10,a1
.sens	move.w	num(a5),d1
	move.l	a0,-(sp)
	lea	tailles,a0
	move.b	0(a0,d1.w),d1
	move.l	(sp)+,a0
	rts

; Teste le bateau en cours. Rend d0 = 1 si le placement est interdit.
teste_place:
	bsr.s	premiere_case
	move.w	pos_x(a5),d0
	tst.w	dir(a5)
	beq.s	.bord
	move.w	pos_y(a5),d0
.bord	add.w	d1,d0
	cmp.w	#11,d0			; position + taille = 10 est permis
	bcc.s	.non
	subq.w	#1,d1
.case	tst.b	(a0)
	bne.s	.non
	add.l	a1,a0
	dbra	d1,.case
	moveq	#0,d0
	rts
.non	moveq	#1,d0
	rts

; Écrit le bateau en cours dans la flotte et dans les tables.
pose_bateau:
	bsr.s	premiere_case
	move.w	num(a5),d0
	addq.w	#1,d0			; valeur à écrire : 1 à 5
	subq.w	#1,d1
.case	move.b	d0,(a0)
	add.l	a1,a0
	dbra	d1,.case
	bsr.s	note_bateau
	addq.w	#1,num(a5)
	rts

; Copie la position du bateau en cours dans les tables du camp.
note_bateau:
	move.l	camp(a5),a0
	add.w	num(a5),a0
	move.b	pos_x+1(a5),BAT_X(a0)
	move.b	pos_y+1(a5),BAT_Y(a0)
	move.b	dir+1(a5),BAT_DIR(a0)
	rts

; Place au hasard toute la flotte du camp d0.
place_hasard:
	bsr	ouvre_camp
.bateau	bsr	hasard_10
	move.w	d0,pos_x(a5)
	bsr	hasard_10
	move.w	d0,pos_y(a5)
	bsr	octet_hasard
	and.w	#1,d0
	move.w	d0,dir(a5)
	bsr	teste_place
	tst.w	d0
	bne.s	.bateau
	bsr.s	pose_bateau
	cmp.w	#NB_BATEAUX,num(a5)
	bne.s	.bateau
	rts

; ---------------------------------------------
; Placement par le joueur
; ---------------------------------------------
place_joueur:
	moveq	#CAMP_JOUEUR,d0
	bsr	ouvre_camp
	moveq	#0,d0
	bsr	tableau_bord
	moveq	#SOURIS_PLATEAU,d0
	bsr	fixe_souris
	bsr	oublie_saisie
.affiche
	bsr	borne_position
	bsr	montre_placement
	move.w	num(a5),d0
	add.w	d0,d0
	lea	msg_place,a0
	move.w	0(a0,d0.w),d0
	bsr	affiche_texte
.attend	bsr	attend_action
	cmp.w	#ACT_VALIDE,d0
	beq.s	.valide
	cmp.w	#ACT_HASARD,d0
	beq.s	.hasard
	cmp.w	#ACT_FONCTION,d0
	beq.s	.attend
	bsr	applique_action
	bra.s	.affiche

.valide	bsr	borne_position		; un clic a pu changer la case
	bsr	teste_place
	tst.w	d0
	bne.s	.refuse
	bsr	pose_bateau
	move.w	#SON_POSE,d0
	bsr	joue_son
	cmp.w	#NB_BATEAUX,num(a5)
	bne.s	.affiche
	bra.s	.confirme

.refuse	move.w	#SON_REFUS,d0
	bsr	joue_son
	bsr	montre_placement
	move.w	#T_REFUSE,d0
	bsr	affiche_texte
	bra.s	.attend

.hasard	move.w	#SON_POSE,d0
	bsr	joue_son
	moveq	#CAMP_JOUEUR,d0
	bsr	place_hasard
.confirme
	bsr	montre_placement
	move.w	#T_PRETE,d0
	bsr	affiche_texte
	moveq	#SOURIS_LIBRE,d0
	bsr	fixe_souris
.attend_ok
	bsr	attend_action
	cmp.w	#ACT_HASARD,d0
	beq.s	.hasard
	cmp.w	#ACT_VALIDE,d0
	bne.s	.attend_ok
	rts

; Déplace ou tourne le bateau, ou déplace le viseur, selon l'action d0.
applique_action:
	cmp.w	#ACT_VERT+1,d0
	bcc.s	.fin			; ACT_CASE : déjà fait
	add.w	d0,d0
	lea	.table,a0
	move.w	0(a0,d0.w),d0
	jmp	.table(pc,d0.w)
.table	dc.w	.fin-.table,.haut-.table,.bas-.table,.gauche-.table,.droite-.table,.fin-.table,.tourne-.table
	dc.w	.fin-.table,.ligne-.table,.colonne-.table,.horiz-.table,.vert-.table
.haut	tst.w	pos_y(a5)
	beq.s	.fin
	subq.w	#1,pos_y(a5)
	rts
.bas	addq.w	#1,pos_y(a5)
	rts
.gauche	tst.w	pos_x(a5)
	beq.s	.fin
	subq.w	#1,pos_x(a5)
	rts
.droite	addq.w	#1,pos_x(a5)
	rts
.tourne	eor.w	#1,dir(a5)
	rts
.ligne	move.w	valeur(a5),pos_y(a5)
	rts
.colonne
	move.w	valeur(a5),pos_x(a5)
	rts
.horiz	clr.w	dir(a5)
	rts
.vert	move.w	#1,dir(a5)
.fin	rts

; Garde le bateau en cours entier sur le plateau.
borne_position:
	move.w	num(a5),d0
	lea	tailles,a0
	moveq	#10,d1
	sub.b	0(a0,d0.w),d1		; dernière place possible
	tst.w	dir(a5)
	bne.s	.vertical
	bsr.s	.borne_x
	moveq	#9,d1
	bra.s	.borne_y
.vertical
	bsr.s	.borne_y
	moveq	#9,d1
.borne_x
	cmp.w	pos_x(a5),d1
	bcc.s	.fin
	move.w	d1,pos_x(a5)
.fin	rts
.borne_y
	cmp.w	pos_y(a5),d1
	bcc.s	.fin
	move.w	d1,pos_y(a5)
	rts

; Plateau, bateaux déjà placés, puis bateau en cours :
; doré = placement permis, rouge = case occupée.
montre_placement:
	movem.l	d2,-(sp)
	bsr	efface_plateau
	moveq	#0,d2
.un	cmp.w	num(a5),d2
	beq.s	.en_cours
	move.w	d2,d0
	lea	bobs_nh,a0
	bsr	dessine_bateau
	addq.w	#1,d2
	bra.s	.un
.en_cours
	cmp.w	#NB_BATEAUX,d2
	beq.s	.montre
	bsr	note_bateau
	bsr	teste_place
	lea	bobs_oh,a0
	tst.w	d0
	beq.s	.permis
	lea	bobs_rh,a0
.permis	move.w	d2,d0
	bsr	dessine_bateau
.montre	bsr	montre_plateau
	movem.l	(sp)+,d2
	rts

	section	donnees,data
msg_place:	dc.w	T_PLACE_PA,T_PLACE_CR,T_PLACE_SM,T_PLACE_SM,T_PLACE_TO
	section	code,code
