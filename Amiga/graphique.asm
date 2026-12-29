; =============================================
; Écran, copper, blitter, bobs et textes
;
; Trois images de même forme : ecran est montré, travail sert à dessiner,
; fond garde le décor vide. On dessine dans travail, puis on copie la zone.
; =============================================

; Attend le début de la prochaine trame.
attend_vbl:
	move.w	#$0020,INTREQ(a6)
	move.w	#$0020,INTREQ(a6)
.non	btst	#5,INTREQR+1(a6)
	beq.s	.non
	rts

attend_blit:
	btst	#6,DMACONR(a6)		; première lecture fausse sur les premiers Agnus
.non	btst	#6,DMACONR(a6)
	bne.s	.non
	rts

; Décompresse ByteRun1 de a0 vers a1, jusqu'à d0 octets.
decompresse:
	movem.l	d2/a2,-(sp)
	lea	0(a1,d0.l),a2
.suite	cmp.l	a2,a1
	bcc.s	.fin
	moveq	#0,d1
	move.b	(a0)+,d1
	bmi.s	.repete
.copie	move.b	(a0)+,(a1)+
	dbra	d1,.copie
	bra.s	.suite
.repete	neg.b	d1			; -1 à -127 : 2 à 128 fois
	move.b	(a0)+,d2
.meme	move.b	d2,(a1)+
	dbra	d1,.meme
	bra.s	.suite
.fin	movem.l	(sp)+,d2/a2
	rts

; Copie une zone entre deux images.
; d0 = premier mot, d1 = ligne, d2 = mots, d3 = lignes (204 au plus), a0 = source, a1 = destination.
copie_zone:
	movem.l	d0-d3/a0-a1,-(sp)
	mulu	#RANGEE,d1
	add.w	d0,d0
	ext.l	d0
	add.l	d0,d1
	add.l	d1,a0
	add.l	d1,a1
	bsr	attend_blit
	move.l	#$09f00000,BLTCON0(a6)
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	a0,BLTAPT(a6)
	move.l	a1,BLTDPT(a6)
	moveq	#PLAN,d0
	sub.w	d2,d0
	sub.w	d2,d0
	move.w	d0,BLTAMOD(a6)
	move.w	d0,BLTDMOD(a6)
	mulu	#5,d3
	lsl.w	#6,d3
	or.w	d2,d3
	move.w	d3,BLTSIZE(a6)
	movem.l	(sp)+,d0-d3/a0-a1
	rts

; Efface une zone de travail avec le décor. d0 à d3 comme copie_zone.
efface_zone:
	lea	fond,a0
	lea	travail,a1
	bra	copie_zone

; Montre une zone de travail, au début d'une trame.
montre_zone:
	movem.l	d0-d3,-(sp)
	bsr	attend_blit
	bsr	attend_vbl
	movem.l	(sp),d0-d3
	lea	travail,a0
	lea	ecran,a1
	bsr	copie_zone
	bsr	une_trame
	movem.l	(sp)+,d0-d3
	rts

; Copie toute une image de a0 vers a1.
copie_image:
	movem.l	d2-d3,-(sp)
	moveq	#0,d0
	moveq	#0,d1
	moveq	#PLAN/2,d2
	move.w	#128,d3
	bsr	copie_zone
	move.w	#128,d1
	bsr	copie_zone
	bsr	attend_blit
	movem.l	(sp)+,d2-d3
	rts

; Dessine un bob dans cible. d0 = x, d1 = y, a0 = bob. Conserve tout.
bob:
	movem.l	d0-d4/a0-a3,-(sp)
	mulu	#RANGEE,d1
	move.w	d0,d2
	lsr.w	#4,d2
	add.w	d2,d2
	ext.l	d2
	add.l	d2,d1
	move.l	cible(a5),a1
	add.l	d1,a1
	and.w	#15,d0
	ror.w	#4,d0			; décalage dans les bits 12 à 15
	move.w	(a0)+,d2		; mots
	move.w	(a0)+,d3		; hauteur
	lea	images,a2
	move.l	a2,a3
	add.l	(a0)+,a2
	add.l	(a0)+,a3
	moveq	#PLAN,d4
	sub.w	d2,d4
	sub.w	d2,d4
	mulu	#5,d3
	lsl.w	#6,d3
	or.w	d2,d3
	bsr	attend_blit
	move.w	d0,BLTCON1(a6)
	or.w	#$0fca,d0		; image là où le masque vaut 1
	move.w	d0,BLTCON0(a6)
	move.l	#$ffffffff,BLTAFWM(a6)
	move.l	a3,BLTAPT(a6)
	move.l	a2,BLTBPT(a6)
	move.l	a1,BLTCPT(a6)
	move.l	a1,BLTDPT(a6)
	clr.w	BLTAMOD(a6)
	clr.w	BLTBMOD(a6)
	move.w	d4,BLTCMOD(a6)
	move.w	d4,BLTDMOD(a6)
	move.w	d3,BLTSIZE(a6)
	movem.l	(sp)+,d0-d4/a0-a3
	rts

