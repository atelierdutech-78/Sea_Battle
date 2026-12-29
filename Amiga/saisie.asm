; =============================================
; Saisie : clavier, souris et joystick port 2
;
; Clavier  : curseurs, W A S D ou Z Q S D ; lettre A-J (ligne), chiffre 1-9 et 0 (colonne),
;            SHIFT + A et SHIFT + D pour les lignes A et D,
;            ESPACE = tourner, RETURN = valider, R = hasard,
;            ESC = quitter, F1 à F4 = choix du titre, F5 = réglages, F6 = records
; Souris   : gauche = valider, droit = tourner ou changer de vue
; Joystick : direction = déplacer, feu bref = valider,
;            feu tenu + direction = orienter le bateau, ou changer de vue
; =============================================

DELAI_PREMIER	equ	15		; trames avant la répétition
DELAI_SUIVANT	equ	5
DELAI_POINTEUR	equ	150		; trames avant de cacher le pointeur

; Attend la prochaine trame, puis fait son travail. Conserve tout.
attend_trame:
	bsr	attend_vbl
; Travail d'une trame : saisie, son et couleurs. Conserve tout.
une_trame:
	movem.l	d0-d1/a0-a1,-(sp)
	addq.w	#1,trames(a5)
	addq.l	#1,horloge(a5)
	bsr	lit_touche
	bsr	lit_souris
	tst.w	res_etat(a5)
	beq.s	.local
	bsr	res_trame
.local	bsr	son_trame
	bsr	anime_ecran
	ifd	TEST
	bsr	essai_trame
	endc
	movem.l	(sp)+,d0-d1/a0-a1
	rts

; Attend d0 trames.
pause:
	bsr.s	attend_trame
	subq.w	#1,d0
	bne.s	pause
	rts

; Oublie les touches et les clics en attente.
oublie_saisie:
	clr.w	nb_touches(a5)
	clr.w	clic_gauche(a5)
	clr.w	clic_droit(a5)
	rts

; ---------------------------------------------
; Clavier : le registre série change à chaque appui et à chaque relâchement.
; ---------------------------------------------
lit_touche:
	move.b	CIAA_SDR,d0
	cmp.b	clavier_dernier(a5),d0
	beq.s	.repete
	move.b	d0,clavier_dernier(a5)
	bset	#6,CIAA_CRA		; réponse au clavier : 85 microsecondes au moins
	moveq	#2,d1
.une	move.b	VHPOSR(a6),d0
.meme	cmp.b	VHPOSR(a6),d0
	beq.s	.meme
	dbra	d1,.une
	bclr	#6,CIAA_CRA
	move.b	clavier_dernier(a5),d0
	not.b	d0
	ror.b	#1,d0
	; d0 = code de la touche, bit 7 = relâchée
	moveq	#0,d1
	move.b	d0,d1
	and.w	#$7f,d1
	cmp.w	#$60,d1			; les deux SHIFT
	beq.s	.shift
	cmp.w	#$61,d1
	beq.s	.shift
	cmp.w	#$60,d1
	bcc.s	.fin
	tst.b	d0
	bmi.s	.leve
	move.w	d1,touche_tenue(a5)
	move.w	#DELAI_PREMIER,touche_delai(a5)
	bra.s	ajoute_touche
.leve	cmp.w	touche_tenue(a5),d1
	bne.s	.fin
	clr.w	touche_tenue(a5)
.fin	rts
.shift	tst.b	d0
	spl	shift(a5)
	rts
.repete	move.w	touche_tenue(a5),d1	; seuls les curseurs se répètent
	cmp.w	#$4c,d1
	bcs.s	.fin
	cmp.w	#$4f,d1
	bhi.s	.fin
	subq.w	#1,touche_delai(a5)
	bne.s	.fin
	move.w	#DELAI_SUIVANT,touche_delai(a5)

; Ajoute le code d1 à la file, avec SHIFT dans le bit 7.
ajoute_touche:
	tst.b	shift(a5)
	beq.s	.simple
	bset	#7,d1
.simple	move.w	nb_touches(a5),d0
	cmp.w	#16,d0
	bcc.s	.plein
	lea	file_touches(a5),a0
	move.b	d1,0(a0,d0.w)
	addq.w	#1,nb_touches(a5)
.plein	rts

