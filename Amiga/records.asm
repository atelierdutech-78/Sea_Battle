; =============================================
; Records : tableau des 48 dernières parties, sauvegarde sur disquette ou disque dur
;
; rec_image contient l'image exacte du fichier.
; Le format est le même sur C64 et sur PC (voir pc/src/records.rs) :
;   0-3 "BNR1"   4-5 parties jouées depuis le début
;   6 nombre de parties   7 somme des octets 4 à 6 et des parties
; puis 16 octets par partie, voir P_...
; =============================================

REC_MAX		equ	48
REC_ENTETE	equ	8
P_TAILLE	equ	16
TAILLE_REC	equ	REC_ENTETE+REC_MAX*P_TAILLE
REC_TOTAL	equ	4
REC_NB		equ	6
REC_SOMME	equ	7
P_NOM		equ	0		; 8 caractères, complétés par des 0
P_GAGNE		equ	8
P_TIRS		equ	9
P_MIN		equ	10
P_SEC		equ	11
P_RESEAU	equ	12		; 1 = en réseau, 0 = contre l'ordinateur
REC_PAR_PAGE	equ	12
REC_LIGNE	equ	9		; hauteur d'une ligne
REC_Y		equ	53		; première partie
REC_TOTAUX_Y	equ	170
REC_BAS_Y	equ	188
REC_CHARGE_X	equ	112
REC_PAGE_X	equ	224
DISQUE_DUR	equ	2

; dos
Open		equ	-30
Close		equ	-36
Read		equ	-42
Write		equ	-48
Lock		equ	-84
UnLock		equ	-90
IoErr		equ	-132
DeviceProc	equ	-174
Delay		equ	-198
PutMsg		equ	-366		; exec
PR_MSGPORT	equ	$5c
PR_WINDOWPTR	equ	184
ACTION_FLUSH	equ	27
ERREUR_ABSENT	equ	205		; ERROR_OBJECT_NOT_FOUND

; Retient l'heure du début de la bataille.
records_commence:
	move.l	horloge(a5),rec_debut(a5)
	rts

; ---------------------------------------------
; Ajoute la partie finie. d0 = camp du perdant. Conserve d0.
; ---------------------------------------------
records_ajoute:
	movem.l	d0/d2/a3,-(sp)
	move.w	d0,d2
	bsr	rec_place
	tst.w	res_etat(a5)
	beq.s	.ordinateur
	lea	res_adverse(a5),a0
	move.l	a3,a1
	moveq	#NOM_MAX-1,d1
.nom	move.b	(a0)+,d0
	beq.s	.nomme
	move.b	d0,(a1)+
	dbra	d1,.nom
.nomme	move.b	#1,P_RESEAU(a3)
.ordinateur
	cmp.w	#CAMP_ORDI,d2
	bne.s	.perdue
	move.b	#1,P_GAGNE(a3)
.perdue	lea	camp_ordi+TIRS(a5),a0	; tirs du joueur
	moveq	#99,d0
	moveq	#0,d1
.case	tst.b	(a0)+
	beq.s	.vide
	addq.w	#1,d1
.vide	dbra	d0,.case
	move.b	d1,P_TIRS(a3)
	move.l	horloge(a5),d0
	sub.l	rec_debut(a5),d0
	cmp.l	#5999*50,d0		; 99:59 au plus
	bls.s	.duree
	move.l	#5999*50,d0
.duree	divu	#50,d0
	and.l	#$ffff,d0
	divu	#60,d0
	move.b	d0,P_MIN(a3)
	swap	d0
	move.b	d0,P_SEC(a3)
	cmp.w	#REC_MAX,rec_neuves(a5)
	beq.s	.fin
	addq.w	#1,rec_neuves(a5)
.fin	movem.l	(sp)+,d0/d2/a3
	rts

; Ajoute une partie vide à la fin, et rend son adresse dans a3. La plus ancienne s'en va si le tableau est plein.
rec_place:
	lea	rec_image,a1
	cmp.b	#REC_MAX,REC_NB(a1)
	bne.s	.libre
	lea	REC_ENTETE(a1),a0
	lea	REC_ENTETE+P_TAILLE(a1),a3
	move.w	#(REC_MAX-1)*P_TAILLE/4-1,d0
.decale	move.l	(a3)+,(a0)+
	dbra	d0,.decale
	subq.b	#1,REC_NB(a1)