; Écrit un texte avec une ombre dans cible.
; a0 = texte fini par 0, d0 = x, d1 = y, a2 = style : une couleur par ligne.
; Rend d0 = x après le texte.
texte:
	movem.l	d2-d7/a1-a4,-(sp)
	bsr	attend_blit
	mulu	#RANGEE,d1
	add.l	cible(a5),d1
	move.l	d1,a4
.car	moveq	#0,d2
	move.b	(a0)+,d2
	beq	.fin
	cmp.b	#' ',d2
	beq	.suite
	lsl.w	#3,d2
	lea	police(a5),a3
	add.w	d2,a3
	move.w	d0,d1
	lsr.w	#4,d1
	add.w	d1,d1
	lea	0(a4,d1.w),a1
	move.w	d0,d7
	and.w	#15,d7			; décalage
	moveq	#0,d6			; ligne
	moveq	#0,d2			; ligne précédente, pour l'ombre
.ligne	moveq	#0,d3
	cmp.w	#8,d6
	beq.s	.bas
	move.b	0(a3,d6.w),d3
.bas	ror.l	#8,d3			; lettre dans les bits 24 à 31
	move.l	d2,d4
	lsr.l	#1,d4
	move.l	d3,d2
	move.l	d3,d5
	not.l	d5
	and.l	d5,d4			; ombre, sans la lettre
	lsr.l	d7,d3
	lsr.l	d7,d4
	move.l	d3,d5
	or.l	d4,d5
	beq.s	.vide
	not.l	d5
	move.b	0(a2,d6.w),d1
	swap	d6
	move.w	#4,d6			; garde la ligne dans le mot haut
.plan	and.l	d5,(a1)
	lsr.b	#1,d1
	bcc.s	.zero
	or.l	d3,(a1)
.zero	cmp.w	#3,d6			; l'ombre a la couleur 2
	bne.s	.autre
	or.l	d4,(a1)
.autre	lea	PLAN(a1),a1
	dbra	d6,.plan
	swap	d6
	bra.s	.apres
.vide	lea	RANGEE(a1),a1
.apres	addq.w	#1,d6
	cmp.w	#9,d6
	bne.s	.ligne
.suite	addq.w	#8,d0
	bra	.car
.fin	movem.l	(sp)+,d2-d7/a1-a4
	rts

; Comme texte, centré sur d0.
texte_centre:
	movem.l	a0,-(sp)
.fin	tst.b	(a0)+
	beq.s	.long
	subq.w	#4,d0
	bra.s	.fin
.long	movem.l	(sp)+,a0
	bra	texte

; ---------------------------------------------
; Écran : décompresse un décor, puis écrit la liste du copper.
; a0 = décor compressé, a1 = palette, a2 = couleur 0 de chaque ligne,
; a3 = couleur 28 de chaque ligne, d0 = 1 pour l'onde.
; L'image reste noire jusqu'à ecran_montre.
; ---------------------------------------------
ecran_prepare:
	movem.l	d2-d4/a2-a4,-(sp)
	move.w	d0,onde_active(a5)
	bsr	viseur_cache
	bsr	attend_blit
	bsr	attend_vbl
	move.w	#$01a0,DMACON(a6)	; plans, copper et sprites
	move.w	#0,COLOR00(a6)
	movem.l	a1,-(sp)
	lea	fond,a1
	move.l	#TAILLE_ECRAN,d0
	bsr	decompresse
	movem.l	(sp)+,a1

	lea	copper,a4
	lea	cop_debut,a0
.debut	move.l	(a0)+,d0
	beq.s	.couleurs
	move.l	d0,(a4)+
	bra.s	.debut
.couleurs
	move.l	a4,cop_palette(a5)
	move.w	#COLOR00,d0
	moveq	#31,d1
.une	move.w	d0,(a4)+
	move.w	(a1)+,(a4)+
	addq.w	#2,d0
	dbra	d1,.une

	move.l	#ecran,d0		; pointeurs des plans
	move.w	#$00e0,d1
	moveq	#4,d2
