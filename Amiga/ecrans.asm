; =============================================
; Écran titre, choix de la langue, aide et écran de fin
; =============================================

NB_MENU_TITRE	equ	7
NB_REGLAGES	equ	4
MENU_Y		equ	166		; menus de l'écran titre
MENU_PAS	equ	12
MENU_TITRE_Y	equ	163
MENU_PAS_TITRE	equ	10
FENETRE_Y	equ	68		; fenêtre des réglages pendant la bataille
FENETRE_H	equ	86
MENU_X		equ	56

; Prépare le décor du titre, sans le montrer.
decor_du_titre:
	movem.l	a2-a3,-(sp)
	move.w	#1,au_titre(a5)
	clr.w	feu_actif(a5)
	lea	decor_titre,a0
	lea	palette_titre,a1
	lea	ciel,a2
	lea	chrome,a3
	moveq	#1,d0
	bsr	ecran_prepare
	movem.l	(sp)+,a2-a3
	bra	musique_lance

; ---------------------------------------------
; Écran titre. Rend d0 = 0 pour jouer, 1 pour quitter, 2 pour le réseau.
; ---------------------------------------------
ecran_titre:
	bsr	decor_du_titre
	move.w	langue(a5),d0
	bsr	logo
	bsr	ecran_montre
	move.w	#T_TITRE_BAS,d0
	bsr	affiche_texte
	moveq	#1,d0			; contre l'ordinateur
	moveq	#NB_MENU_TITRE,d1
	lea	menu_titre,a0
	bsr	menu_choisit
titre_choisi:				; 0 = aide, 1 = ordinateur, 2 = réseau, 3 = langue, 4 = réglages, 5 = records, 6 ou -1 = quitter
	cmp.w	#1,d0
	beq.s	.joue
	cmp.w	#2,d0
	beq.s	.reseau
	cmp.w	#3,d0
	beq.s	.langue
	cmp.w	#FONCTION_REGLAGES,d0
	beq.s	.reglages
	cmp.w	#FONCTION_RECORDS,d0
	beq.s	.records
	tst.w	d0
	bne.s	.quitte
	bsr	ecran_aide
	tst.w	d0
	bne.s	titre_choisi		; F2 à F6 depuis l'aide
	bra.s	ecran_titre
.reglages
	bsr	ecran_reglages
	bra.s	ecran_titre
.records
	bsr	ecran_records
	bra.s	ecran_titre
.langue	bsr.s	ecran_langue
	bra.s	ecran_titre
.quitte	moveq	#1,d0
	rts
.reseau	bsr	son_coupe
	moveq	#2,d0
	rts
.joue	bsr	son_coupe
	clr.w	au_titre(a5)
	moveq	#0,d0
	rts

; ---------------------------------------------
; Choix de la langue. ESC garde la langue en cours.
; ---------------------------------------------
ecran_langue:
	bsr	decor_du_titre
	bsr	ecran_montre
	move.w	#T_LANGUE_TITRE,d0
	bsr	affiche_texte
	move.w	langue(a5),d0
	moveq	#NB_LANGUES,d1
	lea	menu_langue,a0
	bsr	menu_choisit
	tst.w	d0
	bmi.s	.garde
	move.w	d0,langue(a5)
.garde

; Prépare la table des textes de la langue en cours.
change_langue:
	move.w	langue(a5),d0
	lsl.w	#2,d0
	lea	langues,a0
	move.l	0(a0,d0.w),texte_table(a5)
	rts

; ---------------------------------------------
; Réglages, depuis le titre.
; ---------------------------------------------
ecran_reglages:
	bsr	decor_du_titre
	move.w	langue(a5),d0
	bsr	logo
	bsr	ecran_montre
	move.w	#T_REGLAGES,d0
	bsr	affiche_texte
	move.w	#MENU_Y,d0

; Menu des réglages, première entrée à la ligne d0. Rend la main avec RETOUR ou ESC.
choisit_reglages:
	movem.l	d2/a2,-(sp)
	move.w	d0,menu_reglages
	moveq	#0,d2
.montre	lea	menu_reglages+8,a1
	lea	reglages(a5),a0
	lea	textes_reglages,a2
	moveq	#NB_REGLAGES-1,d1
