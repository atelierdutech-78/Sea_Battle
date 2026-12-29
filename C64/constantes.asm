; --- Adresses ---
SCREEN      = $0400
COLOR       = $d800
CHARSET     = $3800
SPRITE      = $37c0         ; 64 octets, juste avant le jeu de caractères
PTR_SPRITE0 = SCREEN+$3f8
CHARROM     = $d000
PORT_CPU    = $01
MODE_CASSE  = $0291         ; $80 = bloque SHIFT + C=
VIC_D018    = $d018
BORDURE     = $d020
FOND        = $d021
VIC_D011    = $d011
SPR0_X      = $d000
SPR0_Y      = $d001
SPR_X_HAUT  = $d010
SPR_ACTIFS  = $d015
SPR_DOUBLE_Y = $d017
SPR_PRIORITE = $d01b
SPR_MULTI   = $d01c
SPR_DOUBLE_X = $d01d
SPR0_COUL   = $d027
SID         = $d400
SID_FREQ_LO = SID
SID_FREQ_HI = SID+1
SID_PULSE_HI = SID+3
SID_CTRL    = SID+4
SID_AD      = SID+5
SID_SR      = SID+6
SID_VOLUME  = SID+$18
VIC_RASTER  = $d012
TIMER_LO    = $dc04
TIMER_HI    = $dc05
HORLOGE     = $a2
NB_TOUCHES  = $c6           ; touches en attente dans le KERNAL
!ifndef GETIN {
GETIN       = $ffe4
}
!ifndef JOY2 {
JOY2        = $dc00         ; joystick port 2, bits à 0 = actifs
}

; --- Pointeurs en page zéro ---
SRC         = $fb           ; 2 octets
DST         = $fd           ; 2 octets
SON         = $04           ; 2 octets, lecture du son en cours
GRILLE      = $f7           ; 2 octets, flotte du camp en cours
TIRS        = $02           ; 2 octets, tirs reçus par le camp en cours
COUL        = $f9           ; 2 octets, pointeur couleur

; --- Couleurs ---
C_BLEU      = 6
C_BLEU_CLAIR = 14
C_GRIS_CLAIR = 15
C_JAUNE     = 7
C_CYAN      = 3
C_BLANC     = 1
C_ROUGE_CLAIR = 10

; --- Actions rendues par lit_action ---
ACT_RIEN    = 0
ACT_HAUT    = 1
ACT_BAS     = 2
ACT_GAUCHE  = 3
ACT_DROITE  = 4
ACT_VALIDE  = 5
ACT_TOURNE  = 6
ACT_HASARD  = 7
ACT_LIGNE   = 8             ; valeur = ligne 0-9
ACT_COLONNE = 9             ; valeur = colonne 0-9
ACT_HORIZ   = 10
ACT_VERT    = 11
ACT_QUITTE  = 12            ; touche STOP
ACT_FONCTION = 13           ; valeur = 1 à 5 pour F1, F2, F3, F5, F7, utilisée dans les menus

; --- Grilles 10 x 10, index = ligne * 10 + colonne ---
VARS        = $4000         ; 4 pages, mises à zéro au départ
FLOTTE_J    = VARS          ; 0 = vide, 1 à 5 = numéro du bateau
FLOTTE_O    = VARS+100
TIRS_J      = VARS+200      ; tirs reçus : 0 = pas joué, 1 = à l'eau, 2 = touché
TIRS_O      = VARS+300

; --- Bateaux placés : 5 du joueur, puis 5 de l'ordinateur ---
NB_BATEAUX  = 5
CAMP_JOUEUR = 0
CAMP_ORDI   = NB_BATEAUX    ; décalage dans les tables ci-dessous
bat_x       = VARS+$200
bat_y       = VARS+$20a
bat_dir     = VARS+$214     ; 0 = horizontal, 1 = vertical

; --- Bateau en cours de placement ---
camp        = VARS+$220
num         = VARS+$221     ; 0 à 4
pos_x       = VARS+$222
pos_y       = VARS+$223
dir         = VARS+$224
taille      = VARS+$225
pas         = VARS+$226
lim_x       = VARS+$227
lim_y       = VARS+$228