.plan	swap	d0
	move.w	d1,(a4)+
	move.w	d0,(a4)+
	addq.w	#2,d1
	swap	d0
	move.w	d1,(a4)+
	move.w	d0,(a4)+
	addq.w	#2,d1
	add.l	#PLAN,d0
	dbra	d2,.plan

	lea	sprites_liste,a0	; pointeurs des sprites
	move.w	#$0120,d1
	moveq	#7,d2
.sprite	move.l	(a0)+,d0
	swap	d0
	move.w	d1,(a4)+
	move.w	d0,(a4)+
	addq.w	#2,d1
	swap	d0
	move.w	d1,(a4)+
	move.w	d0,(a4)+
	addq.w	#2,d1
	dbra	d2,.sprite

	moveq	#0,d2			; une attente et trois couleurs par ligne
.ligne	cmp.w	#212,d2
	bne.s	.pas_ntsc
	move.l	#$ffdffffe,(a4)+	; passe la ligne 255
.pas_ntsc
	cmp.w	#HORIZON,d2
	bne.s	.pas_onde
	move.l	a4,cop_onde(a5)
.pas_onde
	move.w	d2,d0
	add.w	#$2c,d0
	lsl.w	#8,d0
	or.w	#$0007,d0
	move.w	d0,(a4)+
	move.w	#$fffe,(a4)+
	move.w	#COLOR00,(a4)+
	move.w	(a2)+,(a4)+
	move.w	#COLOR00+2*28,(a4)+
	move.w	(a3)+,(a4)+
	move.w	#$0102,(a4)+		; BPLCON1
	clr.w	(a4)+
	addq.w	#1,d2
	cmp.w	#256,d2
	bne.s	.ligne
	move.l	#$2d07fffe,(a4)+	; ligne 301 : noir
	move.l	#$01800000,(a4)+
	move.l	#$fffffffe,(a4)+
	move.w	#-1,msg_num(a5)
	move.l	#fond,cible(a5)
	movem.l	(sp)+,d2-d4/a2-a4
	rts

; Montre l'écran préparé. Le décor de fond passe dans travail et ecran.
ecran_montre:
	lea	fond,a0
	lea	travail,a1
	bsr	copie_image
	lea	fond,a0
	lea	ecran,a1
	bsr	copie_image
	move.l	#travail,cible(a5)
	bsr	attend_vbl
	bsr	pose_sprites
	move.l	#copper,COP1LC(a6)
	move.w	d0,COPJMP1(a6)
	move.w	#$83e0,DMACON(a6)
	bra	une_trame

; ---------------------------------------------
; Message, sur une ou deux lignes, dans la barre du bas.
; ---------------------------------------------
; Affiche le texte numéro d0. Ne redessine pas un texte déjà affiché.
affiche_texte:
	cmp.w	msg_num(a5),d0
	beq.s	.deja
	move.w	d0,msg_num(a5)
	bsr	texte_adresse
	bra	affiche_msg
.deja	rts

; Affiche le texte a0.
affiche_msg:
	movem.l	d2-d3/a2-a3,-(sp)
	move.l	a0,a3
	bsr	msg_efface
	move.l	a3,a0
	lea	style_cyan,a2
	move.w	#160,d0
	move.w	#234,d1
	cmp.w	#1,au_titre(a5)
	bne.s	.jeu
	move.w	#241,d1
	lea	style_menu,a2
.jeu	tst.w	fin_vue(a5)
	beq.s	.seul
	move.w	#239,d1
.seul	bsr	texte_centre
	bsr	msg_montre
	movem.l	(sp)+,d2-d3/a2-a3
	rts

msg_efface:
	bsr.s	msg_zone
	bra	efface_zone
msg_montre:
	bsr.s	msg_zone
	bra	montre_zone
msg_zone:
	moveq	#0,d0
	move.w	#MSG_Y,d1
	moveq	#PLAN/2,d2
	moveq	#MSG_H,d3
	rts

; Rend dans a0 le texte numéro d0. Conserve d0 et d1.
texte_adresse:
	move.l	d0,-(sp)
	move.l	texte_table(a5),a0
	move.w	0(a0,d0.w),d0
	add.w	d0,a0
	move.l	(sp)+,d0
	rts

; Écrit une liste de textes : x, y, style, numéro. x = -1 finit la liste.
ecrit_textes:
	movem.l	a2-a3,-(sp)
	move.l	a0,a3
.un	move.w	(a3)+,d0
	bmi.s	.fin
	move.w	(a3)+,d1
	move.l	(a3)+,a2
	move.w	d0,-(sp)
	move.w	(a3)+,d0
	bsr	texte_adresse
	move.w	(sp)+,d0
	bsr	texte
	bra.s	.un