; ---------------------------------------------
; Souris
; ---------------------------------------------
lit_souris:
	move.w	JOY0DAT(a6),d0
	move.w	souris_brute(a5),d1
	move.w	d0,souris_brute(a5)
	cmp.w	d0,d1
	beq.s	.immobile
	move.w	#DELAI_POINTEUR,souris_vue(a5)
	move.w	d2,-(sp)
	move.w	d0,d2
	sub.b	d1,d2			; écart horizontal, sur 8 bits signés
	ext.w	d2
	add.w	souris_x(a5),d2
	bpl.s	.gauche
	moveq	#0,d2
.gauche	cmp.w	#319,d2
	ble.s	.droite
	move.w	#319,d2
.droite	move.w	d2,souris_x(a5)
	lsr.w	#8,d0
	lsr.w	#8,d1
	sub.b	d1,d0
	ext.w	d0
	add.w	souris_y(a5),d0
	bpl.s	.haut
	moveq	#0,d0
.haut	cmp.w	#255,d0
	ble.s	.bas
	move.w	#255,d0
.bas	move.w	d0,souris_y(a5)
	move.w	(sp)+,d2
	bra.s	.boutons
.immobile
	tst.w	souris_vue(a5)
	beq.s	.boutons
	subq.w	#1,souris_vue(a5)
.boutons
	moveq	#0,d0
	btst	#6,CIAA_PRA
	bne.s	.pas_gauche
	bset	#0,d0
.pas_gauche
	btst	#10-8,POTGOR(a6)
	bne.s	.pas_droit
	bset	#1,d0
.pas_droit
	move.w	souris_boutons(a5),d1
	move.w	d0,souris_boutons(a5)
	not.w	d1
	and.w	d0,d1			; seulement les nouveaux appuis
	btst	#0,d1
	beq.s	.droit
	move.w	#1,clic_gauche(a5)
.droit	btst	#1,d1
	beq.s	.fin
	move.w	#1,clic_droit(a5)
.fin	rts

; Choisit l'usage de la souris : d0 = SOURIS_... La case déjà sous le pointeur ne compte pas.
fixe_souris:
	move.w	d0,souris_mode(a5)
	bsr.s	sous_souris
	move.w	d0,souris_case(a5)
	rts

; Rend dans d0 la case (ligne * 10 + colonne) ou l'entrée sous la souris, ou -1.
sous_souris:
	cmp.w	#SOURIS_MENU,souris_mode(a5)
	beq.s	.menu
	cmp.w	#SOURIS_PLATEAU,souris_mode(a5)
	bne.s	.rien
	moveq	#0,d1
	move.w	souris_x(a5),d1
	sub.w	#PLATEAU_X,d1
	bcs.s	.rien
	divu	#CASE,d1
	cmp.w	#10,d1
	bcc.s	.rien
	moveq	#0,d0
	move.w	souris_y(a5),d0
	sub.w	#PLATEAU_Y,d0
	bcs.s	.rien
	divu	#CASE,d0
	cmp.w	#10,d0
	bcc.s	.rien
	mulu	#10,d0
	add.w	d1,d0
	rts
.menu	moveq	#0,d0
	move.w	souris_y(a5),d0
	sub.w	menu_y(a5),d0
	bcs.s	.rien
	divu	menu_pas(a5),d0
	cmp.w	menu_nb(a5),d0
	bcs.s	.oui
.rien	moveq	#-1,d0
.oui	rts

; Met la case ou l'entrée d0 dans pos_x et pos_y, ou dans valeur.
vise_souris:
	cmp.w	#SOURIS_MENU,souris_mode(a5)
	beq.s	.menu
	and.l	#$ffff,d0
	divu	#10,d0
	move.w	d0,pos_y(a5)
	swap	d0
	move.w	d0,pos_x(a5)
	rts
.menu	move.w	d0,valeur(a5)
	rts

; ---------------------------------------------
; Attend une action et la rend dans d0. Le paramètre est dans valeur.
; ESC revient au titre, ou au menu réseau, sauf dans les écrans du titre. F5 ouvre les réglages pendant la bataille.
; ---------------------------------------------
attend_action:
	bsr	attend_trame
	tst.w	res_etat(a5)
	beq.s	.local
	bsr	attend_reseau
.local	bsr.s	lit_action
	tst.w	d0
	beq.s	attend_action
	bsr	seme_hasard
	cmp.w	#ACT_FONCTION,d0
	bne.s	.autre
	tst.w	au_titre(a5)
	bne.s	.fin
	cmp.w	#FONCTION_REGLAGES,valeur(a5)
	bne.s	.fin
	bsr	fenetre_reglages
	bra.s	attend_action
