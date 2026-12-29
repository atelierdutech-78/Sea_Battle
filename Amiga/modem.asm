; =============================================
; Modem Hayes sur le port série, et lignes numérotées
; Protocole : Docker_Server/PROTOCOLE.md
;
; L'interruption de réception range chaque octet dans res_file. Une fois par trame,
; res_trame lit cette file : elle répond seule aux lignes R et P,
; et range les messages du jeu dans res_messages.
; Réglage du port : 9600 bauds, 8 bits, sans parité, 1 stop.
; =============================================

SERDATR		equ	$018
SERDAT		equ	$030
SERPER		equ	$032
CIAB_PRA	equ	$bfd000		; bit 7 = DTR, bit 6 = RTS, actifs à 0
VECTEUR_5	equ	$74		; niveau 5 : réception série
SERIE_RECU	equ	$0800		; bit de INTENA et INTREQ
VITESSE		equ	368		; 3546895 / 9600 - 1

SILENCE_MAX	equ	35		; secondes ; le serveur envoie P toutes les 10 secondes

; ---------------------------------------------
; Prépare la liaison. Rend d0 = 1 si aucun modem ne répond.
; ---------------------------------------------
modem_ouvre:
	movem.l	d2-d3,-(sp)
	lea	res_debut(a5),a0
	move.w	#(res_fin-res_debut)/2-1,d0
.vide	clr.w	(a0)+
	dbra	d0,.vide
	move.w	#VITESSE,SERPER(a6)
	move.l	vbr(a5),a0
	move.l	VECTEUR_5(a0),sauve_vecteur(a5)
	move.l	#serie_int,VECTEUR_5(a0)
	move.w	SERDATR(a6),d0
	move.w	#SERIE_RECU,INTREQ(a6)
	move.w	#SERIE_RECU,INTREQ(a6)
	move.w	#$c000+SERIE_RECU,INTENA(a6)
	move.w	#1,res_etat(a5)
	bset	#7,CIAB_PRA		; coupe un appel resté ouvert
	bclr	#6,CIAB_PRA
	moveq	#25,d0
	bsr	pause
	bclr	#7,CIAB_PRA
	moveq	#25,d0
	bsr	pause
	moveq	#1,d3			; deux essais
.essai	lea	msg_at,a0
	bsr	modem_texte
	moveq	#50,d2
.attend	bsr	attend_trame
	bsr	res_stop
	tst.w	res_ok(a5)
	bne.s	.present
	dbra	d2,.attend
	tst.w	d3
	beq.s	.absent
	bsr.s	modem_ordres		; le modem est peut-être resté en ligne
	dbra	d3,.essai
.absent	moveq	#1,d0
	bra.s	.fin
.present
	clr.w	res_connecte(a5)
	clr.w	res_perdu(a5)
	moveq	#0,d0
.fin	movem.l	(sp)+,d2-d3
	rts

; Repasse le modem aux ordres, puis raccroche.
modem_ordres:
	moveq	#60,d0
	bsr	pause
	lea	msg_plus,a0
	bsr	modem_texte
	moveq	#60,d0
	bsr	pause
	lea	msg_ath,a0
	bsr	modem_texte
	moveq	#25,d0
	bra	pause

; Quitte le serveur, raccroche et rend l'interruption.
modem_ferme:
	tst.w	res_etat(a5)
	beq.s	.fin
	tst.w	res_connecte(a5)
	beq.s	modem_coupe
	tst.w	res_perdu(a5)
	bne.s	modem_coupe
	clr.b	res_envoi+1(a5)
	moveq	#'B',d0			; le serveur ferme la liaison
	bsr	res_dit
	movem.l	d2,-(sp)
	moveq	#50,d2
.attend	bsr	attend_trame
	tst.w	res_perdu(a5)
	bne.s	.ferme
	dbra	d2,.attend
	bsr.s	modem_ordres		; pas de réponse
.ferme	movem.l	(sp)+,d2
	bra.s	modem_coupe
.fin	rts

; Rend le port série, sans prévenir le serveur.
modem_coupe:
	tst.w	res_etat(a5)
	beq.s	.fin
	clr.w	res_etat(a5)
	move.w	#SERIE_RECU,INTENA(a6)
	move.w	#SERIE_RECU,INTREQ(a6)
	move.w	#SERIE_RECU,INTREQ(a6)
	move.l	vbr(a5),a0
	move.l	sauve_vecteur(a5),VECTEUR_5(a0)
	bset	#7,CIAB_PRA
	bset	#6,CIAB_PRA
