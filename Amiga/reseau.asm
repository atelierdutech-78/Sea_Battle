; =============================================
; Jeu à deux par le serveur
;
; Le serveur juge les tirs. Le jeu réutilise tour_joueur et tour_ordi :
; tire_adverse envoie le tir, choisit_adverse attend celui de l'adversaire.
; =============================================

RAISON_AUCUNE	equ	0
RAISON_PARTI	equ	2
RAISON_PERDU	equ	4
RAISON_CODE	equ	6
RAISON_PLEIN	equ	8
RAISON_REFUS	equ	10
RAISON_APPEL	equ	12
RAISON_MODEM	equ	14

DELAI_REPONSE	equ	20		; trames sans réponse avant d'expliquer l'attente
RES_MENU_Y	equ	50
RES_MENU_PAS	equ	22
NB_MENU_RESEAU	equ	6
CHAMP_PAS	equ	10		; entre les deux lignes de l'adresse

; Un champ vide reprend sa valeur de départ. Un nom non tapé suit la langue.
res_defauts:
	tst.b	res_adresse(a5)
	bne.s	.nom
	lea	adresse_defaut,a0
	lea	res_adresse(a5),a1
	bsr.s	copie_texte
.nom	tst.b	res_nom(a5)
	beq.s	.remet
	tst.w	nom_saisi(a5)
	bne.s	.fin
.remet	clr.w	nom_saisi(a5)
	move.w	#T_NOM_DEFAUT,d0
	bsr	texte_adresse
	lea	res_nom(a5),a1
	bra.s	copie_texte
.fin	rts

; Copie le texte a0 en a1. Laisse a1 sur le 0 final.
copie_texte:
	move.b	(a0)+,(a1)+
	bne.s	copie_texte
	subq.l	#1,a1
	rts

; Prépare une page vide, sans la montrer.
res_page:
	movem.l	a2-a3,-(sp)
	move.w	#2,au_titre(a5)
	clr.w	feu_actif(a5)
	lea	decor_aide,a0
	lea	palette_jeu,a1
	lea	abysse,a2
	lea	gris,a3
	moveq	#0,d0
	bsr	ecran_prepare
	movem.l	(sp)+,a2-a3
	rts

; ---------------------------------------------
; Menu réseau. Rend la main avec RETOUR ou ESC.
; ---------------------------------------------
reseau_jeu:
	move.l	sp,res_pile(a5)
	clr.w	res_raison(a5)
	clr.w	res_choix(a5)
	clr.b	res_code(a5)
res_menu:
	bsr.s	res_page
	move.w	#T_RESEAU_TITRE,d0
	bsr	texte_adresse
	lea	style_menu,a2
	move.w	#160,d0
	moveq	#20,d1
	bsr	texte_centre
	bsr	ecran_montre
res_menu_suite:
	bsr	res_defauts
	lea	raison_textes,a0
	move.w	res_raison(a5),d0
	move.w	0(a0,d0.w),d0
	bsr	affiche_texte
	tst.w	res_raison(a5)
	beq.s	.choisit
	move.w	#SON_REFUS,d0
	bsr	joue_son
	clr.w	res_raison(a5)
.choisit
	move.l	#res_champs,menu_apres(a5)
	move.w	res_choix(a5),d0
	moveq	#NB_MENU_RESEAU,d1
	lea	menu_reseau,a0
	bsr	menu_choisit
	clr.l	menu_apres(a5)
	tst.w	d0
	bmi.s	.retour
	cmp.w	#5,d0
	beq.s	.retour
	move.w	d0,res_choix(a5)
	cmp.w	#2,d0
	bcs	res_joue
	beq.s	.code
	cmp.w	#3,d0
	beq.s	.nom
	lea	champ_adresse,a2
	bsr	champ_saisit
	bra.s	res_menu_suite
.nom	lea	champ_nom,a2
	bsr	champ_saisit
	move.w	#1,nom_saisi(a5)
	bra.s	res_menu_suite