.autre	cmp.w	#ACT_QUITTE,d0
	bne.s	.fin
	tst.w	au_titre(a5)
	bne.s	.fin
	tst.w	res_etat(a5)
	bne	res_quitte
	bra	retour_titre
.fin	rts

; Prend la plus ancienne touche dans d1, avec SHIFT dans le bit 7.
prend_touche:
	lea	file_touches(a5),a0
	moveq	#0,d1
	move.b	(a0),d1
	subq.w	#1,nb_touches(a5)
	moveq	#14,d0
.decale	move.b	1(a0),(a0)+
	dbra	d0,.decale
	clr.w	souris_vue(a5)
	rts

lit_action:
	ifd	TEST
	bsr	essai_saisie
	endc
	tst.w	nb_touches(a5)
	bne	.touche
	tst.w	clic_gauche(a5)
	beq.s	.droit
	clr.w	clic_gauche(a5)
	tst.w	au_titre(a5)
	bne.s	.usage
	cmp.w	#PANNEAU_X,souris_x(a5)
	bcs.s	.usage
	cmp.w	#LEGENDE_REGLAGES_Y-1,souris_y(a5)
	bcs.s	.usage
	cmp.w	#LEGENDE_REGLAGES_Y+9,souris_y(a5)
	bcc.s	.usage
	move.w	#FONCTION_REGLAGES,valeur(a5)
	moveq	#ACT_FONCTION,d0
	rts
.usage	tst.w	souris_mode(a5)
	beq.s	.valide
	bsr	sous_souris
	tst.w	d0
	bmi.s	.rien			; hors du plateau ou du menu
	move.w	d0,souris_case(a5)
	bsr	vise_souris
	cmp.w	#SOURIS_MENU,souris_mode(a5)
	bne.s	.valide
	move.w	valeur(a5),menu_choix(a5)
.valide	moveq	#ACT_VALIDE,d0
	rts
.droit	tst.w	clic_droit(a5)
	beq.s	.bouge
	clr.w	clic_droit(a5)
	moveq	#ACT_TOURNE,d0
	rts
.bouge	bsr	sous_souris
	cmp.w	souris_case(a5),d0
	beq	lit_joystick
	move.w	d0,souris_case(a5)
	bmi	lit_joystick
	bsr	vise_souris
	moveq	#ACT_CASE,d0
	cmp.w	#SOURIS_MENU,souris_mode(a5)
	bne.s	.fin
	moveq	#ACT_ENTREE,d0
.fin	rts
.rien	moveq	#ACT_RIEN,d0
	rts

.touche	bsr	prend_touche
	moveq	#0,d0			; d0 : 1 = SHIFT
	bclr	#7,d1
	sne	d0
	lea	touches_jeu,a0
.speciale
	cmp.b	(a0),d1
	beq.s	.trouvee
	addq.l	#4,a0
	tst.b	(a0)
	bpl.s	.speciale
	cmp.w	#64,d1
	bcc.s	.rien
	lea	touches(a5),a0		; lettre selon le clavier
	move.b	0(a0,d1.w),d1
	tst.b	d0
	bne.s	.ligne			; SHIFT : toujours une ligne
	lea	lettres_jeu,a0
.lettre	move.b	(a0)+,d0
	beq.s	.ligne
	cmp.b	d0,d1
	beq.s	.oui
	addq.l	#1,a0
	bra.s	.lettre
.oui	moveq	#0,d0
	move.b	(a0),d0
	rts
.ligne	sub.b	#'A',d1
	bcs.s	.rien
	cmp.b	#10,d1
	bcc.s	.rien
	move.w	d1,valeur(a5)
	moveq	#ACT_LIGNE,d0
	rts
.trouvee
	moveq	#0,d0
	move.b	2(a0),d0
	move.w	d0,valeur(a5)
	move.b	1(a0),d0
	rts

; ---------------------------------------------
lit_joystick:
	movem.l	d2-d3,-(sp)
	bsr	joystick
	move.w	d2,d1			; direction : 1 haut, 2 bas, 4 gauche, 8 droite
	btst	#7,CIAA_PRA
	bne.s	.leve
	move.w	#1,feu_tenu(a5)
	tst.w	d1
	beq.s	.neutre
	move.w	feu_tourne(a5),valeur(a5)
	beq.s	.oriente
	cmp.w	joy_dir(a5),d1		; même direction tenue : une seule action
	beq.s	.rien