.fin	rts

; Compose l'adresse. Ajoute le port 6464 s'il manque.
modem_appelle:
	lea	msg_atdt,a0
	bsr.s	modem_texte
	lea	res_adresse(a5),a0
	bsr.s	modem_texte
	lea	res_adresse(a5),a0
.car	move.b	(a0)+,d0
	beq.s	.sans_port
	cmp.b	#':',d0
	bne.s	.car
	bra.s	.fin
.sans_port
	lea	msg_port,a0
	bsr.s	modem_texte
.fin	moveq	#13,d0
	bra.s	modem_envoie

; Envoie le texte a0, fini par 0.
modem_texte:
	moveq	#0,d0
	move.b	(a0)+,d0
	beq.s	.fin
	bsr.s	modem_envoie
	bra.s	modem_texte
.fin	rts

; Envoie l'octet d0. Conserve tout, sauf d0. Abandonne si le port reste occupé.
modem_envoie:
	move.w	d1,-(sp)
	moveq	#-1,d1
.attend	btst	#13-8,SERDATR(a6)	; tampon d'émission vide
	dbne	d1,.attend
	and.w	#$00ff,d0
	or.w	#$0100,d0		; bit de stop
	move.w	d0,SERDAT(a6)
	move.w	(sp)+,d1
	rts

serie_int:
	movem.l	d0-d1/a0,-(sp)
	move.w	CUSTOM+SERDATR,d0
	move.w	#SERIE_RECU,CUSTOM+INTREQ
	move.w	#SERIE_RECU,CUSTOM+INTREQ	; deux fois, pour les processeurs rapides
	move.w	variables+res_tete,d1
	lea	variables+res_file,a0
	move.b	d0,0(a0,d1.w)
	addq.w	#1,d1
	and.w	#TAILLE_FILE-1,d1
	move.w	d1,variables+res_tete
	movem.l	(sp)+,d0-d1/a0
	rte

; ---------------------------------------------
; Appelée à chaque trame par une_trame, qui conserve d0, d1, a0 et a1.
; ---------------------------------------------
res_trame:
	movem.l	d2-d4/a2,-(sp)
.lit	move.w	res_queue(a5),d1
	cmp.w	res_tete(a5),d1
	beq.s	.vide
	lea	res_file(a5),a0
	moveq	#0,d0
	move.b	0(a0,d1.w),d0
	addq.w	#1,d1
	and.w	#TAILLE_FILE-1,d1
	move.w	d1,res_queue(a5)
	bsr.s	res_octet
	bra.s	.lit
.vide	addq.w	#1,res_trames(a5)
	cmp.w	#50,res_trames(a5)
	bne.s	.fin
	clr.w	res_trames(a5)
	tst.w	res_connecte(a5)
	beq.s	.fin
	addq.w	#1,res_silence(a5)
	cmp.w	#SILENCE_MAX,res_silence(a5)
	bcs.s	.fin
	move.w	#1,res_perdu(a5)
.fin	movem.l	(sp)+,d2-d4/a2
	rts

; Traite l'octet reçu d0. Change d0 à d4 et a0 à a2, comme la suite de ce fichier.
res_octet:
	clr.w	res_trames(a5)
	clr.w	res_silence(a5)
	cmp.b	#'>',d0			; ouvre une ligne
	beq.s	.ouvre
	tst.w	res_dans(a5)
	beq.s	hors_ligne
	cmp.b	#13,d0
	beq.s	ligne_ferme
	move.w	res_long(a5),d1
	cmp.w	#LIGNE_MAX,d1
	bcc.s	.trop
	lea	res_ligne(a5),a0
	move.b	d0,0(a0,d1.w)
	addq.w	#1,res_long(a5)
	rts
.ouvre	tst.w	res_dans(a5)
	beq.s	.neuve
	tst.w	res_long(a5)		; la ligne précédente est coupée
	beq.s	.neuve
	bsr	res_redemande
.neuve	move.w	#1,res_dans(a5)
	clr.w	res_long(a5)
	rts
.trop	clr.w	res_dans(a5)
	bra	res_redemande

; Hors d'une ligne : cherche les réponses du modem.
hors_ligne:
	lea	motifs,a2
.motif	move.w	(a2)+,d2		; nombre de lettres déjà trouvées
	bmi.s	.fin
	lea	0(a5,d2.w),a1
	move.w	(a2)+,d3		; variable à mettre à 1
	move.l	(a2)+,a0
	move.w	(a1),d1
	cmp.b	0(a0,d1.w),d0
	beq.s	.suite
	moveq	#0,d1
	cmp.b	(a0),d0
	bne.s	.note