.texte	move.w	(a2)+,d0
	tst.w	(a0)+
	beq.s	.actif
	move.w	(a2),d0
.actif	addq.l	#2,a2
	move.w	d0,(a1)+
	dbra	d1,.texte
	move.w	d2,d0
	moveq	#NB_REGLAGES+1,d1
	lea	menu_reglages,a0
	bsr	menu_choisit
	move.w	d0,d2
	bmi.s	.fin
	cmp.w	#NB_REGLAGES,d0
	beq.s	.fin
	add.w	d0,d0
	lea	reglages(a5),a0
	add.w	d0,a0
	eor.w	#1,(a0)
	tst.w	d2
	beq.s	.musique
	cmp.w	#1,d2
	bne.s	.montre
	cmp.w	#1,au_titre(a5)		; effets : au titre, seule la musique joue
	beq.s	.montre
	bsr	son_coupe
	bra.s	.montre
.musique
	cmp.w	#1,au_titre(a5)		; pendant la bataille, il n'y a pas de musique
	bne.s	.montre
	tst.w	sans_musique(a5)
	bne.s	.silence
	bsr	musique_lance
	bra.s	.montre
.silence
	bsr	son_coupe
	bra.s	.montre
.fin	movem.l	(sp)+,d2/a2
	rts

; ---------------------------------------------
; Réglages pendant la bataille : une fenêtre devant le plateau, puis le jeu reprend.
; ---------------------------------------------
fenetre_reglages:
	movem.l	d2-d3/a2,-(sp)
	move.w	viseur_actif(a5),-(sp)
	move.w	souris_mode(a5),-(sp)
	move.w	#2,au_titre(a5)		; ESC ferme la fenêtre
	bsr	viseur_cache
	bsr	attend_blit
	lea	fond+FENETRE_Y*RANGEE,a0
	lea	sauve_fond,a1
	bsr	copie_fenetre
	lea	travail+FENETRE_Y*RANGEE,a0
	lea	sauve_travail,a1
	bsr	copie_fenetre
	lea	fond+FENETRE_Y*RANGEE,a0	; panneau : bord clair, bord sombre
	moveq	#30,d0
	moveq	#1,d1
	bsr	remplit_lignes
	moveq	#29,d0
	moveq	#1,d1
	bsr	remplit_lignes
	moveq	#31,d0
	moveq	#FENETRE_H-4,d1
	bsr	remplit_lignes
	moveq	#15,d0
	moveq	#2,d1
	bsr	remplit_lignes
	move.l	#fond,cible(a5)
	move.w	#T_REGLAGES,d0
	bsr	texte_adresse
	lea	style_menu,a2
	move.w	#160,d0
	moveq	#FENETRE_Y+6,d1
	bsr	texte_centre
	move.l	#travail,cible(a5)
	bsr	zone_fenetre
	bsr	efface_zone
	bsr	zone_fenetre
	bsr	montre_zone
	moveq	#FENETRE_Y+20,d0
	bsr	choisit_reglages
	bsr	attend_blit
	lea	sauve_fond,a0
	lea	fond+FENETRE_Y*RANGEE,a1
	bsr	copie_fenetre
	lea	sauve_travail,a0
	lea	travail+FENETRE_Y*RANGEE,a1
	bsr	copie_fenetre
	bsr	zone_fenetre
	bsr	montre_zone
	clr.w	au_titre(a5)
	move.w	(sp)+,d0
	bsr	fixe_souris
	move.w	(sp)+,viseur_actif(a5)
	bsr	oublie_saisie
	movem.l	(sp)+,d2-d3/a2
	rts

zone_fenetre:
	moveq	#0,d0
	moveq	#FENETRE_Y,d1
	moveq	#PLAN/2,d2
	moveq	#FENETRE_H,d3
	rts

copie_fenetre:
	move.w	#FENETRE_H*RANGEE/4-1,d0
.copie	move.l	(a0)+,(a1)+
	dbra	d0,.copie
	rts

; Remplit d1 lignes entières avec la couleur d0. Avance a0.
remplit_lignes:
	movem.l	d2-d5,-(sp)
	subq.w	#1,d1
.ligne	move.w	d0,d2
	moveq	#4,d3
.plan	moveq	#0,d4
	lsr.w	#1,d2
	bcc.s	.vide
	moveq	#-1,d4