.libre	moveq	#0,d0
	move.b	REC_NB(a1),d0
	lsl.w	#4,d0
	lea	REC_ENTETE(a1,d0.w),a3
	clr.l	(a3)
	clr.l	4(a3)
	clr.l	8(a3)
	clr.l	12(a3)
	addq.b	#1,REC_NB(a1)
	addq.w	#1,REC_TOTAL(a1)
	rts

; ---------------------------------------------
; Page des records, depuis le titre.
; ---------------------------------------------
ecran_records:
	movem.l	d2-d4/a2-a3,-(sp)
	move.w	#T_REC_BAS,d3		; message à montrer
.ouvre	bsr	res_page
	bsr	ecran_montre
	bsr	rec_derniere		; les parties les plus récentes
	move.w	d0,rec_page(a5)
.montre	bsr	rec_dessine
	move.w	d3,d0
	bsr	affiche_texte
	move.w	#T_REC_BAS,d3
	moveq	#SOURIS_LIBRE,d0
	bsr	fixe_souris
	bsr	oublie_saisie
.attend	bsr	attend_trame
	ifd	TEST
	bsr	essai_saisie
	endc
	tst.w	nb_touches(a5)
	bne.s	.touche
	tst.w	clic_gauche(a5)
	bne.s	.clic
	tst.w	clic_droit(a5)
	bne	.fin
	bsr	lit_joystick
.action	cmp.w	#ACT_VALIDE,d0
	beq	.fin
	cmp.w	#ACT_HAUT,d0
	beq.s	.haut
	cmp.w	#ACT_BAS,d0
	bne.s	.attend
	bsr	rec_derniere
	cmp.w	rec_page(a5),d0
	beq.s	.attend
	addq.w	#1,rec_page(a5)
	bra.s	.montre
.haut	tst.w	rec_page(a5)
	beq.s	.attend
	subq.w	#1,rec_page(a5)
	bra.s	.montre

.clic	clr.w	clic_gauche(a5)
	move.w	souris_y(a5),d0
	sub.w	#REC_BAS_Y-4,d0
	bcs	.fin			; ailleurs : retour, comme dans l'aide
	cmp.w	#16,d0
	bcc	.fin
	cmp.w	#REC_CHARGE_X,souris_x(a5)
	bcs.s	.sauve
	cmp.w	#REC_PAGE_X,souris_x(a5)
	bcs.s	.charge
	tst.w	rec_page(a5)		; PAGE : la page d'avant, puis la dernière
	bne.s	.haut
	bsr	rec_derniere
	move.w	d0,rec_page(a5)
	bra	.montre

.touche	bsr	prend_touche
	and.w	#$7f,d1			; avec ou sans SHIFT
	lea	rec_touches,a0
.cherche
	move.b	(a0)+,d0
	bmi.s	.lettre
	cmp.b	d0,d1
	beq.s	.trouvee
	addq.l	#1,a0
	bra.s	.cherche
.trouvee
	moveq	#0,d0
	move.b	(a0),d0
	bra	.action
.lettre	cmp.w	#64,d1
	bcc	.attend
	lea	touches(a5),a0
	move.b	0(a0,d1.w),d1
	cmp.b	#'S',d1
	beq.s	.sauve
	cmp.b	#'C',d1
	beq.s	.charge
	cmp.b	#'L',d1
	bne	.attend
.charge	moveq	#1,d0
	bra.s	.disque
.sauve	moveq	#0,d0
	tst.b	rec_image+REC_NB	; rien à sauver
	bne.s	.disque
	move.w	#T_REC_VIDE,d3
	move.w	#SON_REFUS,d0
	bsr	joue_son
	bra	.montre
.disque	bsr	rec_disque
	move.w	d0,d3
	bra	.ouvre
.fin	bsr	oublie_saisie
	movem.l	(sp)+,d2-d4/a2-a3
	rts

; Rend dans d0 le numéro de la dernière page.
rec_derniere:
	moveq	#0,d0
	move.b	rec_image+REC_NB,d0
	beq.s	.fin
	subq.w	#1,d0
	divu	#REC_PAR_PAGE,d0
.fin	rts

rec_zone:
	moveq	#0,d0
	moveq	#14,d1
	moveq	#PLAN/2,d2
	move.w	#REC_BAS_Y-2,d3
	rts

