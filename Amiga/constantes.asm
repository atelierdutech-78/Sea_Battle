; =============================================
; Registres, constantes et variables
;
; Partout : a5 = variables, a6 = registres des circuits ($dff000).
; Un sous-programme conserve tout, sauf d0, d1, a0 et a1, ou le dit.
; =============================================

; --- Circuits, à lire en décalage de a6 ---
CUSTOM		equ	$dff000
DMACONR		equ	$002
VHPOSR		equ	$006
JOY0DAT		equ	$00a
JOY1DAT		equ	$00c
ADKCONR		equ	$010
POTGOR		equ	$016
INTENAR		equ	$01c
INTREQR		equ	$01e
POTGO		equ	$034
BLTCON0		equ	$040
BLTCON1		equ	$042
BLTAFWM		equ	$044
BLTCPT		equ	$048
BLTBPT		equ	$04c
BLTAPT		equ	$050
BLTDPT		equ	$054
BLTSIZE		equ	$058
BLTCMOD		equ	$060
BLTBMOD		equ	$062
BLTAMOD		equ	$064
BLTDMOD		equ	$066
COP1LC		equ	$080
COP2LC		equ	$084
COPJMP1		equ	$088
DMACON		equ	$096
INTENA		equ	$09a
INTREQ		equ	$09c
ADKCON		equ	$09e
AUD0LC		equ	$0a0
COLOR00		equ	$180
CIAA_PRA	equ	$bfe001
CIAA_SDR	equ	$bfec01
CIAA_CRA	equ	$bfee01

; --- Écran : 320 x 256, 5 plans entrelacés ---
PLAN		equ	40		; octets d'une ligne d'un plan
RANGEE		equ	200		; octets d'une ligne des 5 plans
TAILLE_ECRAN	equ	51200
TAILLE_COP	equ	5000
COP_LIGNE	equ	16		; octets par ligne dans le copper

; --- Zones de l'écran : premier mot, ligne, mots, lignes ---
MSG_Y		equ	225
MSG_H		equ	26
PANNEAU_X	equ	216
PANNEAU_Y	equ	24

; --- Actions rendues par lit_action, le paramètre est dans valeur ---
ACT_RIEN	equ	0
ACT_HAUT	equ	1
ACT_BAS		equ	2
ACT_GAUCHE	equ	3
ACT_DROITE	equ	4
ACT_VALIDE	equ	5
ACT_TOURNE	equ	6
ACT_HASARD	equ	7
ACT_LIGNE	equ	8		; valeur = ligne 0-9
ACT_COLONNE	equ	9		; valeur = colonne 0-9
ACT_HORIZ	equ	10
ACT_VERT	equ	11
ACT_QUITTE	equ	12
ACT_FONCTION	equ	13		; valeur = entrée du menu du titre
ACT_CASE	equ	14		; la souris a changé pos_x et pos_y
ACT_ENTREE	equ	15		; valeur = entrée du menu sous la souris

FONCTION_REGLAGES equ	4		; F5, cinquième entrée du menu du titre
FONCTION_RECORDS equ	5		; F6

; --- Usage de la souris ---
SOURIS_LIBRE	equ	0		; un clic valide, partout
SOURIS_PLATEAU	equ	1		; choisit une case
SOURIS_MENU	equ	2		; choisit une entrée

; --- Règles ---
NB_BATEAUX	equ	5
CAMP_JOUEUR	equ	0
CAMP_ORDI	equ	1
TIR_REFUSE	equ	0
TIR_EAU		equ	1
TIR_TOUCHE	equ	2
TIR_COULE	equ	3
CONNU_EAU	equ	1		; 0 = pas joué
CONNU_TOUCHE	equ	2		; touché, bateau pas encore coulé
CONNU_COULE	equ	3
TAILLE_CONNU	equ	144