.vide	moveq	#PLAN/4-1,d5
.mot	move.l	d4,(a0)+
	dbra	d5,.mot
	dbra	d3,.plan
	dbra	d1,.ligne
	movem.l	(sp)+,d2-d5
	rts

; Le grand titre suit la langue choisie dans le menu.
langue_logo:
	movem.l	d2-d3,-(sp)
	moveq	#0,d0
	moveq	#LOGO_Y,d1
	moveq	#PLAN/2,d2
	moveq	#76,d3
	movem.l	d0-d3,-(sp)
	bsr	efface_zone
	move.w	menu_choix(a5),d0
	bsr	logo
	movem.l	(sp)+,d0-d3
	bsr	montre_zone
	movem.l	(sp)+,d2-d3
	rts
titre_logo:
	rts

; ---------------------------------------------
; Fait choisir une entrée. d0 = choix de départ, d1 = nombre d'entrées,
; a0 = ligne, pas, numéros des textes, puis routine à chaque changement.
; Rend le choix dans d0, ou -1 pour ESC.
; ---------------------------------------------
menu_choisit:
	movem.l	d2-d4/a2-a3,-(sp)
	move.w	d0,menu_choix(a5)
	move.w	d1,menu_nb(a5)
	move.w	(a0)+,menu_y(a5)
	move.w	(a0)+,menu_pas(a5)
	move.l	(a0)+,menu_dessin(a5)
	move.l	a0,a3			; textes
	moveq	#SOURIS_MENU,d0
	bsr	fixe_souris
	bsr	oublie_saisie
.montre	move.l	menu_dessin(a5),a0
	jsr	(a0)
	bsr	.zone
	bsr	efface_zone
	moveq	#0,d4
.entree	move.w	d4,d1
	mulu	menu_pas(a5),d1
	add.w	menu_y(a5),d1
	addq.w	#2,d1
	lea	style_menu,a2
	cmp.w	menu_choix(a5),d4
	bne.s	.texte
	lea	style_or,a2
	lea	fleche,a0
	move.w	#MENU_X-16,d0
	move.w	d1,-(sp)
	bsr	texte
	move.w	(sp)+,d1
	lea	style_menu,a2		; seule la flèche est en or
.texte	move.w	d4,d0
	add.w	d0,d0
	move.w	0(a3,d0.w),d0
	bsr	texte_adresse
	move.w	#MENU_X,d0
	bsr	texte
	addq.w	#1,d4
	cmp.w	menu_nb(a5),d4
	bne.s	.entree
	move.l	menu_apres(a5),d0
	beq.s	.pret
	move.l	d0,a0
	jsr	(a0)
.pret	bsr	.zone
	bsr	montre_zone
.attend	bsr	attend_action
	move.w	menu_choix(a5),d1
	cmp.w	#ACT_VALIDE,d0
	beq.s	.choisi
	cmp.w	#ACT_QUITTE,d0
	beq.s	.quitte
	cmp.w	#ACT_FONCTION,d0
	beq.s	.fonction
	cmp.w	#ACT_ENTREE,d0
	beq.s	.souris
	cmp.w	#ACT_BAS,d0
	beq.s	.bas
	cmp.w	#ACT_HAUT,d0
	bne.s	.attend
	subq.w	#1,d1
	bmi.s	.attend
	bra.s	.change
.bas	addq.w	#1,d1
	cmp.w	menu_nb(a5),d1
	bcc.s	.attend
	bra.s	.change
.souris	move.w	valeur(a5),d1
	cmp.w	menu_choix(a5),d1
	beq.s	.attend
.change	move.w	d1,menu_choix(a5)
	bra	.montre
.fonction
	cmp.w	#T_F1,(a3)		; seulement au titre
	bne.s	.attend
	move.w	valeur(a5),d1
	bra.s	.choisi
.quitte	moveq	#-1,d1
.choisi	move.w	d1,d0
	movem.l	(sp)+,d2-d4/a2-a3
	rts
.zone	moveq	#0,d0
	move.w	menu_y(a5),d1
	moveq	#PLAN/2,d2
	move.w	menu_nb(a5),d3
	mulu	menu_pas(a5),d3
	rts