rec_dessine:
	movem.l	d2-d5/a2-a3,-(sp)
	bsr.s	rec_zone
	bsr	efface_zone
	lea	textes_records,a0
	bsr	ecrit_textes
	lea	tampon(a5),a1		; PAGE 1/1
	move.w	#T_REC_PAGE,d0
	bsr	texte_adresse
	bsr	copie_texte
	move.b	#' ',(a1)+
	move.w	rec_page(a5),d0
	add.b	#'1',d0
	move.b	d0,(a1)+
	move.b	#'/',(a1)+
	bsr.s	rec_derniere
	add.b	#'1',d0
	move.b	d0,(a1)+
	clr.b	(a1)
	lea	tampon(a5),a0
	lea	style_blanc,a2
	move.w	#REC_PAGE_X,d0
	move.w	#REC_BAS_Y,d1
	bsr	texte

	lea	rec_image+REC_ENTETE,a0	; totaux
	moveq	#0,d5
	move.b	rec_image+REC_NB,d5
	moveq	#0,d4			; parties gagnées
	move.w	d5,d1
	bra.s	.compte
.une	add.b	P_GAGNE(a0),d4
	lea	P_TAILLE(a0),a0
.compte	dbra	d1,.une
	lea	tampon(a5),a1
	move.w	d5,d0
	move.w	#T_REC_PARTIES,d2
	bsr	rec_total
	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	move.w	d4,d0
	move.w	#T_REC_GAGNEES,d2
	bsr	rec_total
	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	move.b	#' ',(a1)+
	move.w	d5,d0
	sub.w	d4,d0
	move.w	#T_REC_PERDUES,d2
	bsr	rec_total
	lea	tampon(a5),a0
	lea	style_cyan,a2
	moveq	#8,d0
	move.w	#REC_TOTAUX_Y,d1
	bsr	texte

	tst.w	d5
	bne.s	.liste
	move.w	#T_REC_VIDE,d0
	bsr	texte_adresse
	lea	style_blanc,a2
	move.w	#160,d0
	moveq	#98,d1
	bsr	texte_centre
	bra.s	.fin
.liste	move.w	rec_page(a5),d4
	mulu	#REC_PAR_PAGE,d4	; première partie de la page
	move.w	d4,d0
	lsl.w	#4,d0
	lea	rec_image+REC_ENTETE,a3
	add.w	d0,a3
	move.w	#REC_Y,d3
	moveq	#REC_PAR_PAGE-1,d2
.partie	cmp.w	d5,d4
	bcc.s	.fin
	bsr.s	rec_ecrit
	lea	P_TAILLE(a3),a3
	add.w	#REC_LIGNE,d3
	addq.w	#1,d4
	dbra	d2,.partie
.fin	bsr	rec_zone
	bsr	montre_zone
	movem.l	(sp)+,d2-d5/a2-a3
	rts

; Écrit en a1 le nombre d0, un espace et le texte d2.
rec_total:
	moveq	#0,d1
	bsr	rec_nombre
	move.b	#' ',(a1)+
	move.w	d2,d0
	bsr	texte_adresse
	bra	copie_texte

; Écrit la partie a3, de place d4, à la ligne d3.
rec_ecrit:
	moveq	#0,d0			; numéro : total - nombre + place + 1
	move.w	rec_image+REC_TOTAL,d0
	moveq	#0,d1
	move.b	rec_image+REC_NB,d1
	sub.w	d1,d0
	add.w	d4,d0
	addq.w	#1,d0
	divu	#1000,d0
	swap	d0
	bsr	.trois
	lea	style_bleu,a2
	moveq	#3,d0
	bsr	.tampon
	lea	style_blanc,a2
	move.l	a3,a0
	tst.b	P_RESEAU(a3)
	beq.s	.ordinateur
	lea	tampon(a5),a1		; un nom de 8 lettres n'a pas de 0
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	clr.b	(a1)
	lea	tampon(a5),a0
	bra.s	.nom
.ordinateur
	move.w	#T_REC_ORDI,d0
	bsr	texte_adresse
.nom	moveq	#40,d0
	move.w	d3,d1
	bsr	texte
	move.w	#T_REC_GAGNE,d0
	lea	style_menu,a2
	tst.b	P_GAGNE(a3)
	bne.s	.gagnee
	move.w	#T_REC_PERDU,d0
	lea	style_bleu,a2