.oriente
	move.w	d1,joy_dir(a5)		; évite un déplacement au relâchement
	move.w	#DELAI_PREMIER,joy_delai(a5)
	move.w	#1,feu_tourne(a5)
	moveq	#ACT_HORIZ,d0
	and.w	#3,d1
	beq.s	.fin
	moveq	#ACT_VERT,d0
	bra.s	.fin
.neutre	clr.w	joy_dir(a5)
	bra.s	.rien
.leve	tst.w	feu_tenu(a5)
	beq.s	.deplace
	clr.w	feu_tenu(a5)
	tst.w	feu_tourne(a5)
	bne.s	.a_tourne
	moveq	#ACT_VALIDE,d0
	bra.s	.fin
.a_tourne
	clr.w	feu_tourne(a5)
.rien	moveq	#ACT_RIEN,d0
.fin	movem.l	(sp)+,d2-d3
	rts
.deplace
	moveq	#DELAI_PREMIER,d3
	cmp.w	joy_dir(a5),d1
	bne.s	.nouvelle
	tst.w	d1
	beq.s	.rien
	subq.w	#1,joy_delai(a5)
	bne.s	.rien
	moveq	#DELAI_SUIVANT,d3
.nouvelle
	move.w	d1,joy_dir(a5)
	move.w	d3,joy_delai(a5)
	moveq	#ACT_HAUT,d0
.cherche
	lsr.w	#1,d1
	bcs.s	.fin
	addq.w	#1,d0
	cmp.w	#ACT_DROITE+1,d0
	bne.s	.cherche
	bra.s	.rien

; Rend dans d2 la direction du joystick. Change d0 et d1.
joystick:
	moveq	#0,d2
	move.w	JOY1DAT(a6),d0
	move.w	d0,d1
	lsr.w	#1,d1
	eor.w	d0,d1			; bit 8 = haut, bit 0 = bas
	btst	#8,d1
	beq.s	.bas
	bset	#0,d2
.bas	btst	#0,d1
	beq.s	.gauche
	bset	#1,d2
.gauche	btst	#9,d0
	beq.s	.droite
	bset	#2,d2
.droite	btst	#1,d0
	beq.s	.fin
	bset	#3,d2
.fin	rts

	section	donnees,data
; Code de touche, action, valeur, 0. Un code négatif finit la table.
touches_jeu:
	dc.b	$4c,ACT_HAUT,0,0,$4d,ACT_BAS,0,0,$4f,ACT_GAUCHE,0,0,$4e,ACT_DROITE,0,0
	dc.b	$44,ACT_VALIDE,0,0,$43,ACT_VALIDE,0,0,$40,ACT_TOURNE,0,0,$45,ACT_QUITTE,0,0
	dc.b	$50,ACT_FONCTION,0,0,$51,ACT_FONCTION,1,0,$52,ACT_FONCTION,2,0,$53,ACT_FONCTION,3,0
	dc.b	$54,ACT_FONCTION,FONCTION_REGLAGES,0,$55,ACT_FONCTION,FONCTION_RECORDS,0
	dc.b	$01,ACT_COLONNE,0,0,$02,ACT_COLONNE,1,0,$03,ACT_COLONNE,2,0,$04,ACT_COLONNE,3,0
	dc.b	$05,ACT_COLONNE,4,0,$06,ACT_COLONNE,5,0,$07,ACT_COLONNE,6,0,$08,ACT_COLONNE,7,0
	dc.b	$09,ACT_COLONNE,8,0,$0a,ACT_COLONNE,9,0
	dc.b	$1d,ACT_COLONNE,0,0,$1e,ACT_COLONNE,1,0,$1f,ACT_COLONNE,2,0,$2d,ACT_COLONNE,3,0
	dc.b	$2e,ACT_COLONNE,4,0,$2f,ACT_COLONNE,5,0,$3d,ACT_COLONNE,6,0,$3e,ACT_COLONNE,7,0
	dc.b	$3f,ACT_COLONNE,8,0,$0f,ACT_COLONNE,9,0
	dc.b	-1,0,0,0
; Lettre, action. Z et Q : claviers français.
lettres_jeu:
	dc.b	'W',ACT_HAUT,'Z',ACT_HAUT,'S',ACT_BAS,'A',ACT_GAUCHE,'Q',ACT_GAUCHE,'D',ACT_DROITE,'R',ACT_HASARD,0,0
	section	code,code