.code	clr.b	res_code(a5)
	lea	champ_code,a2
	bsr	champ_saisit
	tst.w	d0
	bmi.s	.annule
	tst.b	res_code+CODE_MAX-1(a5)	; champ_saisit remplit le reste de zéros
	bne	res_joue
	move.w	#RAISON_CODE,res_raison(a5)
.annule	clr.b	res_code(a5)
	bra	res_menu_suite
.retour	rts

; Appelée par menu_choisit après ses textes : nom, adresse et code.
res_champs:
	movem.l	a2,-(sp)
	lea	champ_nom,a2
	bsr.s	champ_ecrit
	lea	champ_adresse,a2
	bsr.s	champ_ecrit
	lea	champ_code,a2
	bsr.s	champ_ecrit
	movem.l	(sp)+,a2
	rts

; ---------------------------------------------
; Champ de texte : lettres et chiffres, et ". - :" pour l'adresse.
; a2 = variable, longueur, premier mot, ligne, caractères par ligne.
; ---------------------------------------------
champ_ecrit:
	movem.l	d2-d3/a2-a4,-(sp)
	move.l	a2,a4
	move.w	(a4),d0
	lea	0(a5,d0.w),a3
	move.w	6(a4),d3
.ligne	lea	tampon(a5),a1
	move.w	8(a4),d2
.car	move.b	(a3)+,(a1)+
	beq.s	.fini
	subq.w	#1,d2
	bne.s	.car
	clr.b	(a1)
	bsr.s	.ecrit
	add.w	#CHAMP_PAS,d3		; la suite est sur la ligne du dessous
	bra.s	.ligne
.fini	bsr.s	.ecrit
	tst.w	champ_curseur(a5)
	beq.s	.fin
	move.w	d3,d1
	lea	curseur,a0
	lea	style_or,a2
	bsr	texte
.fin	movem.l	(sp)+,d2-d3/a2-a4
	rts
.ecrit	lea	tampon(a5),a0
	move.w	4(a4),d0
	lsl.w	#4,d0
	move.w	d3,d1
	lea	style_blanc,a2
	bra	texte

champ_zone:
	move.w	4(a2),d0
	move.w	6(a2),d1
	moveq	#PLAN/2-1,d2
	sub.w	d0,d2			; sans toucher au bord droit
	moveq	#CHAMP_PAS,d3
	cmp.w	#ADRESSE_MAX,2(a2)
	bne.s	.fin
	add.w	d3,d3			; l'adresse a deux lignes
.fin	rts

; Fait saisir le champ a2. Rend d0 = 0 avec RETURN, un clic ou le feu, -1 avec ESC.
champ_saisit:
	movem.l	d2-d5/a3,-(sp)
	move.w	#T_SAISIE,d0
	bsr	affiche_texte
	bsr	oublie_saisie
	move.w	(a2),d0
	lea	0(a5,d0.w),a3
	moveq	#-1,d5			; longueur
.mesure	addq.w	#1,d5
	tst.b	0(a3,d5.w)
	bne.s	.mesure
	move.w	d5,d0
.zeros	cmp.w	2(a2),d0
	bcc.s	.montre
	addq.w	#1,d0
	clr.b	0(a3,d0.w)
	bra.s	.zeros
.montre	move.w	#1,champ_curseur(a5)
	bsr.s	champ_zone
	bsr	efface_zone
	bsr	champ_ecrit
	clr.w	champ_curseur(a5)
	bsr.s	champ_zone
	bsr	montre_zone
.attend	bsr	attend_trame
	ifd	TEST
	bsr	essai_saisie
	endc
	tst.w	nb_touches(a5)
	bne.s	.touche
	tst.w	clic_gauche(a5)
	bne.s	.valide
	bsr	lit_joystick
	cmp.w	#ACT_VALIDE,d0
	bne.s	.attend
.valide	moveq	#0,d0
.fin	clr.w	clic_gauche(a5)
	bsr	seme_hasard
	movem.l	(sp)+,d2-d5/a3
	rts
.quitte	moveq	#-1,d0
	bra.s	.fin