.gagnee	bsr	texte_adresse
	move.w	#136,d0
	move.w	d3,d1
	bsr	texte
	moveq	#0,d0
	move.b	P_TIRS(a3),d0
	bsr.s	.trois
	lea	style_blanc,a2
	move.w	#224,d0
	bsr.s	.tampon
	lea	tampon(a5),a1
	move.b	P_MIN(a3),d0
	bsr.s	.deux
	move.b	#':',(a1)+
	move.b	P_SEC(a3),d0
	bsr.s	.deux
	clr.b	(a1)
	move.w	#264,d0
.tampon	lea	tampon(a5),a0
	move.w	d3,d1
	bra	texte
.trois	lea	tampon(a5),a1
	moveq	#' ',d1
	bra.s	rec_nombre
.deux	and.l	#$ff,d0
	divu	#10,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	swap	d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	rts

; Écrit d0 (0 à 999) et un 0 en a1. d1 = caractère à la place des zéros de tête, 0 = rien.
; Laisse a1 sur le 0 final.
rec_nombre:
	and.l	#$ffff,d0
	divu	#100,d0
	bsr.s	.chiffre
	clr.w	d0
	swap	d0
	divu	#10,d0
	bsr.s	.chiffre
	swap	d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	clr.b	(a1)
	rts
.chiffre
	tst.w	d0
	beq.s	.zero
	moveq	#'0',d1
	add.b	d0,d1
	move.b	d1,(a1)+
	moveq	#'0',d1
	rts
.zero	tst.b	d1
	beq.s	.rien
	move.b	d1,(a1)+
.rien	rts

; ---------------------------------------------
; Sauve (d0 = 0) ou charge (d0 = 1). Rend dans d0 le message à montrer.
; ---------------------------------------------
rec_disque:
	movem.l	d2-d4/a2-a3,-(sp)
	move.w	d0,d2
	bsr	rec_page_disque
	move.w	#T_CONFIRME,d0
	bsr	affiche_texte
	moveq	#0,d0
	moveq	#4,d1
	lea	menu_disques,a0
	bsr	menu_choisit
	move.w	#T_REC_BAS,d4
	tst.w	d0
	bmi	.fin
	cmp.w	#3,d0
	beq	.fin
	move.w	d0,rec_lecteur(a5)
	cmp.w	#DISQUE_DUR,d0
	beq.s	.pret
	bsr	rec_page_disque
	lea	textes_insere,a0
	bsr	ecrit_textes
	move.w	rec_lecteur(a5),d0
	add.w	d0,d0
	lea	menu_disques+8,a0
	move.w	0(a0,d0.w),d0
	bsr	texte_adresse
	lea	style_cyan,a2
	moveq	#16,d0
	moveq	#116,d1
	bsr	texte
	bsr	rec_zone_montre
	move.w	#T_CONFIRME,d0
	bsr	affiche_texte
	bsr	rec_confirme
	bne	.fin
.pret	moveq	#125,d0			; le système remarque une disquette changée en 2,5 secondes
	bsr	disque_debut
	bsr	rec_ouvre
	tst.w	d2
	bne.s	.charge

	tst.l	d0			; sauver : un fichier est-il déjà là ?
	bne.s	.existe
	cmp.l	#ERREUR_ABSENT,d1
	beq.s	.ecrit
	bra.s	.erreur
.existe	bsr	disque_fin
	move.w	#T_EXISTE,d0
	bsr	affiche_texte
	bsr	rec_confirme
	bne.s	.fin
	moveq	#5,d0
	bsr	disque_debut
.ecrit	bsr	rec_sauve
	tst.w	d0
	beq.s	.erreur
	clr.w	rec_neuves(a5)
	move.w	#T_SAUVES,d4
	bra.s	.rend

.charge	tst.l	d0
	bne.s	.lu
	move.w	#T_ABSENT,d4
	cmp.l	#ERREUR_ABSENT,d1
	beq.s	.echec
	bra.s	.erreur
.lu	move.l	rec_long(a5),d0
	bmi.s	.erreur
	bsr	rec_verifie
	move.w	#T_ABIME,d4
	tst.w	d0
	beq.s	.echec
	bsr	rec_reprend
	move.w	#T_CHARGES,d4
.rend	bsr	disque_fin
	bra.s	.fin
.erreur	move.w	#T_DISQUE_ERREUR,d4
.echec	bsr	disque_fin
	move.w	#SON_REFUS,d0
	bsr	joue_son
.fin	move.w	d4,d0
	movem.l	(sp)+,d2-d4/a2-a3
	rts