.suite	addq.w	#1,d1
	tst.b	0(a0,d1.w)
	bne.s	.note
	lea	0(a5,d3.w),a0
	move.w	#1,(a0)
	moveq	#0,d1
.note	move.w	d1,(a1)
	bra.s	.motif
.fin	rts

; Une ligne complète est dans res_ligne : numéro, type, données, contrôle.
ligne_ferme:
	clr.w	res_dans(a5)
	clr.w	res_s1(a5)		; et res_s2
	move.w	res_long(a5),d2
	subq.w	#4,d2
	cmp.w	#3,d2
	blt	res_redemande
	move.w	d2,res_long(a5)		; longueur sans le contrôle
	lea	res_ligne(a5),a2
	subq.w	#1,d2
.somme	move.b	(a2)+,d0
	bsr	res_ajoute
	dbra	d2,.somme
	move.w	res_s1(a5),d2
	moveq	#3,d3
.chiffre
	rol.w	#4,d2
	move.w	d2,d0
	bsr	hexa_un
	cmp.b	(a2)+,d0
	bne	res_redemande
	dbra	d3,.chiffre

	lea	res_ligne(a5),a2
	move.b	(a2)+,d0		; numéro
	bsr	valeur_hexa
	move.b	d0,d1
	lsl.b	#4,d1
	move.b	(a2)+,d0
	bsr	valeur_hexa
	or.b	d0,d1
	move.b	d1,res_num(a5)
	move.b	(a2),d0			; type
	cmp.b	#'R',d0
	beq	res_renvoie
	cmp.b	#'P',d0
	bne.s	.comptee
	clr.w	res_demande(a5)
	cmp.b	res_attendu(a5),d1
	beq.s	.repond
	bsr	res_redemande
.repond	moveq	#'K',d2
	move.b	res_prochain(a5),d0
	bra	res_hors_compte

.comptee
	sub.b	res_attendu(a5),d1
	beq.s	.attendue
	bpl	res_redemande		; une ligne manque
	rts				; déjà vue
.attendue
	cmp.b	#'X',d0
	beq.s	.parti
	cmp.b	#'N',d0
	beq.s	.encore
	cmp.w	#NB_MESSAGES,res_nb(a5)
	beq.s	.fin			; plus de place : le prochain P la redemandera
	cmp.b	#'V',d0
	bne.s	.range
	move.w	#1,res_fini(a5)
.range	move.w	res_ecrit(a5),d0
	bsr.s	message_place
	move.w	res_long(a5),d1
	subq.w	#2,d1			; type et données
	cmp.w	#MESSAGE_LONG-1,d1
	bls.s	.tient
	moveq	#MESSAGE_LONG-1,d1
.tient	subq.w	#1,d1
.copie	move.b	(a2)+,(a0)+
	dbra	d1,.copie
	clr.b	(a0)
	move.w	res_ecrit(a5),d0
	bsr.s	message_suivant
	move.w	d0,res_ecrit(a5)
	addq.w	#1,res_nb(a5)
	bra.s	.acceptee
.parti	move.w	#1,res_parti(a5)
	bra.s	.acceptee
.encore	move.w	#1,res_encore(a5)
.acceptee
	addq.b	#1,res_attendu(a5)
	clr.w	res_demande(a5)
.fin	rts

; Rend dans a0 la place du message numéro d0.
message_place:
	mulu	#MESSAGE_LONG,d0
	lea	res_messages(a5),a0
	add.w	d0,a0
	rts
message_suivant:
	addq.w	#1,d0
	cmp.w	#NB_MESSAGES,d0
	bne.s	.fin
	moveq	#0,d0
.fin	rts

; Prend le message le plus ancien : d0 = 1, texte dans res_msg. d0 = 0 : aucun.
res_prend:
	tst.w	res_nb(a5)
	beq.s	.aucun
	subq.w	#1,res_nb(a5)
	move.w	res_lu(a5),d0
	bsr.s	message_place
	lea	res_msg(a5),a1
	moveq	#MESSAGE_LONG-1,d1
.copie	move.b	(a0)+,(a1)+
	dbra	d1,.copie
	move.w	res_lu(a5),d0
	bsr.s	message_suivant
	move.w	d0,res_lu(a5)
	moveq	#1,d0
	rts