.touche	bsr	prend_touche
	move.w	d1,d0
	and.w	#$7f,d0
	cmp.w	#$44,d0			; RETURN et ENTER
	beq.s	.valide
	cmp.w	#$43,d0
	beq.s	.valide
	cmp.w	#$45,d0
	beq.s	.quitte
	cmp.w	#$41,d0			; effacement arrière et DEL
	beq.s	.efface
	cmp.w	#$46,d0
	beq.s	.efface
	bsr.s	champ_car
	tst.b	d0
	beq.s	.attend
	cmp.w	2(a2),d5
	bcc.s	.attend
	move.b	d0,0(a3,d5.w)
	addq.w	#1,d5
	bra	.montre
.efface	tst.w	d5
	beq.s	.attend
	subq.w	#1,d5
	clr.b	0(a3,d5.w)
	bra	.montre

; Rend dans d0 le caractère de la touche d1 pour le champ a2, ou 0.
champ_car:
	moveq	#'-',d0
	cmp.b	#$4a,d1			; moins du pavé numérique
	beq.s	.signe
	moveq	#0,d0
	move.b	d1,d0
	bclr	#7,d0
	lea	touches(a5),a0
	beq.s	.simple
	lea	touches_maj(a5),a0
.simple	cmp.w	#64,d0
	bcc.s	.non
	cmp.w	#1,d0
	bcs.s	.table
	cmp.w	#10,d0
	bhi.s	.table
	lea	rangee_chiffres-1,a0	; les chiffres, même sur un clavier français
.table	move.b	0(a0,d0.w),d0
	cmp.b	#'0',d0
	bcs.s	.signe
	cmp.b	#'9',d0
	bls.s	.fin
	cmp.b	#'A',d0
	bcs.s	.signe
	cmp.b	#'Z',d0
	bls.s	.fin
.non	moveq	#0,d0
.fin	rts
.signe	cmp.w	#ADRESSE_MAX,2(a2)
	bne.s	.non
	cmp.b	#'-',d0
	beq.s	.fin
	cmp.b	#'.',d0
	beq.s	.fin
	cmp.b	#':',d0
	bne.s	.non
	rts

; ---------------------------------------------
; Appelle le serveur et trouve un adversaire.
; res_choix : 0 = au hasard, 1 = créer, 2 = rejoindre
; ---------------------------------------------
res_joue:
	move.w	#T_APPEL,d0
	bsr	affiche_texte
	bsr	oublie_saisie
	bsr	modem_ouvre
	tst.w	d0
	beq.s	.appelle
	moveq	#RAISON_MODEM,d0
	bra	res_abandonne
.appelle
	bsr	modem_appelle
	move.w	#1000,d2		; 20 secondes
.attend	bsr	attend_trame
	tst.w	res_connecte(a5)
	bne.s	.reussi
	tst.w	res_perdu(a5)
	bne.s	.echec
	bsr	res_stop
	dbra	d2,.attend
.echec	moveq	#RAISON_APPEL,d0
	bra	res_abandonne

.reussi	moveq	#15,d0
	bsr	pause
	lea	res_envoi+1(a5),a1
	move.b	#'1',(a1)+		; version, puis nom
	lea	res_nom(a5),a0
	bsr	copie_texte
	moveq	#'H',d0
	bsr	res_dit
	moveq	#'H',d0
	bsr	res_attends
	cmp.b	#'S',res_msg+2(a5)	; "H1S" : le serveur comprend S
	bne.s	.ancien
	move.w	#1,res_confirme(a5)
	bsr	confirme_tir		; annonce les suivants
.ancien

	lea	res_envoi+1(a5),a1
	clr.b	(a1)
	move.w	res_choix(a5),d2
	cmp.w	#2,d2
	bne.s	.choix
	lea	res_code(a5),a0
	bsr	copie_texte