; Page vide avec SAUVER ou CHARGER en titre, selon d2.
rec_page_disque:
	bsr	res_page
	move.w	#T_SAUVER_TITRE,d0
	tst.w	d2
	beq.s	.titre
	move.w	#T_CHARGER_TITRE,d0
.titre	bsr	texte_adresse
	lea	style_menu,a2
	move.w	#160,d0
	moveq	#26,d1
	bsr	texte_centre
	bra	ecran_montre

rec_zone_montre:
	movem.l	d2-d3,-(sp)
	bsr	rec_zone
	bsr	montre_zone
	movem.l	(sp)+,d2-d3
	rts

; Attend RETURN, un clic ou le feu. Rend Z = 0 avec ESC.
rec_confirme:
	moveq	#SOURIS_LIBRE,d0
	bsr	fixe_souris
	bsr	oublie_saisie
.attend	bsr	attend_action
	cmp.w	#ACT_VALIDE,d0
	beq.s	.fin
	cmp.w	#ACT_QUITTE,d0
	bne.s	.attend
	moveq	#1,d0
	rts
.fin	moveq	#0,d0
	rts

; ---------------------------------------------
; Le système travaille pendant l'accès au disque : interruptions, multitâche et blitter.
; L'écran du jeu reste montré, sans son. d0 = attente en 50es de seconde.
; ---------------------------------------------
disque_debut:
	movem.l	d2-d3/a2/a6,-(sp)
	move.l	d0,d2
	bsr	son_coupe
	bsr	msg_efface
	bsr	msg_montre
	move.w	#-1,msg_num(a5)
	move.w	#T_PATIENTE,d0
	bsr	affiche_texte
	bsr	attend_blit
	move.w	#$7fff,INTREQ(a6)
	move.w	sauve_adk(a5),d0
	or.w	#$8000,d0
	move.w	d0,ADKCON(a6)
	move.w	#$8010,DMACON(a6)	; disquette
	move.w	sauve_int(a5),d0
	or.w	#$c000,d0
	move.w	d0,INTENA(a6)
	move.l	4.w,a6
	jsr	Permit(a6)
	move.l	base_gfx(a5),a6
	jsr	DisownBlitter(a6)
	move.l	4.w,a6
	sub.l	a1,a1
	jsr	FindTask(a6)
	move.l	d0,a0
	move.l	PR_WINDOWPTR(a0),rec_fenetre(a5)
	move.l	#-1,PR_WINDOWPTR(a0)	; une erreur revient au jeu, sans fenêtre du système
	lea	nom_dos,a1
	moveq	#0,d0
	jsr	OpenLibrary(a6)
	move.l	d0,rec_dos(a5)
	move.l	d0,a6
	move.l	d2,d1
	jsr	Delay(a6)
	bsr	rec_chemin
	movem.l	(sp)+,d2-d3/a2/a6
	rts

; Met dans rec_nom l'adresse du nom complet du fichier. Le disque dur s'appelle DH0:, ou HD0:.
rec_chemin:
	move.w	rec_lecteur(a5),d0
	lsl.w	#4,d0
	lea	rec_noms,a0
	add.w	d0,a0
	move.l	a0,rec_nom(a5)
	cmp.w	#DISQUE_DUR,rec_lecteur(a5)
	bne.s	.fin
	move.l	#nom_dh0,d1
	moveq	#-2,d2			; lecture
	jsr	Lock(a6)
	move.l	d0,d1
	beq.s	.autre
	jmp	UnLock(a6)
.autre	add.l	#P_TAILLE,rec_nom(a5)
.fin	rts

; Reprend la machine quand la disquette est à jour et arrêtée.
disque_fin:
	movem.l	d2/a2-a3/a6,-(sp)
	cmp.w	#DISQUE_DUR,rec_lecteur(a5)
	beq.s	.ferme
	bsr	disque_vide
	move.l	rec_dos(a5),a6
	moveq	#50,d1
	jsr	Delay(a6)
.ferme	move.l	4.w,a6
	sub.l	a1,a1
	jsr	FindTask(a6)
	move.l	d0,a0
	move.l	rec_fenetre(a5),PR_WINDOWPTR(a0)
	move.l	rec_dos(a5),a1
	jsr	CloseLibrary(a6)
	move.w	rec_lecteur(a5),d0
	cmp.w	#DISQUE_DUR,d0
	beq.s	.reprend
	bsr	arrete_moteur
