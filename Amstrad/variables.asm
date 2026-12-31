; =============================================
; Variables, après le programme. Elles ne sont pas dans le fichier.
; =============================================

variables       equ $
; Pages entières : l'octet bas de l'adresse est nul.
masques         equ (variables+255)/256*256     ; points à garder sous un octet de mode 0
aspects         equ masques+256         ; quatre tables de couleurs, une par aspect
res_file        equ aspects+1024        ; octets reçus du port série
police          equ res_file+256        ; caractères 32 à 127, 8 octets chacun
petits          equ police+96*8         ; petite police : 8 lignes de 3 bits, codes 32 à 127
vue_bat         equ petits+96*8         ; 100 cases voulues : bateau et aspect
vue_marque      equ vue_bat+100         ; marque : raté, flamme, explosion
aff_bat         equ vue_marque+100      ; 100 cases montrées
aff_marque      equ aff_bat+100
camp_joueur     equ aff_marque+100
camp_ordi       equ camp_joueur+TAILLE_CAMP
; Ce que l'ordinateur sait : 12 x 12 avec un bord à 0,
; index = (ligne + 1) * 12 + colonne + 1.
connu           equ camp_ordi+TAILLE_CAMP
candidats       equ connu+TAILLE_CONNU
tampon_case     equ candidats+100       ; 64 octets
tampon          equ tampon_case+64      ; texte à compléter
tampon_texte    equ tampon+64           ; texte décompressé
tampon_disque   equ tampon_texte+64     ; 2048 octets pour le système
touches         equ tampon_disque+2048    ; caractère de chaque touche, selon le clavier
touches_maj     equ touches+80
clavier         equ touches_maj+80      ; état des 10 rangées
clavier_avant   equ clavier+10
file_touches    equ clavier_avant+10    ; 16 touches en attente
rec_image       equ file_touches+16     ; image exacte du fichier des records
rec_lu          equ rec_image+TAILLE_REC
rec_neuf        equ rec_lu+TAILLE_REC
res_messages    equ rec_neuf+REC_MAX*P_TAILLE
res_sorties     equ res_messages+NB_MESSAGES*MESSAGE_LONG
res_msg         equ res_sorties+NB_SORTIES*32   ; dernier message pris
res_envoi       equ res_msg+MESSAGE_LONG+4      ; type, données, 0
res_ligne       equ res_envoi+32
res_nom         equ res_ligne+LIGNE_MAX+2
res_adverse     equ res_nom+NOM_MAX+2
res_code        equ res_adverse+NOM_MAX+2
res_adresse     equ res_code+CODE_MAX+2
petites_vars    equ res_adresse+ADRESSE_MAX+1