.choix	lea	res_types,a0
	moveq	#0,d0
	move.b	0(a0,d2.w),d0
	bsr	res_dit
	clr.b	res_code(a5)
	cmp.w	#1,d2
	bne.s	.reunit
	moveq	#'C',d0			; montre le code
	bsr	res_attends
	bsr	res_page
	move.w	#T_DONNEZ,d0
	bsr	texte_adresse
	lea	style_blanc,a2
	move.w	#160,d0
	moveq	#90,d1
	bsr	texte_centre
	lea	res_msg+1(a5),a0
	lea	style_or,a2
	move.w	#160,d0
	moveq	#110,d1
	bsr	texte_centre
	bsr	ecran_montre
.reunit	move.w	#T_ATTENTE,d0
	bsr	affiche_texte
	moveq	#'D',d0			; deux joueurs réunis
	bsr	res_attends

; ---------------------------------------------
; Une partie. Le nom de l'adversaire est dans res_msg.
; ---------------------------------------------
res_manche:
	lea	res_msg+1(a5),a0
	lea	res_adverse(a5),a1
	moveq	#NOM_MAX-1,d0
.nom	move.b	(a0)+,(a1)+
	dbra	d0,.nom
	clr.b	(a1)
	clr.w	au_titre(a5)
	bsr	ecran_jeu
	clr.w	pos_x(a5)
	clr.w	pos_y(a5)
	clr.w	dir(a5)
	bsr	place_joueur

	lea	camp_joueur(a5),a0	; F : colonne, ligne, sens de chaque bateau
	lea	res_envoi+1(a5),a1
	moveq	#NB_BATEAUX-1,d1
.bateau	move.b	BAT_X(a0),d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	move.b	BAT_Y(a0),d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	move.b	BAT_DIR(a0),d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	addq.l	#1,a0
	dbra	d1,.bateau
	clr.b	(a1)
	moveq	#'F',d0
	bsr	res_dit
	move.w	#T_ATTENTE,d0
	bsr	affiche_texte
	moveq	#'G',d0
	bsr	res_attends
	moveq	#CAMP_ORDI,d0		; flotte adverse inconnue
	bsr	ouvre_camp
	bsr	prepare_partie
	bsr	records_commence
	cmp.b	#'1',res_msg+1(a5)
	bne.s	.adverse
.joueur	bsr	tour_joueur
	tst.b	camp_ordi+TOTAL(a5)
	beq.s	.finie
.adverse
	bsr	tour_ordi
	tst.b	camp_joueur+TOTAL(a5)
	bne.s	.joueur

.finie	moveq	#'V',d0			; flotte adverse
	bsr	res_attends
	moveq	#CAMP_ORDI,d0
	bsr	choisit_camp
	clr.w	num(a5)
	lea	res_msg+2(a5),a2
.devoile
	bsr.s	res_pose
	cmp.w	#NB_BATEAUX,num(a5)
	bne.s	.devoile
	clr.w	res_info(a5)
	moveq	#CAMP_ORDI,d0		; camp du perdant
	tst.b	camp_ordi+TOTAL(a5)
	beq.s	.perdant
	moveq	#CAMP_JOUEUR,d0
.perdant
	bsr	records_ajoute
	bsr	ecran_fin
	clr.w	res_fini(a5)
	clr.w	res_encore(a5)
	bsr	res_verifie
	clr.b	res_envoi+1(a5)
	moveq	#'N',d0			; nouvelle partie
	bsr	res_dit
	move.w	#T_ATTENTE,d0
	bsr	affiche_texte
	moveq	#'D',d0
	bsr	res_attends
	bra	res_manche

; Pose le bateau num du camp choisi, lu en a2. Avance a2.
res_pose:
	bsr.s	.chiffre
	move.w	d0,pos_x(a5)
	bsr.s	.chiffre
	move.w	d0,pos_y(a5)
	bsr.s	.chiffre
	move.w	d0,dir(a5)
	bra	pose_bateau
.chiffre
	moveq	#$0f,d0
	and.b	(a2)+,d0
	rts

