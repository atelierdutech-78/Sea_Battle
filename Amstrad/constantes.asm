; =============================================
; Ports, vecteurs du système, constantes et variables
;
; Un sous-programme peut changer tous les registres, sauf s'il dit le contraire.
; Le jeu n'utilise ni exx ni ex af,af' : le système y garde ses valeurs.
; =============================================

; --- Vecteurs du système (firmware), les mêmes sur 464 et 6128 ---
KM_WAIT_CHAR    equ &BB06
KM_GET_TRANSLATE equ &BB2A
KM_GET_SHIFT    equ &BB30
KM_DISARM_BREAK equ &BB48
SCR_SET_MODE    equ &BC0E
SCR_SET_INK     equ &BC32
SCR_SET_BORDER  equ &BC38
CAS_NOISY       equ &BC6B
CAS_IN_OPEN     equ &BC77
CAS_IN_CLOSE    equ &BC7A
CAS_IN_ABANDON  equ &BC7D
CAS_IN_DIRECT   equ &BC83
CAS_OUT_OPEN    equ &BC8C
CAS_OUT_CLOSE   equ &BC8F
CAS_OUT_ABANDON equ &BC92
CAS_OUT_DIRECT  equ &BC98
KL_INIT_BACK    equ &BCCE
KL_FIND_COMMAND equ &BCD4
KL_L_ROM_ENABLE equ &B906
KL_ROM_RESTORE  equ &B90C
MC_WAIT_FLYBACK equ &BD19

; --- Écran : 25 rangées de 8 lignes de 80 octets, en &C000 ---
ECRAN           equ &C000
MSG_Y           equ 192         ; rangée 24 : montrée huit lignes plus bas dans les pages coupées
PLATEAU_X       equ 4           ; octets
PLATEAU_Y       equ 28          ; lignes
TITRE_Y         equ 0           ; titre du jeu, dans la bordure haute
SOUS_TITRE_Y    equ 8           ; nom de la page, adversaire ou résultat ; seules les lignes 0 à 15 sont montrées
PANNEAU_X       equ 48
PANNEAU_Y       equ 28
TRAIT_GAUCHE    equ &2A         ; mode 0 : point gauche au stylo 14, celui de la grille
TRAIT_PLEIN     equ &3F         ; les deux points au stylo 14
CONTOUR         equ 1           ; couleur de la bordure : bleu
CONTOUR_GA      equ &44         ; la même, pour le Gate Array
ROM_COUPEES     equ &8C         ; mode à ajouter
JAUNE           equ &F0         ; masques des stylos 1, 2 et 3 en mode 1
CYAN            equ &0F
BLANC           equ &FF

; --- Actions rendues par lit_action, le paramètre est dans valeur ---
ACT_RIEN        equ 0
ACT_HAUT        equ 1
ACT_BAS         equ 2
ACT_GAUCHE      equ 3
ACT_DROITE      equ 4
ACT_VALIDE      equ 5
ACT_TOURNE      equ 6
ACT_HASARD      equ 7
ACT_LIGNE       equ 8           ; valeur = ligne 0-9
ACT_COLONNE     equ 9           ; valeur = colonne 0-9
ACT_HORIZ       equ 10
ACT_VERT        equ 11
ACT_QUITTE      equ 12
ACT_FONCTION    equ 13          ; valeur = entrée du menu du titre, 0 à 5
FONCTION_REGLAGES equ 4
FONCTION_RECORDS equ 5

; --- Touches ---
T_CURS_HAUT     equ 0
T_CURS_DROITE   equ 1
T_CURS_BAS      equ 2
T_CURS_GAUCHE   equ 8
T_ENTER         equ 6
T_RETURN        equ 18
T_SHIFT         equ 21
T_ESPACE        equ 47
T_ESC           equ 66
T_DEL           equ 79
MAJUSCULE       equ 128         ; bit 7 : touche frappée avec SHIFT

; --- Règles ---
NB_BATEAUX      equ 5
CAMP_JOUEUR     equ 0
CAMP_ORDI       equ 1
TIR_REFUSE      equ 0
TIR_EAU         equ 1
TIR_TOUCHE      equ 2
TIR_COULE       equ 3
CONNU_EAU       equ 1           ; 0 = pas joué
CONNU_TOUCHE    equ 2           ; touché, bateau pas encore coulé
CONNU_COULE     equ 3
TAILLE_CONNU    equ 144

; --- Données d'un camp, à lire en décalage de son adresse ---
FLOTTE          equ 0           ; 100 cases : 0 = vide, 1 à 5 = numéro du bateau
TIRS            equ 100         ; 100 cases : 0 = pas joué, 1 = à l'eau, 2 = touché
BAT_X           equ 200
BAT_Y           equ 205
BAT_DIR         equ 210         ; 0 = horizontal, 1 = vertical
BAT_RESTE       equ 215         ; cases restantes, 0 = coulé
TOTAL           equ 220         ; cases restantes de la flotte
TAILLE_CAMP     equ 221

; --- Aspect d'un bateau, bits 5 et 6 d'une case de vue_bat ---
ASPECT_NORMAL   equ 0
ASPECT_PERMIS   equ 32
ASPECT_REFUSE   equ 64
ASPECT_EPAVE    equ 96

; --- Réseau ---
NOM_MAX         equ 8
ADRESSE_MAX     equ 47          ; deux lignes de 24, avec le curseur
CODE_MAX        equ 4
LIGNE_MAX       equ 48
MESSAGE_LONG    equ 20          ; place d'un message : type, données, 0
NB_MESSAGES     equ 12
NB_SORTIES      equ 4           ; lignes gardées pour un renvoi, 32 octets chacune

; --- Records, format commun avec le C64, l'Amiga et le PC ---
REC_MAX         equ 48
REC_ENTETE      equ 8
P_TAILLE        equ 16
TAILLE_REC      equ REC_ENTETE+REC_MAX*P_TAILLE