.fin	movem.l	(sp)+,a2-a3
	rts

; Dessine le grand titre de la langue d0 dans cible : deux mots centrés.
logo:
	movem.l	d2-d4/a2-a4,-(sp)
	lea	logos,a0
	lsl.w	#2,d0
	move.l	0(a0,d0.w),a2
	moveq	#LOGO_Y,d3
	bsr.s	.mot
	moveq	#LOGO_Y+38,d3
	bsr.s	.mot
	movem.l	(sp)+,d2-d4/a2-a4
	rts
.mot	move.l	a2,a3			; largeur du mot
	moveq	#0,d2
.mesure	move.b	(a3)+,d0
	beq.s	.dessine
	bsr.s	.cherche
	add.w	(a4),d2
	bra.s	.mesure
.dessine
	neg.w	d2
	add.w	#320,d2
	asr.w	#1,d2
.lettre	move.b	(a2)+,d0
	beq.s	.fin
	bsr.s	.cherche
	move.w	(a4)+,d4
	move.l	(a4),a0
	move.w	d2,d0
	move.w	d3,d1
	bsr	bob
	add.w	d4,d2
	bra.s	.lettre
.fin	rts
; Rend a4 = avance puis bob de la lettre d0.
.cherche
	and.w	#$ff,d0
	lea	lettres,a4
.non	cmp.w	(a4)+,d0
	beq.s	.oui
	addq.w	#6,a4
	bra.s	.non
.oui	rts

; ---------------------------------------------
; À chaque trame : couleurs qui tournent, onde et sprites.
; ---------------------------------------------
anime_ecran:
	movem.l	d2-d3/a2,-(sp)
	move.w	trames(a5),d2
	move.l	cop_palette(a5),a0
	tst.w	sans_mer(a5)
	bne.s	.feu
	move.w	d2,d0			; mer : les couleurs 8 à 11 suivent une onde de 32 pas
	and.w	#3,d0
	bne.s	.feu
	lea	mer_jeu,a1
	tst.w	onde_active(a5)
	beq.s	.mer
	lea	mer_titre,a1
.mer	move.w	d2,d0
	lsr.w	#1,d0
	lea	8*4+2(a0),a2
	moveq	#3,d1
.teinte	and.w	#62,d0
	move.w	0(a1,d0.w),(a2)
	addq.l	#4,a2
	add.w	#16,d0			; un quart d'onde entre deux couleurs
	dbra	d1,.teinte
.feu	tst.w	feu_actif(a5)
	beq.s	.onde
	move.w	d2,d0
	and.w	#3,d0
	bne.s	.onde
	tst.w	sans_tir(a5)
	bne.s	.viseur
	move.w	24*4+2(a0),d1		; feu : 24 et 25 échangent leur place
	move.w	25*4+2(a0),24*4+2(a0)
	move.w	d1,25*4+2(a0)
.viseur	move.w	d2,d0			; viseur : la couleur 21 bat
	lsr.w	#1,d0
	and.w	#14,d0
	lea	battement,a1
	move.w	0(a1,d0.w),21*4+2(a0)
.onde	tst.w	onde_active(a5)
	beq.s	.fin
	tst.w	sans_mer(a5)
	bne.s	.fin
	addq.w	#1,onde_phase(a5)
	move.w	onde_phase(a5),d0
	move.l	cop_onde(a5),a0
	lea	sinus,a2
	moveq	#VAGUES-1,d3
.vague	and.w	#63,d0
	moveq	#0,d1
	move.b	0(a2,d0.w),d1
	move.w	d1,14(a0)
	lea	COP_LIGNE(a0),a0
	addq.w	#7,d0
	dbra	d3,.vague
.fin	movem.l	(sp)+,d2-d3/a2
	; continue dans pose_sprites

pose_sprites:
	movem.l	d2,-(sp)
	lea	spr_viseur_g,a0
	tst.w	viseur_actif(a5)
	beq.s	.cache
	move.w	pos_x(a5),d0
	mulu	#CASE,d0
	add.w	#PLATEAU_X,d0
	move.w	pos_y(a5),d1
	mulu	#CASE,d1
	add.w	#PLATEAU_Y,d1
	moveq	#VISEUR_H,d2
	bsr.s	pose_sprite
	lea	spr_viseur_d,a0
	add.w	#16,d0
	bsr.s	pose_sprite
	bra.s	.pointeur
.cache	clr.l	(a0)
	clr.l	spr_viseur_d
