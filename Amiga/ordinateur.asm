; =============================================
; Tour de l'ordinateur
;
; Pour choisir, il lit seulement connu : ses propres tirs et leurs
; résultats. Il ne lit jamais la flotte du joueur.
;
; Chaque case non jouée reçoit une note. Il tire au hasard parmi les
; cases qui ont la meilleure note :
;   1  chasse, (colonne + ligne) impair
;   2  chasse, (colonne + ligne) pair
;   3  poursuite, voisine d'une case touchée
;   4  poursuite, au bout de deux cases touchées alignées
;   5  comme 4, à côté de la dernière case touchée
; =============================================

DELAI_VISE	equ	40		; trames : viseur montré avant le tir
DELAI_RESULTAT	equ	60

tour_ordi:
	move.w	pos_x(a5),sauve_x(a5)	; pos_x et pos_y servent aussi à l'ordinateur
	move.w	pos_y(a5),sauve_y(a5)
	moveq	#CAMP_JOUEUR,d0
	moveq	#1,d1
	bsr	montre_camp
	move.w	#T_VISE,d0
	bsr	texte_adverse
	bsr	affiche_texte
.joue	bsr	choisit_adverse
	bsr	viseur_montre
	moveq	#DELAI_VISE,d0
	bsr	pause
	bsr	ia_tire
	bsr	viseur_cache
	move.w	ia_resultat(a5),d0
	bsr	montre_tir
	moveq	#CAMP_JOUEUR,d0
	moveq	#1,d1
	bsr	montre_camp
	bsr	viseur_montre		; montre encore la case jouée
	bsr.s	ordi_message
	moveq	#DELAI_RESULTAT,d0
	bsr	pause
	bsr	confirme_tir
	cmp.w	#TIR_EAU,ia_resultat(a5)
	beq.s	.fin
	tst.b	camp_joueur+TOTAL(a5)
	bne.s	.joue
.fin	move.w	sauve_x(a5),pos_x(a5)
	move.w	sauve_y(a5),pos_y(a5)
	rts

; Affiche la case jouée et le résultat, par exemple "D10 : TOUCHE !".
ordi_message:
	move.w	#T_O_EAU,d0
	bsr	texte_adverse
	cmp.w	#TIR_EAU,ia_resultat(a5)
	beq.s	.copie
	move.w	#T_O_TOUCHE,d0
	bsr	texte_adverse
	cmp.w	#TIR_TOUCHE,ia_resultat(a5)
	beq.s	.copie
	move.w	tir_num(a5),d1
	add.w	d1,d1
	lea	msg_o_coule,a0
	move.w	0(a0,d1.w),d0
.copie	bsr	texte_adresse
	lea	tampon(a5),a1
.car	move.b	(a0)+,(a1)+
	bne.s	.car
	lea	tampon(a5),a0
	move.w	pos_y(a5),d0
	add.b	#'A',d0
	move.b	d0,(a0)
	move.w	pos_x(a5),d0
	add.b	#'1',d0
	move.b	d0,1(a0)
	cmp.w	#9,pos_x(a5)
	bne.s	.affiche
	move.b	#'1',1(a0)
	move.b	#'0',2(a0)
.affiche
	move.w	#-1,msg_num(a5)
	bra	affiche_msg

; ---------------------------------------------
; Choisit une case et la rend dans pos_x, pos_y.
; ---------------------------------------------
ia_choisit:
	movem.l	d2-d4/a2,-(sp)
	clr.w	ia_max(a5)
	clr.w	ia_nb(a5)
	moveq	#0,d3			; ligne
	lea	connu+13(a5),a2
.ligne	moveq	#0,d2			; colonne
.colonne
	tst.b	(a2)
	bne.s	.suivante
	bsr.s	ia_evalue
	cmp.w	ia_max(a5),d0
	bcs.s	.suivante
	beq.s	.ajoute
	move.w	d0,ia_max(a5)		; meilleure note : la liste repart de zéro
	clr.w	ia_nb(a5)