; ---------------------------------------------
; Page d'aide. Rend 0 pour revenir au titre, ou le choix d'une touche F2 à F6.
; ---------------------------------------------
ecran_aide:
	movem.l	a2-a3,-(sp)
	move.w	#2,au_titre(a5)
	lea	decor_aide,a0
	lea	palette_jeu,a1
	lea	abysse,a2
	lea	gris,a3
	moveq	#0,d0
	bsr	ecran_prepare
	lea	textes_aide,a0
	bsr	ecrit_textes
	bsr	ecran_montre
	move.w	#T_AIDE_BAS,d0
	bsr	affiche_texte
	moveq	#SOURIS_LIBRE,d0
	bsr	fixe_souris
	bsr	oublie_saisie
.attend	bsr	attend_action
	cmp.w	#ACT_FONCTION,d0
	beq.s	.fonction
	cmp.w	#ACT_VALIDE,d0
	beq.s	.fin
	cmp.w	#ACT_QUITTE,d0
	beq.s	.fin
	cmp.w	#ACT_TOURNE,d0
	bne.s	.attend
.fin	moveq	#0,d0
	bra.s	.rend
.fonction
	move.w	valeur(a5),d0
.rend	movem.l	(sp)+,a2-a3
	rts

; ---------------------------------------------
; Écran de fin. d0 = camp du perdant.
; Montre la flotte de l'ordinateur, puis l'autre à chaque changement de vue.
; ---------------------------------------------
ecran_fin:
	movem.l	d2-d4/a2,-(sp)
	move.w	d0,d2
	move.w	#1,fin_vue(a5)
	bsr	choisit_camp		; compte les tirs reçus
	lea	TIRS(a0),a0
	moveq	#99,d0
	moveq	#0,d3
.case	tst.b	(a0)+
	beq.s	.vide
	addq.w	#1,d3
.vide	dbra	d0,.case

	move.w	#T_PERDU,d0
	move.w	#SON_PERDU,d1
	tst.w	d2
	beq.s	.texte
	move.w	#T_GAGNE,d0
	move.w	#SON_GAGNE,d1
.texte	bsr	texte_adresse
	lea	tampon(a5),a1
.copie	move.b	(a0)+,(a1)+
	bne.s	.copie
	subq.l	#1,a1
	bsr	ecrit_nombre
	move.w	d1,d0
	bsr	joue_son
	moveq	#0,d0			; résultat dans la barre du haut
	moveq	#0,d1
	moveq	#PLAN/2,d2
	moveq	#13,d3
	bsr	efface_fin
	lea	style_menu,a2
	lea	tampon(a5),a0
	move.w	#160,d0
	moveq	#3,d1
	bsr	texte_centre
	moveq	#0,d0
	moveq	#0,d1
	bsr	montre_zone

	moveq	#SOURIS_LIBRE,d0
	bsr	fixe_souris
	moveq	#CAMP_ORDI,d4
.montre	move.w	d4,d0
	moveq	#1,d1
	bsr	montre_camp
	bsr	msg_efface
	move.w	#T_VUE_JOUEUR,d0
	tst.w	d4
	beq.s	.nom
	move.w	#T_VUE_ORDI,d0
	bsr	texte_adverse
.nom	bsr	texte_adresse
	lea	style_blanc,a2
	move.w	#160,d0
	move.w	#228,d1
	bsr	texte_centre
	bsr	texte_fin
	bsr	msg_montre
	bsr	oublie_saisie
.attend	bsr	attend_action
	cmp.w	#ACT_VALIDE,d0
	beq.s	.fin
	bsr	action_vue
	beq.s	.attend
	eor.w	#1,d4
	bra.s	.montre
.fin	clr.w	fin_vue(a5)
	movem.l	(sp)+,d2-d4/a2
	rts

; La barre du haut porte le titre du jeu : reprend sa partie unie.
efface_fin:
	movem.l	d0-d1/a2,-(sp)
	bsr	efface_zone
	bsr	attend_blit
	lea	travail+RANGEE*3,a0	; lignes 3 à 11 : copie la ligne 2
	lea	travail+RANGEE*2,a1
	move.w	#9*RANGEE/4-1,d0
.copie	move.l	(a1)+,(a0)+
	dbra	d0,.copie
	movem.l	(sp)+,d0-d1/a2
	rts