.aucun	moveq	#0,d0
	rts

; Le serveur demande les lignes à partir de res_num.
res_renvoie:
	move.b	res_prochain(a5),d0
	sub.b	res_num(a5),d0
	beq.s	.fin
	cmp.b	#NB_SORTIES,d0
	bhi.s	.perdu
.ligne	move.b	res_num(a5),d0
	bsr.s	res_emet
	addq.b	#1,res_num(a5)
	move.b	res_num(a5),d0
	cmp.b	res_prochain(a5),d0
	bne.s	.ligne
.fin	rts
.perdu	move.w	#1,res_perdu(a5)
	rts

; Demande la ligne attendue, une seule fois par trou.
res_redemande:
	tst.w	res_demande(a5)
	bne.s	.fin
	move.w	#1,res_demande(a5)
	moveq	#'R',d2
	move.b	res_attendu(a5),d0
	bra.s	res_hors_compte
.fin	rts

; Envoie une ligne sans données, non comptée. d2 = type, d0 = numéro.
res_hors_compte:
	bsr.s	emet_debut
	move.b	d2,d0
	bsr.s	emet_car
	bra.s	emet_fin

; Envoie la ligne comptée de type d0. Données en res_envoi+1, finies par 0.
res_dit:
	move.b	d0,res_envoi(a5)
	move.b	res_prochain(a5),d0
	bsr.s	place_sortie
	lea	res_envoi(a5),a1
.copie	move.b	(a1)+,(a0)+
	bne.s	.copie
	move.b	res_prochain(a5),d0
	addq.b	#1,res_prochain(a5)

; Envoie la ligne gardée de numéro d0.
res_emet:
	move.w	d0,-(sp)
	bsr.s	emet_debut
	move.w	(sp)+,d0
	bsr.s	place_sortie
.car	move.b	(a0)+,d0
	beq.s	emet_fin
	bsr.s	emet_car
	bra.s	.car
emet_fin:
	move.w	res_s1(a5),-(sp)	; emet_car change les sommes
	move.b	(sp),d0
	bsr.s	emet_hexa
	move.w	(sp)+,d0
	bsr.s	emet_hexa
	moveq	#13,d0
	bra	modem_envoie

emet_debut:
	move.w	d0,-(sp)
	clr.w	res_s1(a5)
	moveq	#'<',d0
	bsr	modem_envoie
	move.w	(sp)+,d0
emet_hexa:
	move.w	d0,-(sp)
	lsr.b	#4,d0
	bsr.s	hexa_un
	bsr.s	emet_car
	move.w	(sp)+,d0
	bsr.s	hexa_un
emet_car:
	bsr.s	res_ajoute
	bra	modem_envoie

; Rend dans a0 la place de la ligne d0. Change d0.
place_sortie:
	and.w	#NB_SORTIES-1,d0
	lsl.w	#5,d0
	lea	res_sorties(a5),a0
	add.w	d0,a0
	rts

; Ajoute d0 aux deux sommes de contrôle. Conserve tout.
res_ajoute:
	move.w	d1,-(sp)
	add.b	d0,res_s1(a5)
	move.b	res_s1(a5),d1
	add.b	d1,res_s2(a5)
	move.w	(sp)+,d1
	rts

; Rend le chiffre hexadécimal des 4 bits bas de d0.
hexa_un:
	and.w	#$0f,d0
	add.b	#'0',d0
	cmp.b	#'9'+1,d0
	bcs.s	.fin
	addq.b	#7,d0
.fin	rts

; Chiffre hexadécimal d0 vers sa valeur.
valeur_hexa:
	cmp.b	#'A',d0
	bcs.s	.simple
	subq.b	#7,d0
.simple	and.b	#$0f,d0
	rts

	section	donnees,data
motifs:					; place dans le mot, variable, mot
	dc.w	res_pos_ok,res_ok
	dc.l	msg_ok
	dc.w	res_pos_connect,res_connecte
	dc.l	msg_connect
	dc.w	res_pos_carrier,res_perdu
	dc.l	msg_carrier
	dc.w	-1
msg_ok:		dc.b	"OK",0
msg_connect:	dc.b	"CONNECT",0
msg_carrier:	dc.b	"NO CARRIER",0
msg_at:		dc.b	"AT",13,0
msg_plus:	dc.b	"+++",0
msg_ath:	dc.b	"ATH",13,0
msg_atdt:	dc.b	"ATDT",0
msg_port:	dc.b	":6464",0
	even
	section	code,code