.ajoute	move.w	d3,d0
	mulu	#10,d0
	add.w	d2,d0
	lea	candidats(a5),a0
	add.w	ia_nb(a5),a0
	move.b	d0,(a0)
	addq.w	#1,ia_nb(a5)
.suivante
	addq.l	#1,a2
	addq.w	#1,d2
	cmp.w	#10,d2
	bne.s	.colonne
	addq.l	#2,a2
	addq.w	#1,d3
	cmp.w	#10,d3
	bne.s	.ligne
.rang	bsr	octet_hasard		; nombre de 0 à ia_nb - 1
	and.w	#$7f,d0
	cmp.w	ia_nb(a5),d0
	bcc.s	.rang
	lea	candidats(a5),a0
	moveq	#0,d1
	move.b	0(a0,d0.w),d1
	divu	#10,d1
	move.w	d1,pos_y(a5)
	swap	d1
	move.w	d1,pos_x(a5)
	movem.l	(sp)+,d2-d4/a2
	rts

; Rend dans d0 la note de la case a2 (colonne d2, ligne d3).
ia_evalue:
	movem.l	d2-d5/a2-a3,-(sp)
	add.w	d3,d2
	moveq	#2,d0
	btst	#0,d2
	beq.s	.pair
	moveq	#1,d0
.pair	lea	connu(a5),a0
	add.w	ia_dernier(a5),a0	; dernière case touchée
	lea	ecarts,a1
	moveq	#3,d5
.direction
	move.w	(a1)+,d4
	lea	0(a2,d4.w),a3
	cmp.b	#CONNU_TOUCHE,(a3)
	bne.s	.suivante
	moveq	#3,d1
	cmp.b	#CONNU_TOUCHE,0(a3,d4.w)
	bne.s	.compare
	moveq	#4,d1
	cmp.l	a0,a3
	bne.s	.compare
	moveq	#5,d1
.compare
	cmp.w	d0,d1
	bls.s	.suivante
	move.w	d1,d0
.suivante
	dbra	d5,.direction
	movem.l	(sp)+,d2-d5/a2-a3
	rts

; ---------------------------------------------
; Tire en (pos_x, pos_y) et retient le résultat.
; ---------------------------------------------
ia_tire:
	moveq	#CAMP_JOUEUR,d0
	bsr	choisit_camp
	bsr	tire
	move.w	d0,ia_resultat(a5)
	move.w	pos_y(a5),d1
	mulu	#12,d1
	add.w	pos_x(a5),d1
	add.w	#13,d1
	lea	connu(a5),a0
	cmp.w	#TIR_COULE,d0
	beq.s	.coule
	move.b	d0,0(a0,d1.w)		; CONNU_EAU et CONNU_TOUCHE valent TIR_EAU et TIR_TOUCHE
	cmp.w	#TIR_TOUCHE,d0
	bne.s	.fin
	move.w	d1,ia_dernier(a5)
.fin	rts
; Un bateau coulé est montré en entier : ses cases sont connues.
.coule	lea	camp_joueur(a5),a1
	add.w	tir_num(a5),a1
	moveq	#0,d1
	move.b	BAT_Y(a1),d1
	mulu	#12,d1
	add.l	d1,a0
	moveq	#0,d1
	move.b	BAT_X(a1),d1
	lea	13(a0,d1.w),a0
	moveq	#1,d0
	tst.b	BAT_DIR(a1)
	beq.s	.sens
	moveq	#12,d0
.sens	move.w	tir_num(a5),d1
	lea	tailles,a1
	move.b	0(a1,d1.w),d1
	subq.w	#1,d1
.case	move.b	#CONNU_COULE,(a0)
	add.w	d0,a0
	dbra	d1,.case
	rts

	section	donnees,data
; Droite, gauche, bas, haut
ecarts:	dc.w	1,-1,12,-12
; Les 4 premiers caractères du texte reçoivent la case, de A1 à J10.
msg_o_coule:	dc.w	T_O_COULE_PA,T_O_COULE_CR,T_O_COULE_SM,T_O_COULE_SM,T_O_COULE_TO
	section	code,code