; Écrit d3 (17 à 100) et un 0 en a1.
ecrit_nombre:
	move.l	d3,d0
	divu	#100,d0
	beq.s	.dizaines
	move.b	#'1',(a1)+
.dizaines
	clr.w	d0
	swap	d0
	divu	#10,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	swap	d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	clr.b	(a1)
	rts

	section	donnees,data
menu_titre:
	dc.w	MENU_TITRE_Y,MENU_PAS_TITRE
	dc.l	titre_logo
	dc.w	T_F1,T_F3,T_F5,T_F7,T_MENU_REGLAGES,T_F2,T_QUITTER	; T_F2 à T_F7 : noms des touches du C64
menu_langue:
	dc.w	MENU_Y,MENU_PAS
	dc.l	langue_logo
	dc.w	T_LANGUE_0,T_LANGUE_1,T_LANGUE_2,T_LANGUE_3,T_LANGUE_4
menu_reglages:				; ligne et textes écrits par choisit_reglages
	dc.w	0,MENU_PAS
	dc.l	titre_logo
	ds.w	NB_REGLAGES
	dc.w	T_RETOUR
textes_reglages:			; actif, coupé
	dc.w	T_MUSIQUE_OUI,T_MUSIQUE_NON,T_EFFETS_OUI,T_EFFETS_NON
	dc.w	T_MER_OUI,T_MER_NON,T_TIRS_OUI,T_TIRS_NON
fleche:	dc.b	">",0
	even
AX	equ	10
BX	equ	160
textes_aide:
	dc.w	AX,8
	dc.l	style_menu
	dc.w	T_AIDE_CLAVIER,AX,19
	dc.l	style_cyan
	dc.w	T_AIDE_CURSEURS,BX,19
	dc.l	style_blanc
	dc.w	T_AIDE_DEPLACE,AX,29
	dc.l	style_cyan
	dc.w	T_AIDE_CASE,BX,29
	dc.l	style_blanc
	dc.w	T_AIDE_CHOISIT,AX,39
	dc.l	style_cyan
	dc.w	T_AIDE_SHIFT,BX,39
	dc.l	style_blanc
	dc.w	T_AIDE_LIGNES,AX,49
	dc.l	style_cyan
	dc.w	T_AIDE_RETURN,BX,49
	dc.l	style_blanc
	dc.w	T_AIDE_TIRE,AX,59
	dc.l	style_cyan
	dc.w	T_AIDE_ESPACE,BX,59
	dc.l	style_blanc
	dc.w	T_AIDE_TOURNE,AX,69
	dc.l	style_cyan
	dc.w	T_AIDE_R,BX,69
	dc.l	style_blanc
	dc.w	T_AIDE_HASARD,AX,79
	dc.l	style_cyan
	dc.w	T_AIDE_STOP,BX,79
	dc.l	style_blanc
	dc.w	T_AIDE_QUITTE,AX,95
	dc.l	style_menu
	dc.w	T_AIDE_SOURIS,AX,106
	dc.l	style_cyan
	dc.w	T_AIDE_GAUCHE,BX,106
	dc.l	style_blanc
	dc.w	T_AIDE_TIRE,AX,116
	dc.l	style_cyan
	dc.w	T_AIDE_DROIT,BX,116
	dc.l	style_blanc
	dc.w	T_AIDE_TOURNE,AX,132
	dc.l	style_menu
	dc.w	T_AIDE_JOYSTICK,AX,143
	dc.l	style_cyan
	dc.w	T_AIDE_DIRECTION,BX,143
	dc.l	style_blanc
	dc.w	T_AIDE_DEPLACE,AX,153
	dc.l	style_cyan
	dc.w	T_AIDE_FEU,BX,153
	dc.l	style_blanc
	dc.w	T_AIDE_TIRE,AX,163
	dc.l	style_cyan
	dc.w	T_AIDE_FEU_DIR,BX,163
	dc.l	style_blanc
	dc.w	T_AIDE_TOURNE,AX,179
	dc.l	style_menu
	dc.w	T_AIDE_REGLES,AX,190
	dc.l	style_blanc
	dc.w	T_AIDE_REGLE_1,AX,200
	dc.l	style_blanc
	dc.w	T_AIDE_REGLE_2,AX,210
	dc.l	style_bleu
	dc.w	T_AIDE_F,-1
	section	code,code