; --- Bateau à dessiner ---
des_num     = VARS+$230
des_x       = VARS+$231
des_y       = VARS+$232
des_dir     = VARS+$233
des_coul    = VARS+$234
reste       = VARS+$235
compteur    = VARS+$236

; --- Saisie et hasard ---
valeur      = VARS+$240     ; pour ACT_HORIZ et ACT_VERT : 0 = premier geste du feu
joy_dir     = VARS+$241     ; direction lue à la trame précédente
joy_delai   = VARS+$242
feu_tenu    = VARS+$243
feu_tourne  = VARS+$244     ; 1 = le feu tenu a servi à tourner
alea        = VARS+$245     ; 4 octets, jamais tous nuls après le premier appui

; --- Tirs ---
bat_reste   = VARS+$250     ; cases restantes par bateau, 0 = coulé
total       = VARS+$25a     ; cases restantes, à lire en total + camp
tir_num     = VARS+$260     ; bateau touché, 0 à 4
index       = VARS+$261
montre_tout = VARS+$262     ; 0 = ne montrer que les bateaux coulés

; --- Ordinateur ---
ia_case     = VARS+$265     ; index dans connu
ia_max      = VARS+$266     ; meilleure note
ia_nb       = VARS+$267     ; nombre de cases à cette note
ia_note     = VARS+$268
ia_essai    = VARS+$269
ia_voisine  = VARS+$26a
ia_dernier  = VARS+$26b     ; dernière case touchée
ia_resultat = VARS+$26c
sauve_x     = VARS+$26d     ; viseur du joueur
sauve_y     = VARS+$26e
; Ce que l'ordinateur sait : 12 x 12 avec un bord à 0,
; index = (ligne + 1) * 12 + colonne + 1.
connu       = VARS+$300
candidats   = VARS+$390     ; 100 octets
TAILLE_CONNU = 144

CONNU_EAU   = 1             ; 0 = pas joué
CONNU_TOUCHE = 2            ; touché, bateau pas encore coulé
CONNU_COULE = 3

; --- Écrans titre et fin ---
fin_vue     = VARS+$270     ; 0 = hors écran de fin, sinon camp montré + 1
texte_coul  = VARS+$271
nb_tirs     = VARS+$272
pile_titre  = VARS+$273     ; pointeur de pile pour revenir au titre
menu_debut  = VARS+$274     ; première entrée dans menu_lo et menu_hi
menu_nb     = VARS+$275
menu_choix  = VARS+$276
langue      = VARS+$277     ; numéro de la langue, voir langues.asm

; --- Son ---
son_num     = VARS+$278     ; dernier son lancé
son_actif   = VARS+$279
son_reste   = VARS+$27a     ; trames restantes de l'étape
son_haut    = VARS+$27b     ; octet haut de la fréquence
son_pente   = VARS+$27c     ; ajoutée à son_haut à chaque trame

SON_POSE    = 0
SON_REFUS   = 1
SON_EAU     = 2
SON_TOUCHE  = 3
SON_COULE   = 4
SON_GAGNE   = 5
SON_PERDU   = 6

; --- Bords ouverts (voir bords.asm) ---
viseur_x    = VARS+$280     ; copiés dans le VIC par l'interruption
viseur_y_vic = VARS+$281
viseur_actif = VARS+$282
bord_phase  = VARS+$283
bord_sale   = VARS+$284     ; trames restantes pour dessiner le message
bord_titre  = VARS+$285     ; sprites du titre montrés
bord_octet  = VARS+$286
bord_ancien = VARS+$287     ; 2 octets
bord_index  = VARS+$289
bord_decale = VARS+$28a
bord_long1  = VARS+$28b
bord_long2  = VARS+$28c
bord_debut2 = VARS+$28d
bord_total  = VARS+$28e
bord_min    = VARS+$28f
bord_nb     = VARS+$290
bord_marge  = VARS+$291