; --- Réseau ---
NOM_MAX		equ	8
ADRESSE_MAX	equ	47		; deux lignes de 24, avec le curseur
CODE_MAX	equ	4
LIGNE_MAX	equ	48
MESSAGE_LONG	equ	20		; place d'un message : type, données, 0
NB_MESSAGES	equ	12
NB_SORTIES	equ	8		; lignes gardées pour un renvoi, puissance de 2
TAILLE_FILE	equ	1024		; puissance de 2

; --- Données d'un camp ---
		rsreset
FLOTTE		rs.b	100		; 0 = vide, 1 à 5 = numéro du bateau
TIRS		rs.b	100		; tirs reçus : 0 = pas joué, 1 = à l'eau, 2 = touché
BAT_X		rs.b	NB_BATEAUX
BAT_Y		rs.b	NB_BATEAUX
BAT_DIR		rs.b	NB_BATEAUX	; 0 = horizontal, 1 = vertical
BAT_RESTE	rs.b	NB_BATEAUX	; cases restantes, 0 = coulé
TOTAL		rs.b	1		; cases restantes de la flotte
NUM_CAMP	rs.b	1
TAILLE_CAMP	rs.b	0

; --- Une voix du son ---
		rsreset
V_NOTE		rs.l	1		; prochaine note, 0 = voix muette
V_DEBUT		rs.l	1		; pour recommencer
V_TRAMES	rs.w	1
TAILLE_VOIX	rs.b	0

; --- Variables, à lire en décalage de a5 ---
		rsreset