.reprend
	move.l	base_gfx(a5),a6
	jsr	OwnBlitter(a6)
	jsr	WaitBlit(a6)
	move.l	4.w,a6
	jsr	Forbid(a6)
	lea	CUSTOM,a6
	move.w	#$7fff,INTENA(a6)
	bsr	attend_vbl
	move.w	#$7fff,INTREQ(a6)
	move.w	#$001f,DMACON(a6)
	move.w	#$00ff,ADKCON(a6)
	move.w	#$ff00,POTGO(a6)
	move.w	JOY0DAT(a6),souris_brute(a5)
	move.b	CIAA_SDR,clavier_dernier(a5)
	clr.b	shift(a5)
	clr.w	touche_tenue(a5)
	bsr	oublie_saisie
	bsr	musique_lance
	movem.l	(sp)+,d2/a2-a3/a6
	rts

; Demande au système de fichiers d'écrire tout de suite ce qu'il garde en mémoire.
; Sans cela, il l'écrit quelques secondes plus tard, quand le jeu a déjà repris la machine.
disque_vide:
	move.l	rec_dos(a5),a6
	move.l	rec_nom(a5),d1
	jsr	DeviceProc(a6)
	tst.l	d0
	beq.s	.fin
	move.l	d0,a3			; port du système de fichiers
	move.l	4.w,a6
	sub.l	a1,a1
	jsr	FindTask(a6)
	move.l	d0,a2
	lea	PR_MSGPORT(a2),a2	; port de la réponse
	lea	paquet,a1
	lea	20(a1),a0
	move.l	a0,10(a1)		; ln_Name : le paquet
	move.l	a1,(a0)			; dp_Link : le message
	move.l	a2,4(a0)		; dp_Port
	moveq	#ACTION_FLUSH,d0
	move.l	d0,8(a0)		; dp_Type
	move.l	a2,14(a1)		; mn_ReplyPort
	move.w	#68,18(a1)
	move.l	a3,a0
	jsr	PutMsg(a6)
	move.l	a2,a0
	jsr	WaitPort(a6)
	move.l	a2,a0
	jsr	GetMsg(a6)
.fin	rts

; Lit le fichier dans rec_lu, et sa longueur dans rec_long : -1 = erreur de lecture.
; Rend d0 = 0 si le fichier ne s'ouvre pas, et le numéro de l'erreur dans d1.
rec_ouvre:
	movem.l	d2-d4/a6,-(sp)
	move.l	rec_dos(a5),a6
	move.l	rec_nom(a5),d1
	move.l	#1005,d2		; MODE_OLDFILE
	jsr	Open(a6)
	move.l	d0,d4
	bne.s	.ouvert
	jsr	IoErr(a6)
	move.l	d0,d1
	moveq	#0,d0
	bra.s	.fin
.ouvert	move.l	d4,d1
	move.l	#rec_lu,d2
	move.l	#TAILLE_REC+4,d3	; plus long qu'un fichier juste
	jsr	Read(a6)
	move.l	d0,rec_long(a5)
	move.l	d4,d1
	jsr	Close(a6)
	moveq	#1,d0
.fin	movem.l	(sp)+,d2-d4/a6
	rts

; Écrit le fichier. Rend d0 = 0 en cas d'erreur.
rec_sauve:
	movem.l	d2-d5/a6,-(sp)
	lea	rec_image,a0
	bsr	rec_somme
	move.b	d0,rec_image+REC_SOMME
	move.l	rec_dos(a5),a6
	move.l	rec_nom(a5),d1
	move.l	#1006,d2		; MODE_NEWFILE
	jsr	Open(a6)
	move.l	d0,d4
	beq.s	.fin
	move.l	d4,d1
	move.l	#rec_image,d2
	moveq	#0,d3
	move.b	rec_image+REC_NB,d3
	lsl.w	#4,d3
	addq.w	#REC_ENTETE,d3
	jsr	Write(a6)
	moveq	#0,d5
	cmp.l	d0,d3
	bne.s	.ferme
	moveq	#1,d5
.ferme	move.l	d4,d1
	jsr	Close(a6)
	move.l	d5,d0
.fin	movem.l	(sp)+,d2-d5/a6
	rts