; ---------------------------------------------
; Tir du joueur en (pos_x, pos_y). Même retour que tire.
; ---------------------------------------------
tire_adverse:
	tst.w	res_etat(a5)
	beq	tire
	movem.l	d2/a2-a3,-(sp)
	move.l	camp(a5),a3
	move.w	pos_y(a5),d2
	mulu	#10,d2
	add.w	pos_x(a5),d2
	lea	0(a3,d2.w),a2		; case visée
	moveq	#TIR_REFUSE,d0
	tst.b	TIRS(a2)
	bne	.fin
	lea	res_envoi+1(a5),a0
	move.w	pos_x(a5),d0
	add.b	#'0',d0
	move.b	d0,(a0)+
	move.w	pos_y(a5),d0
	add.b	#'0',d0
	move.b	d0,(a0)+
	clr.b	(a0)
	moveq	#'T',d0
	bsr	res_dit
	moveq	#DELAI_REPONSE,d2	; le serveur garde ce tir tant que l'autre joueur regarde le précédent
.vite	bsr	attend_trame
	tst.w	res_nb(a5)
	bne.s	.repond
	dbra	d2,.vite
	move.w	#T_REGARDE,d0
	bsr	affiche_texte
.repond
	moveq	#'T',d0
	bsr	res_attends
	move.b	#1,TIRS(a2)
	moveq	#TIR_EAU,d0
	cmp.b	#'0',res_msg+3(a5)
	beq.s	.fin
	move.b	#2,TIRS(a2)
	subq.b	#1,TOTAL(a3)
; Bateau encore inconnu : avec le numéro 6, montre_camp lit TOTAL à la place
; de BAT_RESTE. TOTAL n'est pas nul tant qu'un bateau reste.
	move.b	#NB_BATEAUX+1,FLOTTE(a2)
	moveq	#TIR_TOUCHE,d0
	cmp.b	#'2',res_msg+3(a5)
	bne.s	.fin
	move.w	pos_x(a5),-(sp)
	move.w	pos_y(a5),-(sp)
	lea	res_msg+4(a5),a2
	moveq	#$0f,d0
	and.b	(a2)+,d0
	move.w	d0,num(a5)
	move.w	d0,tir_num(a5)
	add.w	d0,a3
	clr.b	BAT_RESTE(a3)
	bsr	res_pose
	move.w	(sp)+,pos_y(a5)
	move.w	(sp)+,pos_x(a5)
	moveq	#TIR_COULE,d0
.fin	movem.l	(sp)+,d2/a2-a3
	rts

; Choisit la case du tir adverse, dans pos_x et pos_y.
choisit_adverse:
	tst.w	res_etat(a5)
	beq	ia_choisit
	moveq	#'O',d0
	bsr.s	res_attends
	moveq	#$0f,d0
	and.b	res_msg+1(a5),d0
	move.w	d0,pos_x(a5)
	moveq	#$0f,d0
	and.b	res_msg+2(a5),d0
	move.w	d0,pos_y(a5)
	rts

; Le dernier tir reçu est montré : l'adversaire peut tirer de nouveau.
confirme_tir:
	tst.w	res_etat(a5)
	beq.s	.fin
	tst.w	res_confirme(a5)
	beq.s	.fin
	clr.b	res_envoi+1(a5)
	moveq	#'S',d0
	bra	res_dit
.fin	rts

; Remplace le texte d0, qui parle de l'ordinateur, par celui qui parle de l'adversaire.
texte_adverse:
	tst.w	res_etat(a5)
	beq.s	.fin
	add.w	#T_R_EAU-T_EAU,d0
.fin	rts

; ---------------------------------------------
; Attente et fin de liaison
; ---------------------------------------------

; Attend un message de type d0. Ignore les autres, sauf une erreur.
res_attends:
	move.w	d0,res_type(a5)
.trame	bsr	attend_trame
.message
	bsr	res_prend
	tst.w	d0
	beq.s	.rien
	move.b	res_msg(a5),d0
	cmp.b	res_type+1(a5),d0
	beq.s	.fin
	cmp.b	#'E',d0
	bne.s	.message
	moveq	#RAISON_CODE,d0
	cmp.b	#'3',res_msg+1(a5)
	beq.s	res_abandonne
	moveq	#RAISON_PLEIN,d0
	cmp.b	#'7',res_msg+1(a5)
	beq.s	res_abandonne
	moveq	#RAISON_REFUS,d0
	bra.s	res_abandonne