; Un octet sauf mention contraire.
v               equ petites_vars
pile_depart     equ v                   ; 2
pile_titre      equ v+2                 ; 2
res_pile        equ v+4                 ; 2
sauve_vecteur   equ v+6                 ; 3 octets de &0038
tranche         equ v+9
rasters         equ v+10                ; 2 : table des six tranches
palette         equ v+12                ; 2 : 16 encres
palette_sale    equ v+14
bordure         equ v+15
eclair          equ v+16                ; trames restantes d'un éclair dans la bordure
mer_active      equ v+17
feu_actif       equ v+18
trames          equ v+19
horloge         equ v+20                ; 4 : trames depuis le départ
langue          equ v+24
texte_table     equ v+25                ; 2
couleur         equ v+27                ; masque du stylo en mode 1
petite_couleur  equ v+28                ; octet plein du stylo en mode 0
msg_num         equ v+29
camp            equ v+30                ; 2 : adresse du camp en cours
pos_x           equ v+32
pos_y           equ v+33
dir             equ v+34
num             equ v+35
sauve_x         equ v+36
sauve_y         equ v+37
tir_num         equ v+38                ; bateau touché, 0 à 4
viseur          equ v+39                ; case du viseur, 255 = caché
aff_viseur      equ v+40
valeur          equ v+41
joy_dir         equ v+42
joy_delai       equ v+43
feu_tenu        equ v+44
feu_tourne      equ v+45
touche_tenue    equ v+46
touche_delai    equ v+47
nb_touches      equ v+48
menu_y          equ v+49
menu_pas        equ v+50
menu_nb         equ v+51
menu_choix      equ v+52
menu_textes     equ v+53                ; 2
menu_dessin     equ v+55                ; 2 : appelée à chaque changement, 0 = rien
menu_apres      equ v+57                ; 2 : dessine après les textes, 0 = rien
au_titre        equ v+59                ; 1 = écran du titre, ESC ne quitte rien
reglages        equ v+60                ; 0 = actif, 1 = coupé
sans_musique    equ v+60
sans_effets     equ v+61
sans_mer        equ v+62
sans_tir        equ v+63
ia_max          equ v+64
ia_nb           equ v+65
ia_dernier      equ v+66
ia_resultat     equ v+67
ia_case         equ v+68
ia_note         equ v+69
ia_essai        equ v+70
alea            equ v+71                ; 4, jamais nuls
son_joue        equ v+75                ; 0 = silence, 1 = effet, 2 = musique
voix            equ v+76                ; trois voix de 12 octets
ay_mixeur       equ v+112
ay_bruit        equ v+113
panneau_etat    equ v+114               ; 5 : bateaux dessinés au tableau de bord
montre_tout     equ v+119
rec_debut       equ v+120               ; 4 : horloge au début de la bataille
rec_neuves      equ v+124
rec_page        equ v+125
rec_lecteur     equ v+126               ; 0 = A:, 1 = B:, 2 = cassette
rec_charge      equ v+127               ; 0 = sauver, 1 = charger
rec_message     equ v+128
rec_place_n     equ v+129
rec_y           equ v+130
rec_long        equ v+131               ; 2
disque_present  equ v+133
nom_saisi       equ v+134
champ_curseur   equ v+135
res_raison      equ v+136
res_choix       equ v+137
res_type        equ v+138
res_case        equ v+139
serie_type      equ v+140               ; 0 = absente, 1 = RS232C Amstrad, 2 = USIfAC
fin_camp        equ v+141
nb_tirs         equ v+142
compteur        equ v+143
dessin_x        equ v+144
dessin_y        equ v+145
eclair_encre    equ v+146
champ_x         equ v+147
champ_y         equ v+148
champ_max       equ v+149
champ_long      equ v+150
champ_adr       equ v+151               ; 2
fond_case       equ v+153               ; 0 = mer, 1 = noir
mot_logo        equ v+154
logo_langue     equ v+155
coupe           equ v+156               ; 1 = le titre est montré dans la bordure haute
coupe_non       equ v+157               ; 1 = image normale, avant de rendre la machine
coupe_table     equ v+158               ; 2 : prochains réglages du CRTC
; modem_ouvre met à zéro de res_etat à res_fin.
res_etat        equ v+160               ; 1 = port série ouvert
res_ok          equ v+161
res_connecte    equ v+162
res_perdu       equ v+163
res_parti       equ v+164
res_encore      equ v+165
res_fini        equ v+166
res_confirme    equ v+167
res_info        equ v+168
res_tete        equ v+169
res_queue       equ v+170
res_trames      equ v+171
res_silence     equ v+172
res_dans        equ v+173
res_long        equ v+174
res_pos_ok      equ v+175
res_pos_connect equ v+176
res_pos_carrier equ v+177
res_s1          equ v+178
res_s2          equ v+179
res_prochain    equ v+180
res_attendu     equ v+181
res_num         equ v+182
res_demande     equ v+183
res_nb          equ v+184
res_lu          equ v+185
res_ecrit       equ v+186
res_fin         equ v+187
rasters_trame   equ v+188               ; 2 : tranches de la trame en cours
fin_variables   equ v+192
        assert fin_variables<=&A600     ; AMSDOS garde sa mémoire à partir de &A6FC