; Contrôle le fichier lu, de longueur d0. Rend d0 = 0 s'il est abîmé.
rec_verifie:
	lea	rec_lu,a0
	cmp.l	#$424e5231,(a0)		; "BNR1"
	bne.s	.faux
	moveq	#0,d1
	move.b	REC_NB(a0),d1
	cmp.w	#REC_MAX,d1
	bhi.s	.faux
	cmp.w	REC_TOTAL(a0),d1
	bhi.s	.faux
	lsl.w	#4,d1
	addq.w	#REC_ENTETE,d1
	cmp.l	d0,d1
	bne.s	.faux
	bsr.s	rec_somme
	cmp.b	rec_lu+REC_SOMME,d0
	bne.s	.faux
	moveq	#1,d0
	rts
.faux	moveq	#0,d0
	rts

; Rend dans d0 la somme du tableau a0.
rec_somme:
	moveq	#0,d1
	move.b	REC_NB(a0),d1
	lsl.w	#4,d1
	move.b	4(a0),d0
	add.b	5(a0),d0
	add.b	6(a0),d0
	addq.l	#8,a0
	bra.s	.suite
.octet	add.b	(a0)+,d0
.suite	dbra	d1,.octet
	rts

; Prend le tableau lu, puis remet à la fin les parties pas encore sauvées.
rec_reprend:
	movem.l	d2/a2-a3,-(sp)
	lea	rec_image,a0		; parties neuves
	moveq	#0,d0
	move.b	REC_NB(a0),d0
	sub.w	rec_neuves(a5),d0
	lsl.w	#4,d0
	lea	REC_ENTETE(a0,d0.w),a0
	lea	rec_neuf,a1
	move.w	#REC_MAX*P_TAILLE/4-1,d0	; copie tout, même la suite inutile
.garde	move.l	(a0)+,(a1)+
	dbra	d0,.garde
	lea	rec_lu,a0
	lea	rec_image,a1
	move.w	#TAILLE_REC/4-1,d0
.prend	move.l	(a0)+,(a1)+
	dbra	d0,.prend
	lea	rec_neuf,a2
	move.w	rec_neuves(a5),d2
	bra.s	.suite
.remet	bsr	rec_place
	move.l	(a2)+,(a3)+
	move.l	(a2)+,(a3)+
	move.l	(a2)+,(a3)+
	move.l	(a2)+,(a3)+
.suite	dbra	d2,.remet
	movem.l	(sp)+,d2/a2-a3
	rts

	section	donnees,data
	even
textes_records:
	dc.w	128,17
	dc.l	style_menu
	dc.w	T_REC_TITRE,8,35
	dc.l	style_cyan
	dc.w	T_REC_ENTETE,8,REC_BAS_Y
	dc.l	style_blanc
	dc.w	T_REC_SAUVE,REC_CHARGE_X,REC_BAS_Y
	dc.l	style_blanc
	dc.w	T_REC_CHARGE,-1
textes_insere:
	dc.w	16,71
	dc.l	style_blanc
	dc.w	T_INSERE_1,16,89
	dc.l	style_cyan
	dc.w	T_INSERE_2,16,134
	dc.l	style_cyan
	dc.w	T_FICHIER,-1
menu_disques:
	dc.w	69,18
	dc.l	titre_logo
	dc.w	T_DISQUE_DF0,T_DISQUE_DF1,T_DISQUE_DUR,T_RETOUR
rec_image:	dc.b	"BNR1",0,0,0,0		; tableau vide
		ds.b	REC_MAX*P_TAILLE
; Noms de 16 octets : DF0:, DF1:, puis les deux noms du disque dur.
rec_noms:	dc.b	"DF0:BN-RECORDS",0,0,"DF1:BN-RECORDS",0,0
		dc.b	"DH0:BN-RECORDS",0,0,"HD0:BN-RECORDS",0,0
nom_dh0:	dc.b	"DH0:",0
nom_dos:	dc.b	"dos.library",0
; Code de touche, action. Un code négatif finit la table.
rec_touches:
	dc.b	$4c,ACT_HAUT,$4d,ACT_BAS,$44,ACT_VALIDE,$43,ACT_VALIDE,$40,ACT_VALIDE
	dc.b	$45,ACT_VALIDE,$55,ACT_VALIDE,-1,0
	even
	section	variables,bss
	even
rec_lu:		ds.b	TAILLE_REC+4
rec_neuf:	ds.b	REC_MAX*P_TAILLE
paquet:		ds.b	68
	section	code,code