.rien	bsr.s	res_verifie
	bsr.s	res_stop
	bra.s	.trame
.fin	rts

; Quitte la partie si la touche ESC est frappée. Oublie les autres.
res_stop:
	tst.w	nb_touches(a5)
	beq.s	.fin
	bsr	prend_touche
	cmp.b	#$45,d1
	bne.s	res_stop
	bra.s	res_quitte
.fin	rts

; Quitte la partie si l'adversaire est parti ou si la liaison est coupée.
res_verifie:
	moveq	#RAISON_PARTI,d0
	tst.w	res_parti(a5)
	bne.s	res_abandonne
	moveq	#RAISON_PERDU,d0
	tst.w	res_perdu(a5)
	bne.s	res_abandonne
	rts

res_quitte:
	moveq	#RAISON_AUCUNE,d0

; Raccroche et revient au menu réseau, quel que soit l'appelant.
res_abandonne:
	move.l	res_pile(a5),sp
	move.w	d0,res_raison(a5)
	clr.w	fin_vue(a5)
	bsr	viseur_cache
	bsr	modem_ferme
	bra	res_menu

; Appelée par attend_action pendant une partie en réseau.
attend_reseau:
	tst.w	res_fini(a5)
	beq.s	res_verifie
	moveq	#2,d0			; écran de fin : informe sans quitter
	tst.w	res_parti(a5)
	bne.s	.info
	tst.w	res_perdu(a5)
	bne.s	.info
	moveq	#1,d0
	tst.w	res_encore(a5)
	beq.s	.fin
.info	cmp.w	res_info(a5),d0
	beq.s	.fin
	move.w	d0,res_info(a5)
	movem.l	d2-d3/a2,-(sp)
	bsr.s	.zone
	bsr	efface_zone
	bsr.s	texte_fin
	bsr.s	.zone
	bsr	montre_zone
	movem.l	(sp)+,d2-d3/a2
.fin	rts
.zone	moveq	#0,d0
	move.w	#238,d1
	moveq	#PLAN/2,d2
	moveq	#11,d3
	rts

; Écrit le bas de l'écran de fin. Change a2.
texte_fin:
	move.w	#T_FIN,d0
	tst.w	res_etat(a5)
	beq.s	.ecrit
	tst.w	res_info(a5)
	beq.s	.ecrit
	move.w	#T_ENCORE,d0
	cmp.w	#1,res_info(a5)
	beq.s	.ecrit
	move.w	#T_PARTI,d0
.ecrit	bsr	texte_adresse
	lea	style_cyan,a2
	move.w	#160,d0
	move.w	#239,d1
	bra	texte_centre

	section	donnees,data
raison_textes:
	dc.w	T_MENU_BAS,T_PARTI_MENU,T_PERDUE,T_CODE_FAUX,T_PLEIN,T_REFUS,T_ECHEC,T_MODEM
menu_reseau:
	dc.w	RES_MENU_Y,RES_MENU_PAS
	dc.l	titre_logo
	dc.w	T_HASARD,T_CREER,T_REJOINDRE,T_NOM,T_SERVEUR,T_RETOUR
champ_code:	dc.w	res_code,CODE_MAX,15,RES_MENU_Y+2*RES_MENU_PAS+2,CODE_MAX+1
champ_nom:	dc.w	res_nom,NOM_MAX,7,RES_MENU_Y+3*RES_MENU_PAS+2,NOM_MAX+1
champ_adresse:	dc.w	res_adresse,ADRESSE_MAX,7,RES_MENU_Y+4*RES_MENU_PAS+2,24
res_types:	dc.b	"ACJ"
rangee_chiffres:	dc.b	"1234567890"
curseur:	dc.b	"_",0
	even
	section	code,code

	include	"serveur.asm"