pile_depart	rs.l	1
pile_titre	rs.l	1
base_gfx	rs.l	1
base_dos	rs.l	1
msg_wb		rs.l	1
vue_systeme	rs.l	1
sauve_dma	rs.w	1
sauve_int	rs.w	1
sauve_adk	rs.w	1
cible		rs.l	1		; image où dessiner
cop_palette	rs.l	1		; dans la liste du copper : couleur 0
cop_sprites	rs.l	1
cop_onde	rs.l	1		; première ligne ondulée
onde_active	rs.w	1
onde_phase	rs.w	1
feu_actif	rs.w	1		; 1 = les couleurs du feu dansent
trames		rs.w	1
horloge		rs.l	1		; trames depuis le départ
texte_table	rs.l	1		; textes de la langue en cours
langue		rs.w	1
msg_num		rs.w	1		; texte affiché, -1 = aucun
camp		rs.l	1		; adresse du camp en cours
; Bateau en cours et viseur
pos_x		rs.w	1
pos_y		rs.w	1
dir		rs.w	1
num		rs.w	1
sauve_x		rs.w	1
sauve_y		rs.w	1
tir_num		rs.w	1		; bateau touché, 0 à 4
fin_vue		rs.w	1		; 1 = écran de fin
; Saisie
valeur		rs.w	1
joy_dir		rs.w	1
joy_delai	rs.w	1
feu_tenu	rs.w	1
feu_tourne	rs.w	1
clavier_dernier	rs.b	1		; dernier code lu
shift		rs.b	1
touche_tenue	rs.w	1
touche_delai	rs.w	1
nb_touches	rs.w	1
file_touches	rs.b	16
souris_brute	rs.w	1
souris_x	rs.w	1
souris_y	rs.w	1
souris_vue	rs.w	1		; trames restantes avant de cacher le pointeur
souris_mode	rs.w	1
souris_case	rs.w	1		; dernière case ou entrée sous la souris
souris_boutons	rs.w	1
clic_gauche	rs.w	1
clic_droit	rs.w	1
menu_y		rs.w	1
menu_pas	rs.w	1
menu_nb		rs.w	1
menu_choix	rs.w	1
menu_dessin	rs.l	1		; dessine l'entrée d0
menu_apres	rs.l	1		; dessine après les textes du menu, 0 = rien
au_titre	rs.w	1		; 0 = ESC revient au titre, 1 = titre, 2 = aide ou fenêtre des réglages
viseur_actif	rs.w	1
; Réglages : 0 = actif, 1 = coupé. Même ordre que textes_reglages.
reglages	rs.b	0
sans_musique	rs.w	1
sans_effets	rs.w	1
sans_mer	rs.w	1		; mer fixe
sans_tir	rs.w	1		; tirs et flammes fixes
; Records (voir records.asm)
rec_debut	rs.l	1		; horloge au début de la bataille
rec_long	rs.l	1		; longueur du fichier lu
rec_dos		rs.l	1
rec_nom		rs.l	1		; nom complet du fichier
rec_fenetre	rs.l	1
rec_neuves	rs.w	1		; dernières parties, pas encore sauvées
rec_page	rs.w	1
rec_lecteur	rs.w	1		; 0 = DF0:, 1 = DF1:, 2 = disque dur
; Ordinateur
ia_max		rs.w	1
ia_nb		rs.w	1
ia_dernier	rs.w	1		; dernière case touchée
ia_resultat	rs.w	1
alea		rs.l	1		; jamais nul
voix		rs.b	4*TAILLE_VOIX
; Réseau. modem_ouvre met à zéro de res_debut à res_fin.
res_debut	rs.b	0
res_etat	rs.w	1		; 1 = port série ouvert
res_ok		rs.w	1		; le modem a répondu OK
res_connecte	rs.w	1
res_perdu	rs.w	1		; liaison coupée
res_parti	rs.w	1		; l'adversaire est parti
res_encore	rs.w	1		; l'adversaire veut rejouer
res_fini	rs.w	1		; partie finie
res_confirme	rs.w	1		; 1 = le serveur comprend S
res_info	rs.w	1		; écran de fin : 1 = veut rejouer, 2 = parti
res_tete	rs.w	1		; file de réception
res_queue	rs.w	1
res_trames	rs.w	1		; temps sans octet
res_silence	rs.w	1
res_dans	rs.w	1		; 1 = dans une ligne
res_long	rs.w	1
res_pos_ok	rs.w	1
res_pos_connect	rs.w	1
res_pos_carrier	rs.w	1
res_s1		rs.b	1		; sommes de contrôle, lues aussi comme un mot
res_s2		rs.b	1
res_prochain	rs.b	1		; numéro de la prochaine ligne à envoyer
res_attendu	rs.b	1		; numéro de la prochaine ligne à recevoir
res_num		rs.b	2
res_demande	rs.w	1		; R envoyé, pas encore satisfait
res_nb		rs.w	1		; messages en attente
res_lu		rs.w	1
res_ecrit	rs.w	1
res_fin		rs.b	0
res_type	rs.w	1		; message attendu
res_pile	rs.l	1
res_raison	rs.w	1		; pourquoi la partie s'est arrêtée
res_choix	rs.w	1
nom_saisi	rs.w	1		; 1 = nom tapé par le joueur
champ_curseur	rs.w	1
vbr		rs.l	1		; base des vecteurs
sauve_vecteur	rs.l	1
res_code	rs.b	CODE_MAX+2
res_nom		rs.b	NOM_MAX+2
res_adverse	rs.b	NOM_MAX+2
res_adresse	rs.b	ADRESSE_MAX+1
res_msg		rs.b	MESSAGE_LONG
res_envoi	rs.b	32		; type, données, 0
res_ligne	rs.b	LIGNE_MAX+2
res_messages	rs.b	NB_MESSAGES*MESSAGE_LONG
res_sorties	rs.b	NB_SORTIES*32
res_file	rs.b	TAILLE_FILE
camp_joueur	rs.b	TAILLE_CAMP
camp_ordi	rs.b	TAILLE_CAMP
; Ce que l'ordinateur sait : 12 x 12 avec un bord à 0,
; index = (ligne + 1) * 12 + colonne + 1.
connu		rs.b	TAILLE_CONNU
candidats	rs.b	100
tampon		rs.b	64		; texte à compléter
touches		rs.b	64		; caractère de chaque touche, selon le clavier
touches_maj	rs.b	64		; avec SHIFT
police		rs.b	256*8		; Topaz 8, prise dans la ROM
TAILLE_VARS	rs.b	0