.pointeur
	lea	spr_pointeur,a0
	clr.l	(a0)
	tst.w	souris_vue(a5)
	beq.s	.fin
	move.w	souris_x(a5),d0
	move.w	souris_y(a5),d1
	moveq	#POINTEUR_H,d2
	bsr.s	pose_sprite
.fin	movem.l	(sp)+,d2
	rts

; Écrit les mots de contrôle du sprite a0. d0 = x, d1 = y, d2 = hauteur. Conserve tout.
pose_sprite:
	movem.l	d0-d4,-(sp)
	add.w	#128,d0
	add.w	#$2c,d1
	add.w	d1,d2			; dernière ligne
	move.w	d1,d4
	lsl.w	#8,d4
	move.w	d0,d3			; bits 1 à 8 de x
	lsr.w	#1,d3
	and.w	#$ff,d3
	or.w	d3,d4
	move.w	d4,(a0)
	move.w	d2,d4
	lsl.w	#8,d4
	and.w	#1,d0
	or.w	d0,d4
	btst	#8,d1
	beq.s	.haut
	bset	#2,d4
.haut	btst	#8,d2
	beq.s	.bas
	bset	#1,d4
.bas	move.w	d4,2(a0)
	movem.l	(sp)+,d0-d4
	rts

viseur_montre:
	move.w	#1,viseur_actif(a5)
	rts
viseur_cache:
	clr.w	viseur_actif(a5)
	rts

; ---------------------------------------------
; Animation d'un tir sur la case visée, devant l'écran. a0 = liste de bobs.
; ---------------------------------------------
anime_tir:
	movem.l	d2-d5/a2,-(sp)
	move.l	a0,a2
	move.w	pos_x(a5),d4
	mulu	#CASE,d4
	add.w	#PLATEAU_X-7,d4
	move.w	pos_y(a5),d5
	mulu	#CASE,d5
	add.w	#PLATEAU_Y-7,d5
.image	bsr	attend_vbl
	bsr.s	.efface
	move.l	(a2)+,d0
	beq.s	.fin
	move.l	d0,a0
	move.w	d4,d0
	move.w	d5,d1
	move.l	#ecran,cible(a5)
	bsr	bob
	move.l	#travail,cible(a5)
	bsr	une_trame
	moveq	#3,d0
	bsr	pause
	bra.s	.image
.fin	bsr	une_trame
	movem.l	(sp)+,d2-d5/a2
	rts
.efface	move.w	d4,d0
	lsr.w	#4,d0
	move.w	d5,d1
	moveq	#3,d2
	moveq	#32,d3
	lea	travail,a0
	lea	ecran,a1
	bra	copie_zone

	section	donnees,data
cop_debut:
	dc.w	$01fc,0			; FMODE : comme un A500, aussi sur AGA
	dc.w	$0106,$0c00		; BPLCON3
	dc.w	$010c,$0011		; BPLCON4
	dc.w	$008e,$2c81		; DIWSTRT
	dc.w	$0090,$2cc1		; DIWSTOP
	dc.w	$0092,$0038		; DDFSTRT
	dc.w	$0094,$00d0		; DDFSTOP
	dc.w	$0100,$5200		; BPLCON0 : 5 plans
	dc.w	$0102,$0000		; BPLCON1
	dc.w	$0104,$0024		; BPLCON2 : sprites devant
	dc.w	$0108,RANGEE-PLAN	; BPL1MOD
	dc.w	$010a,RANGEE-PLAN	; BPL2MOD
	dc.l	0
sprites_liste:
	dc.l	spr_pointeur,spr_vide,spr_viseur_g,spr_viseur_d
	dc.l	spr_vide,spr_vide,spr_vide,spr_vide
battement:
	dc.w	$f42,$f64,$f86,$fa8,$fca,$fa8,$f86,$f64
; Styles : couleur de chaque ligne d'un caractère
style_blanc:	dc.b	1,1,1,7,7,6,6,6,2
style_or:	dc.b	26,26,26,25,25,27,27,27,2
style_cyan:	dc.b	1,12,12,12,13,13,13,13,2
style_bleu:	dc.b	12,12,12,30,30,30,30,30,2
style_menu:	dc.b	12,12,12,12,12,12,12,12,2	; bleu clair uni, comme le grand titre
	even
	section	chip,bss_c
ecran:		ds.b	TAILLE_ECRAN
travail:	ds.b	TAILLE_ECRAN
fond:		ds.b	TAILLE_ECRAN
images:		ds.b	TAILLE_IMAGES
copper:		ds.b	TAILLE_COP
	section	code,code