; --- Records (voir records.asm) ---
rec_debut   = VARS+$292     ; 3 octets : horloge au début de la bataille
rec_val     = VARS+$295     ; 3 octets
rec_min     = VARS+$298
rec_sec     = VARS+$299
rec_perdant = VARS+$29a
rec_neuves  = VARS+$29b     ; dernières parties, pas encore sauvées
rec_page    = VARS+$29c
rec_pile    = VARS+$29d     ; pointeur de pile pour revenir au tableau, 0 = ailleurs
rec_message = VARS+$29e
rec_charge  = VARS+$29f     ; 0 = sauver, 1 = charger
rec_ligne   = VARS+$2a0
rec_gagnees = VARS+$2a1
rec_base    = VARS+$2a2     ; 2 octets : début de la ligne à l'écran
rec_zero    = VARS+$2a4     ; caractère écrit pour un zéro de tête
rec_lecteur = VARS+$2a5     ; 8 ou 9
rec_ecart   = VARS+$2a6
rec_statut  = VARS+$2b0     ; réponse du lecteur, finie par 0
REC_STATUT_MAX = 32
REC         = $c000         ; image du fichier, 776 octets
REC_LU      = $c400         ; fichier lu, 1024 octets
REC_NEUF    = $c800         ; parties à remettre après le fichier lu

; --- Réseau : $4400 à $47FF ---
RES         = $4400
RES_NB_VARS = $20           ; variables remises à zéro à chaque appel
res_etat    = RES           ; $80 = appel en cours ou partie en réseau
res_connecte = RES+1
res_perdu   = RES+2         ; liaison coupée
res_parti   = RES+3         ; adversaire parti
res_fini    = RES+4         ; fin de partie reçue
res_encore  = RES+5         ; l'adversaire veut rejouer
res_tete    = RES+6         ; RES_FILE, écrit par la NMI
res_queue   = RES+7
res_dans    = RES+8         ; 1 = dans une ligne
res_long    = RES+9
res_attendu = RES+10        ; numéro de la prochaine ligne à recevoir
res_prochain = RES+11       ; numéro de la prochaine ligne à envoyer
res_demande = RES+12        ; 1 = ligne manquante déjà demandée
res_trames  = RES+13        ; trames depuis le dernier octet
res_silence = RES+14        ; secondes depuis le dernier octet
res_pos_connect = RES+15
res_pos_carrier = RES+16
res_nb      = RES+17        ; messages en attente
res_ecrit   = RES+18
res_lu      = RES+19
res_s1      = RES+20
res_s2      = RES+21
res_num     = RES+22
res_delai   = RES+23        ; 2 octets
nmi_ancien  = RES+25        ; 2 octets
res_info    = RES+27        ; message montré sur l'écran de fin
res_confirme = RES+28       ; 1 = le serveur comprend S

res_pile    = RES+$20       ; pointeur de pile pour revenir au menu réseau
res_raison  = RES+$21
res_choix   = RES+$22
res_essais  = RES+$23
res_place   = RES+$24
res_case    = RES+$25
res_type    = RES+$26
champ_long  = RES+$27
champ_max   = RES+$28
champ_curseur = RES+$29
champ_ecran = RES+$2a       ; 2 octets
nom_saisi   = RES+$2c       ; 0 = nom de départ, traduit avec la langue
champ_pos   = RES+$2d       ; caractères écrits sur la ligne ou les deux lignes
RES_NOM     = RES+$30       ; textes finis par 0
RES_ADVERSE = RES+$40
RES_CODE    = RES+$50
RES_MSG     = RES+$60       ; dernier message pris
RES_LIGNE   = RES+$80       ; ligne en réception
RES_DIT     = RES+$b0       ; ligne à envoyer : type, données, 0
RES_ADRESSE = RES+$d0       ; 47 caractères et 0
RES_SORTIE  = RES+$100      ; 4 dernières lignes envoyées
RES_MESSAGES = RES+$200     ; 12 messages de 20 octets
RES_FILE    = RES+$300      ; 256 octets reçus

TEXTES      = $4800         ; textes et grands titres de chaque langue

; --- Résultats rendus par tire ---
TIR_REFUSE  = 0
TIR_EAU     = 1
TIR_TOUCHE  = 2
TIR_COULE   = 3

CAR_TOUCHE  = 106
CAR_EAU     = 111
