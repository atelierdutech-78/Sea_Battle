; Fichier produit par outils/langues.py. Ne pas le modifier à la main.

NB_LANGUES  = 5
LANGUE_DEPART = 1

; Numéro de chaque texte
T_TITRE = 0
T_LANGUE_TITRE = 1
T_LANGUE_BAS = 2
T_LANGUE_0 = 3
T_LANGUE_1 = 4
T_LANGUE_2 = 5
T_LANGUE_3 = 6
T_LANGUE_4 = 7
T_F1 = 8
T_F2 = 9
T_F3 = 10
T_F5 = 11
T_F7 = 12
T_TITRE_BAS = 13
T_AIDE_CLAVIER = 14
T_AIDE_CURSEURS = 15
T_AIDE_CASE = 16
T_AIDE_SHIFT = 17
T_AIDE_RETURN = 18
T_AIDE_ESPACE = 19
T_AIDE_R = 20
T_AIDE_STOP = 21
T_AIDE_F = 22
T_AIDE_JOYSTICK = 23
T_AIDE_DIRECTION = 24
T_AIDE_FEU = 25
T_AIDE_FEU_DIR = 26
T_AIDE_DEPLACE = 27
T_AIDE_CHOISIT = 28
T_AIDE_LIGNES = 29
T_AIDE_TIRE = 30
T_AIDE_TOURNE = 31
T_AIDE_HASARD = 32
T_AIDE_QUITTE = 33
T_AIDE_REGLES = 34
T_AIDE_REGLE_1 = 35
T_AIDE_REGLE_2 = 36
T_AIDE_BAS = 37
T_LEGENDE_PA = 38
T_LEGENDE_CR = 39
T_LEGENDE_SM = 40
T_LEGENDE_TO = 41
T_LEGENDE_EAU = 42
T_LEGENDE_TOUCHE = 43
T_LEGENDE_STOP = 44
T_PLACE_PA = 45
T_PLACE_CR = 46
T_PLACE_SM = 47
T_PLACE_TO = 48
T_REFUSE = 49
T_PRETE = 50
T_A_VOUS = 51
T_MA_FLOTTE = 52
T_DEJA = 53
T_TOUCHE = 54
T_COULE_PA = 55
T_COULE_CR = 56
T_COULE_SM = 57
T_COULE_TO = 58
T_EAU = 59
T_VISE = 60
T_O_EAU = 61
T_O_TOUCHE = 62
T_R_EAU = 63
T_R_VISE = 64
T_R_O_EAU = 65
T_R_O_TOUCHE = 66
T_O_COULE_PA = 67
T_O_COULE_CR = 68
T_O_COULE_SM = 69
T_O_COULE_TO = 70
T_GAGNE = 71
T_PERDU = 72
T_VUE_ORDI = 73
T_VUE_ADVERSE = 74
T_VUE_JOUEUR = 75
T_FIN = 76
T_NOM_DEFAUT = 77
T_MENU_BAS = 78
T_PARTI_MENU = 79
T_PERDUE = 80
T_CODE_FAUX = 81
T_PLEIN = 82
T_REFUS = 83
T_ECHEC = 84
T_MODEM = 85
T_SAISIE = 86
T_APPEL = 87
T_ATTENTE = 88
T_PARTI = 89
T_ENCORE = 90
T_RESEAU_TITRE = 91
T_HASARD = 92
T_CREER = 93
T_REJOINDRE = 94
T_NOM = 95
T_SERVEUR = 96
T_RETOUR = 97
T_DONNEZ = 98
T_CONTRE = 99
T_REC_TITRE = 100
T_REC_ENTETE = 101
T_REC_ORDI = 102
T_REC_GAGNE = 103
T_REC_PERDU = 104
T_REC_PARTIES = 105
T_REC_GAGNEES = 106
T_REC_PERDUES = 107
T_REC_SAUVE = 108
T_REC_CHARGE = 109
T_REC_PAGE = 110
T_REC_VIDE = 111
T_REC_BAS = 112
T_SAUVER_TITRE = 113
T_CHARGER_TITRE = 114
T_LECTEUR = 115
T_INSERE_1 = 116
T_INSERE_2 = 117
T_FICHIER = 118
T_PATIENTE = 119
T_CONFIRME = 120
T_EXISTE = 121
T_SAUVES = 122
T_CHARGES = 123
T_DISQUE_ERREUR = 124
T_ABSENT = 125
T_ABIME = 126

!ifndef SANS_TEXTES {
langue_lo:
    !byte <langue_en, <langue_fr, <langue_es, <langue_pt, <langue_it
langue_hi:
    !byte >langue_en, >langue_fr, >langue_es, >langue_pt, >langue_it
lettres_lo:
    !byte <lettres_en, <lettres_fr, <lettres_es, <lettres_pt, <lettres_it
lettres_hi:
    !byte >lettres_en, >lettres_fr, >lettres_es, >lettres_pt, >lettres_it

; --- EN ---
langue_en:
    !word en_titre
    !word en_langue_titre
    !word en_langue_bas
    !word en_langue_0
    !word en_langue_1
    !word en_langue_2
    !word en_langue_3
    !word en_langue_4
    !word en_f1
    !word en_f2
    !word en_f3
    !word en_f5
    !word en_f7
    !word en_titre_bas
    !word en_aide_clavier
    !word en_aide_curseurs
    !word en_aide_case
    !word en_aide_shift
    !word en_aide_return
    !word en_aide_espace
    !word en_aide_r
    !word en_aide_stop
    !word en_aide_f
    !word en_aide_joystick
    !word en_aide_direction
    !word en_aide_feu
    !word en_aide_feu_dir
    !word en_aide_deplace
    !word en_aide_choisit
    !word en_aide_lignes
    !word en_aide_tire
    !word en_aide_tourne
    !word en_aide_hasard
    !word en_aide_quitte
    !word en_aide_regles
    !word en_aide_regle_1
    !word en_aide_regle_2
    !word en_aide_bas
    !word en_legende_pa
    !word en_legende_cr
    !word en_legende_sm
    !word en_legende_to
    !word en_legende_eau
    !word en_legende_touche
    !word en_legende_stop
    !word en_place_pa
    !word en_place_cr
    !word en_place_sm
    !word en_place_to
    !word en_refuse
    !word en_prete
    !word en_a_vous
    !word en_ma_flotte
    !word en_deja
    !word en_touche
    !word en_coule_pa
    !word en_coule_cr
    !word en_coule_sm
    !word en_coule_to
    !word en_eau
    !word en_vise
    !word en_o_eau
    !word en_o_touche
    !word en_r_eau
    !word en_r_vise
    !word en_r_o_eau
    !word en_r_o_touche
    !word en_o_coule_pa
    !word en_o_coule_cr
    !word en_o_coule_sm
    !word en_o_coule_to
    !word en_gagne
    !word en_perdu
    !word en_vue_ordi
    !word en_vue_adverse
    !word en_vue_joueur
    !word en_fin
    !word en_nom_defaut
    !word en_menu_bas
    !word en_parti_menu
    !word en_perdue
    !word en_code_faux
    !word en_plein
    !word en_refus
    !word en_echec
    !word en_modem
    !word en_saisie
    !word en_appel
    !word en_attente
    !word en_parti
    !word en_encore
    !word en_reseau_titre
    !word en_hasard
    !word en_creer
    !word en_rejoindre
    !word en_nom
    !word en_serveur
    !word en_retour
    !word en_donnez
    !word en_contre
    !word en_rec_titre
    !word en_rec_entete
    !word en_rec_ordi
    !word en_rec_gagne
    !word en_rec_perdu
    !word en_rec_parties
    !word en_rec_gagnees
    !word en_rec_perdues
    !word en_rec_sauve
    !word en_rec_charge
    !word en_rec_page
    !word en_rec_vide
    !word en_rec_bas
    !word en_sauver_titre
    !word en_charger_titre
    !word en_lecteur
    !word en_insere_1
    !word en_insere_2
    !word en_fichier
    !word en_patiente
    !word en_confirme
    !word en_existe
    !word en_sauves
    !word en_charges
    !word en_disque_erreur
    !word en_absent
    !word en_abime
en_titre:
    !text "       SEA BATTLE       ", 0
en_langue_titre:
    !text "LANGUAGE  LANGUE  IDIOMA  LINGUA", 0
en_langue_bas:
    !text "W, S   RETURN = OK", 0
en_langue_0:
    !text "ENGLISH", 0
en_langue_1:
    !text "FRAN", 30, "AIS", 0
en_langue_2:
    !text "ESPA", 28, "OL", 0
en_langue_3:
    !text "PORTUGU", 31, "S", 0
en_langue_4:
    !text "ITALIANO", 0
en_f1:
    !text "F1  HELP", 0
en_f2:
    !text "F2  RECORDS", 0
en_f3:
    !text "F3  YOU VS THE COMPUTER", 0
en_f5:
    !text "F5  TWO PLAYERS ONLINE", 0
en_f7:
    !text "F7  LANGUAGE: ENGLISH", 0
en_titre_bas:
    !text "UP/W, DOWN/S: SELECT   RET, FIRE: OK", 0
en_aide_clavier:
    !text "KEYBOARD", 0
en_aide_curseurs:
    !text "CURSOR OR W A S D", 0
en_aide_case:
    !text "A-J, THEN 1-9, 0", 0
en_aide_shift:
    !text "SHIFT+A, SHIFT+D", 0
en_aide_return:
    !text "RETURN", 0
en_aide_espace:
    !text "SPACE", 0
en_aide_r:
    !text "R", 0
en_aide_stop:
    !text "STOP", 0
en_aide_f:
    !text "F1, F2, F3, F5, F7: TITLE MENU", 0
en_aide_joystick:
    !text "JOYSTICK PORT 2", 0
en_aide_direction:
    !text "DIRECTION", 0
en_aide_feu:
    !text "FIRE", 0
en_aide_feu_dir:
    !text "FIRE + DIRECTION", 0
en_aide_deplace:
    !text "MOVE", 0
en_aide_choisit:
    !text "CHOOSE A SQUARE", 0
en_aide_lignes:
    !text "ROWS A AND D", 0
en_aide_tire:
    !text "PLACE, FIRE", 0
en_aide_tourne:
    !text "TURN, OTHER VIEW", 0
en_aide_hasard:
    !text "RANDOM FLEET", 0
en_aide_quitte:
    !text "QUIT", 0
en_aide_regles:
    !text "RULES", 0
en_aide_regle_1:
    !text "SINK THE 5 SHIPS: 17 SQUARES.", 0
en_aide_regle_2:
    !text "HIT OR SUNK: YOU PLAY AGAIN.", 0
en_aide_bas:
    !text "RETURN: BACK TO TITLE", 0
en_legende_pa:
    !text "CARRIER    ", 0
en_legende_cr:
    !text "CRUISER ", 0
en_legende_sm:
    !text "SUBMARINES ", 0
en_legende_to:
    !text "DESTROYER ", 0
en_legende_eau:
    !text "MISS   ", 0
en_legende_touche:
    !text "HIT   ", 0
en_legende_stop:
    !text "STOP=BACK  ", 0
en_place_pa:
    !text "CARRIER RET=OK SPC=TURN R=RANDOM", 0
en_place_cr:
    !text "CRUISER RET=OK SPC=TURN R=RANDOM", 0
en_place_sm:
    !text "SUBMARINE RET=OK SPC=TURN R=RANDOM", 0
en_place_to:
    !text "DESTROYER RET=OK SPC=TURN R=RANDOM", 0
en_refuse:
    !text "IMPOSSIBLE: A SHIP IS ALREADY THERE", 0
en_prete:
    !text "FLEET READY   RET=CONFIRM   R=RANDOM", 0
en_a_vous:
    !text "YOUR TURN   RET=FIRE   SPC=MY FLEET", 0
en_ma_flotte:
    !text "MY FLEET   SPC=BACK TO SHOTS", 0
en_deja:
    !text "SQUARE ALREADY PLAYED", 0
en_touche:
    !text "HIT! PLAY AGAIN", 0
en_coule_pa:
    !text "CARRIER SUNK! PLAY AGAIN", 0
en_coule_cr:
    !text "CRUISER SUNK! PLAY AGAIN", 0
en_coule_sm:
    !text "SUBMARINE SUNK! PLAY AGAIN", 0
en_coule_to:
    !text "DESTROYER SUNK! PLAY AGAIN", 0
en_eau:
    !text "MISS! THE COMPUTER PLAYS", 0
en_vise:
    !text "THE COMPUTER IS AIMING AT YOUR FLEET", 0
en_o_eau:
    !text "    : THE COMPUTER MISSES", 0
en_o_touche:
    !text "    : THE COMPUTER HITS YOU!", 0
en_r_eau:
    !text "MISS! YOUR OPPONENT PLAYS", 0
en_r_vise:
    !text "OPPONENT'S TURN   STOP=QUIT", 0
en_r_o_eau:
    !text "    : YOUR OPPONENT MISSES", 0
en_r_o_touche:
    !text "    : YOUR OPPONENT HITS YOU!", 0
en_o_coule_pa:
    !text "    : YOUR CARRIER IS SUNK!", 0
en_o_coule_cr:
    !text "    : YOUR CRUISER IS SUNK!", 0
en_o_coule_sm:
    !text "    : YOUR SUBMARINE IS SUNK!", 0
en_o_coule_to:
    !text "    : YOUR DESTROYER IS SUNK!", 0
en_gagne:
    !text "  VICTORY! SHOTS: ", 0
en_perdu:
    !text "DEFEAT! ENEMY SHOTS: ", 0
en_vue_ordi:
    !text "COMPUTER'S FLEET      ", 0
en_vue_adverse:
    !text "OPPONENT'S FLEET      ", 0
en_vue_joueur:
    !text "YOUR FLEET            ", 0
en_fin:
    !text "RET=NEW GAME   SPC=OTHER FLEET", 0
en_nom_defaut:
    !text "PLAYER", 0
en_menu_bas:
    !text "UP/W, DOWN/S, RETURN   STOP=TITLE", 0
en_parti_menu:
    !text "THE OTHER PLAYER HAS LEFT", 0
en_perdue:
    !text "CONNECTION TO THE SERVER LOST", 0
en_code_faux:
    !text "THIS CODE DOES NOT EXIST", 0
en_plein:
    !text "SERVER FULL: TRY AGAIN LATER", 0
en_refus:
    !text "THE SERVER REFUSES THE REQUEST", 0
en_echec:
    !text "THE SERVER DOES NOT ANSWER", 0
en_modem:
    !text "NO MODEM: ACIA $DE00 REQUIRED", 0
en_saisie:
    !text "TYPE, DEL=ERASE, RETURN=CONFIRM", 0
en_appel:
    !text "CALLING THE SERVER...   STOP=CANCEL", 0
en_attente:
    !text "WAITING FOR OTHER PLAYER   STOP=MENU", 0
en_parti:
    !text "THE OTHER PLAYER LEFT   RET=MENU", 0
en_encore:
    !text "OPPONENT WANTS A REMATCH   RET=YES", 0
en_reseau_titre:
    !text "    TWO PLAYERS ONLINE", 0
en_hasard:
    !text "PLAY A RANDOM OPPONENT", 0
en_creer:
    !text "CREATE A PRIVATE GAME", 0
en_rejoindre:
    !text "JOIN WITH A CODE", 0
en_nom:
    !text "NAME:", 0
en_serveur:
    !text "SERV:", 0
en_retour:
    !text "BACK", 0
en_donnez:
    !text "GIVE THIS CODE TO YOUR OPPONENT:", 0
en_contre:
    !text "    VS", 0
en_rec_titre:
    !text "RECORDS", 0
en_rec_entete:
    !text "NO  AGAINST     RESULT    SHOTS TIME ", 0
en_rec_ordi:
    !text "COMPUTER", 0
en_rec_gagne:
    !text "WON", 0
en_rec_perdu:
    !text "LOST", 0
en_rec_parties:
    !text " GAMES   ", 0
en_rec_gagnees:
    !text " WON   ", 0
en_rec_perdues:
    !text " LOST", 0
en_rec_sauve:
    !text "S  SAVE", 0
en_rec_charge:
    !text "L  LOAD", 0
en_rec_page:
    !text "PAGE ", 0
en_rec_vide:
    !text "NO GAME YET", 0
en_rec_bas:
    !text "UP, DOWN: PAGE   STOP=BACK", 0
en_sauver_titre:
    !text "SAVE THE RECORDS", 0
en_charger_titre:
    !text "LOAD THE RECORDS", 0
en_lecteur:
    !text "DISK, DRIVE ", 0
en_insere_1:
    !text "INSERT YOUR SAVE DISK", 0
en_insere_2:
    !text "ALREADY FORMATTED, NOT THE GAME DISK", 0
en_fichier:
    !text "FILE: BN-RECORDS", 0
en_patiente:
    !text "PLEASE WAIT...", 0
en_confirme:
    !text "RETURN=OK   STOP=CANCEL", 0
en_existe:
    !text "FILE ALREADY THERE   RETURN=REPLACE", 0
en_sauves:
    !text "RECORDS SAVED", 0
en_charges:
    !text "RECORDS LOADED", 0
en_disque_erreur:
    !text "DISK ERROR", 0
en_absent:
    !text "NO RECORDS FILE ON THIS DISK", 0
en_abime:
    !text "THIS FILE IS DAMAGED", 0
lettres_en:
    !byte 32, 32, 32, 32, 32, 32, 32, 108, 226, 226, 225, 226, 226, 108, 226, 127, 32, 32, 32, 32, 32, 32, 32, 32
    !byte 32, 32, 32, 32, 32, 32, 32, 32, 226, 127, 225, 226, 126, 225, 98, 254, 32, 32, 32, 32, 32, 32, 32, 32
    !byte 32, 32, 32, 32, 32, 32, 32, 108, 98, 255, 225, 98, 98, 225, 32, 225, 32, 32, 32, 32, 32, 32, 32, 32
    !byte 32, 32, 32, 236, 226, 123, 255, 226, 123, 226, 236, 126, 226, 236, 126, 97, 32, 32, 236, 226, 126, 32, 32, 32
    !byte 32, 32, 32, 236, 226, 123, 252, 98, 97, 32, 97, 32, 32, 97, 32, 97, 32, 32, 236, 226, 32, 32, 32, 32
    !byte 32, 32, 32, 252, 98, 126, 97, 32, 97, 32, 97, 32, 32, 97, 32, 252, 98, 123, 252, 98, 123, 32, 32, 32

; --- FR ---
langue_fr:
    !word fr_titre
    !word fr_langue_titre
    !word fr_langue_bas
    !word fr_langue_0
    !word fr_langue_1
    !word fr_langue_2
    !word fr_langue_3
    !word fr_langue_4
    !word fr_f1
    !word fr_f2
    !word fr_f3
    !word fr_f5
    !word fr_f7
    !word fr_titre_bas
    !word fr_aide_clavier
    !word fr_aide_curseurs
    !word fr_aide_case
    !word fr_aide_shift
    !word fr_aide_return
    !word fr_aide_espace
    !word fr_aide_r
    !word fr_aide_stop
    !word fr_aide_f
    !word fr_aide_joystick
    !word fr_aide_direction
    !word fr_aide_feu
    !word fr_aide_feu_dir
    !word fr_aide_deplace
    !word fr_aide_choisit
    !word fr_aide_lignes
    !word fr_aide_tire
    !word fr_aide_tourne
    !word fr_aide_hasard
    !word fr_aide_quitte
    !word fr_aide_regles
    !word fr_aide_regle_1
    !word fr_aide_regle_2
    !word fr_aide_bas
    !word fr_legende_pa
    !word fr_legende_cr
    !word fr_legende_sm
    !word fr_legende_to
    !word fr_legende_eau
    !word fr_legende_touche
    !word fr_legende_stop
    !word fr_place_pa
    !word fr_place_cr
    !word fr_place_sm
    !word fr_place_to
    !word fr_refuse
    !word fr_prete
    !word fr_a_vous
    !word fr_ma_flotte
    !word fr_deja
    !word fr_touche
    !word fr_coule_pa
    !word fr_coule_cr
    !word fr_coule_sm
    !word fr_coule_to
    !word fr_eau
    !word fr_vise
    !word fr_o_eau
    !word fr_o_touche
    !word fr_r_eau
    !word fr_r_vise
    !word fr_r_o_eau
    !word fr_r_o_touche
    !word fr_o_coule_pa
    !word fr_o_coule_cr
    !word fr_o_coule_sm
    !word fr_o_coule_to
    !word fr_gagne
    !word fr_perdu
    !word fr_vue_ordi
    !word fr_vue_adverse
    !word fr_vue_joueur
    !word fr_fin
    !word fr_nom_defaut
    !word fr_menu_bas
    !word fr_parti_menu
    !word fr_perdue
    !word fr_code_faux
    !word fr_plein
    !word fr_refus
    !word fr_echec
    !word fr_modem
    !word fr_saisie
    !word fr_appel
    !word fr_attente
    !word fr_parti
    !word fr_encore
    !word fr_reseau_titre
    !word fr_hasard
    !word fr_creer
    !word fr_rejoindre
    !word fr_nom
    !word fr_serveur
    !word fr_retour
    !word fr_donnez
    !word fr_contre
    !word fr_rec_titre
    !word fr_rec_entete
    !word fr_rec_ordi
    !word fr_rec_gagne
    !word fr_rec_perdu
    !word fr_rec_parties
    !word fr_rec_gagnees
    !word fr_rec_perdues
    !word fr_rec_sauve
    !word fr_rec_charge
    !word fr_rec_page
    !word fr_rec_vide
    !word fr_rec_bas
    !word fr_sauver_titre
    !word fr_charger_titre
    !word fr_lecteur
    !word fr_insere_1
    !word fr_insere_2
    !word fr_fichier
    !word fr_patiente
    !word fr_confirme
    !word fr_existe
    !word fr_sauves
    !word fr_charges
    !word fr_disque_erreur
    !word fr_absent
    !word fr_abime
fr_titre:
    !text "   LA BATAILLE NAVALE   ", 0
fr_langue_titre:
    !text "LANGUAGE  LANGUE  IDIOMA  LINGUA", 0
fr_langue_bas:
    !text "W, S   RETURN = OK", 0
fr_langue_0:
    !text "ENGLISH", 0
fr_langue_1:
    !text "FRAN", 30, "AIS", 0
fr_langue_2:
    !text "ESPA", 28, "OL", 0
fr_langue_3:
    !text "PORTUGU", 31, "S", 0
fr_langue_4:
    !text "ITALIANO", 0
fr_f1:
    !text "F1  AIDE", 0
fr_f2:
    !text "F2  RECORDS", 0
fr_f3:
    !text "F3  VOUS CONTRE L'ORDINATEUR", 0
fr_f5:
    !text "F5  DEUX JOUEURS EN RESEAU", 0
fr_f7:
    !text "F7  LANGUE : FRAN", 30, "AIS", 0
fr_titre_bas:
    !text "HAUT/W, BAS/S : CHOISIR  RET, FEU : OK", 0
fr_aide_clavier:
    !text "CLAVIER", 0
fr_aide_curseurs:
    !text "CURSEURS, W A S D", 0
fr_aide_case:
    !text "A-J, PUIS 1-9, 0", 0
fr_aide_shift:
    !text "SHIFT+A, SHIFT+D", 0
fr_aide_return:
    !text "RETURN", 0
fr_aide_espace:
    !text "ESPACE", 0
fr_aide_r:
    !text "R", 0
fr_aide_stop:
    !text "STOP", 0
fr_aide_f:
    !text "F1, F2, F3, F5, F7 : MENU DU TITRE", 0
fr_aide_joystick:
    !text "JOYSTICK PORT 2", 0
fr_aide_direction:
    !text "DIRECTION", 0
fr_aide_feu:
    !text "FEU", 0
fr_aide_feu_dir:
    !text "FEU + DIRECTION", 0
fr_aide_deplace:
    !text "SE DEPLACER", 0
fr_aide_choisit:
    !text "CHOISIR UNE CASE", 0
fr_aide_lignes:
    !text "LIGNES A ET D", 0
fr_aide_tire:
    !text "POSER, TIRER", 0
fr_aide_tourne:
    !text "TOURNER, AUTRE VUE", 0
fr_aide_hasard:
    !text "FLOTTE AU HASARD", 0
fr_aide_quitte:
    !text "QUITTER", 0
fr_aide_regles:
    !text "REGLES", 0
fr_aide_regle_1:
    !text "COULEZ LES 5 BATEAUX : 17 CASES.", 0
fr_aide_regle_2:
    !text "TOUCHE OU COULE : VOUS REJOUEZ.", 0
fr_aide_bas:
    !text "RETURN : RETOUR AU TITRE", 0
fr_legende_pa:
    !text "PORTE-AVION", 0
fr_legende_cr:
    !text "CROISEUR", 0
fr_legende_sm:
    !text "SOUS-MARINS", 0
fr_legende_to:
    !text "TORPILLEUR", 0
fr_legende_eau:
    !text "A L'EAU", 0
fr_legende_touche:
    !text "TOUCHE", 0
fr_legende_stop:
    !text "STOP=RETOUR", 0
fr_place_pa:
    !text "PORTE-AVION RET=OK ESP=TOURNER R=HASARD", 0
fr_place_cr:
    !text "CROISEUR RET=OK ESP=TOURNER R=HASARD", 0
fr_place_sm:
    !text "SOUS-MARIN RET=OK ESP=TOURNER R=HASARD", 0
fr_place_to:
    !text "TORPILLEUR RET=OK ESP=TOURNER R=HASARD", 0
fr_refuse:
    !text "IMPOSSIBLE : UN BATEAU EST DEJA LA", 0
fr_prete:
    !text "FLOTTE PRETE   RET=VALIDER   R=HASARD", 0
fr_a_vous:
    !text "A VOUS   RET=TIRER   ESP=MA FLOTTE", 0
fr_ma_flotte:
    !text "MA FLOTTE   ESP=RETOUR AUX TIRS", 0
fr_deja:
    !text "CASE DEJA JOUEE", 0
fr_touche:
    !text "TOUCHE ! VOUS REJOUEZ", 0
fr_coule_pa:
    !text "PORTE-AVION COULE ! VOUS REJOUEZ", 0
fr_coule_cr:
    !text "CROISEUR COULE ! VOUS REJOUEZ", 0
fr_coule_sm:
    !text "SOUS-MARIN COULE ! VOUS REJOUEZ", 0
fr_coule_to:
    !text "TORPILLEUR COULE ! VOUS REJOUEZ", 0
fr_eau:
    !text "A L'EAU ! L'ORDINATEUR JOUE", 0
fr_vise:
    !text "L'ORDINATEUR VISE VOTRE FLOTTE", 0
fr_o_eau:
    !text "    : L'ORDINATEUR TIRE A L'EAU", 0
fr_o_touche:
    !text "    : L'ORDINATEUR VOUS TOUCHE !", 0
fr_r_eau:
    !text "A L'EAU ! L'ADVERSAIRE JOUE", 0
fr_r_vise:
    !text "TOUR DE L'ADVERSAIRE   STOP=QUITTER", 0
fr_r_o_eau:
    !text "    : L'ADVERSAIRE TIRE A L'EAU", 0
fr_r_o_touche:
    !text "    : L'ADVERSAIRE VOUS TOUCHE !", 0
fr_o_coule_pa:
    !text "    : VOTRE PORTE-AVION EST COULE !", 0
fr_o_coule_cr:
    !text "    : VOTRE CROISEUR EST COULE !", 0
fr_o_coule_sm:
    !text "    : VOTRE SOUS-MARIN EST COULE !", 0
fr_o_coule_to:
    !text "    : VOTRE TORPILLEUR EST COULE !", 0
fr_gagne:
    !text "   GAGNE ! TIRS : ", 0
fr_perdu:
    !text "PERDU ! TIRS RECUS : ", 0
fr_vue_ordi:
    !text "FLOTTE DE L'ORDINATEUR", 0
fr_vue_adverse:
    !text "FLOTTE DE L'ADVERSAIRE", 0
fr_vue_joueur:
    !text "VOTRE FLOTTE          ", 0
fr_fin:
    !text "RET=NOUVELLE PARTIE   ESP=AUTRE FLOTTE", 0
fr_nom_defaut:
    !text "JOUEUR", 0
fr_menu_bas:
    !text "HAUT/W, BAS/S, RETURN   STOP=TITRE", 0
fr_parti_menu:
    !text "L'AUTRE JOUEUR EST PARTI", 0
fr_perdue:
    !text "LIAISON AVEC LE SERVEUR PERDUE", 0
fr_code_faux:
    !text "CE CODE N'EXISTE PAS", 0
fr_plein:
    !text "SERVEUR PLEIN : ESSAYEZ PLUS TARD", 0
fr_refus:
    !text "LE SERVEUR REFUSE LA DEMANDE", 0
fr_echec:
    !text "LE SERVEUR NE REPOND PAS", 0
fr_modem:
    !text "MODEM ABSENT : ACIA $DE00 NECESSAIRE", 0
fr_saisie:
    !text "TAPEZ, DEL=EFFACER, RETURN=VALIDER", 0
fr_appel:
    !text "APPEL DU SERVEUR...   STOP=ANNULER", 0
fr_attente:
    !text "ATTENTE DE L'AUTRE JOUEUR   STOP=MENU", 0
fr_parti:
    !text "L'AUTRE JOUEUR EST PARTI   RET=MENU", 0
fr_encore:
    !text "L'AUTRE JOUEUR VEUT REJOUER   RET=OUI", 0
fr_reseau_titre:
    !text "  DEUX JOUEURS EN RESEAU", 0
fr_hasard:
    !text "JOUER AVEC UN JOUEUR AU HASARD", 0
fr_creer:
    !text "CREER UNE PARTIE PRIVEE", 0
fr_rejoindre:
    !text "REJOINDRE AVEC UN CODE", 0
fr_nom:
    !text "NOM :", 0
fr_serveur:
    !text "SERV :", 0
fr_retour:
    !text "RETOUR", 0
fr_donnez:
    !text "DONNEZ CE CODE A L'AUTRE JOUEUR :", 0
fr_contre:
    !text "CONTRE", 0
fr_rec_titre:
    !text "RECORDS", 0
fr_rec_entete:
    !text "NO  CONTRE      RESULTAT  TIRS  TEMPS", 0
fr_rec_ordi:
    !text "ORDINATEUR", 0
fr_rec_gagne:
    !text "GAGNE", 0
fr_rec_perdu:
    !text "PERDU", 0
fr_rec_parties:
    !text " PARTIES   ", 0
fr_rec_gagnees:
    !text " GAGNEES   ", 0
fr_rec_perdues:
    !text " PERDUES", 0
fr_rec_sauve:
    !text "S  SAUVER", 0
fr_rec_charge:
    !text "C  CHARGER", 0
fr_rec_page:
    !text "PAGE ", 0
fr_rec_vide:
    !text "AUCUNE PARTIE", 0
fr_rec_bas:
    !text "HAUT, BAS : PAGE   STOP=RETOUR", 0
fr_sauver_titre:
    !text "SAUVER LES RECORDS", 0
fr_charger_titre:
    !text "CHARGER LES RECORDS", 0
fr_lecteur:
    !text "DISQUETTE, LECTEUR ", 0
fr_insere_1:
    !text "INSEREZ VOTRE DISQUETTE DE SAUVEGARDE", 0
fr_insere_2:
    !text "DEJA FORMATEE, PAS CELLE DU JEU", 0
fr_fichier:
    !text "FICHIER : BN-RECORDS", 0
fr_patiente:
    !text "PATIENTEZ...", 0
fr_confirme:
    !text "RETURN=OK   STOP=ANNULER", 0
fr_existe:
    !text "FICHIER DEJA LA   RETURN=REMPLACER", 0
fr_sauves:
    !text "RECORDS SAUVES", 0
fr_charges:
    !text "RECORDS CHARGES", 0
fr_disque_erreur:
    !text "ERREUR DE DISQUETTE", 0
fr_absent:
    !text "PAS DE RECORDS SUR CETTE DISQUETTE", 0
fr_abime:
    !text "CE FICHIER EST ABIME", 0
lettres_fr:
    !byte 32, 236, 226, 123, 255, 226, 123, 226, 236, 126, 255, 226, 123, 251, 126, 97, 32, 32, 97, 32, 32, 236, 226, 126
    !byte 32, 236, 226, 123, 252, 98, 97, 32, 97, 32, 252, 98, 97, 225, 32, 97, 32, 32, 97, 32, 32, 236, 226, 32
    !byte 32, 252, 98, 126, 97, 32, 97, 32, 97, 32, 97, 32, 97, 254, 123, 252, 98, 123, 252, 98, 123, 252, 98, 123
    !byte 32, 32, 32, 252, 32, 97, 255, 226, 123, 97, 32, 97, 255, 226, 123, 97, 32, 32, 236, 226, 126, 32, 32, 32
    !byte 32, 32, 32, 97, 127, 97, 252, 98, 97, 97, 32, 97, 252, 98, 97, 97, 32, 32, 236, 226, 32, 32, 32, 32
    !byte 32, 32, 32, 97, 32, 97, 97, 32, 97, 124, 255, 32, 97, 32, 97, 252, 98, 123, 252, 98, 123, 32, 32, 32

; --- ES ---
langue_es:
    !word es_titre
    !word es_langue_titre
    !word es_langue_bas
    !word es_langue_0
    !word es_langue_1
    !word es_langue_2
    !word es_langue_3
    !word es_langue_4
    !word es_f1
    !word es_f2
    !word es_f3
    !word es_f5
    !word es_f7
    !word es_titre_bas
    !word es_aide_clavier
    !word es_aide_curseurs
    !word es_aide_case
    !word es_aide_shift
    !word es_aide_return
    !word es_aide_espace
    !word es_aide_r
    !word es_aide_stop
    !word es_aide_f
    !word es_aide_joystick
    !word es_aide_direction
    !word es_aide_feu
    !word es_aide_feu_dir
    !word es_aide_deplace
    !word es_aide_choisit
    !word es_aide_lignes
    !word es_aide_tire
    !word es_aide_tourne
    !word es_aide_hasard
    !word es_aide_quitte
    !word es_aide_regles
    !word es_aide_regle_1
    !word es_aide_regle_2
    !word es_aide_bas
    !word es_legende_pa
    !word es_legende_cr
    !word es_legende_sm
    !word es_legende_to
    !word es_legende_eau
    !word es_legende_touche
    !word es_legende_stop
    !word es_place_pa
    !word es_place_cr
    !word es_place_sm
    !word es_place_to
    !word es_refuse
    !word es_prete
    !word es_a_vous
    !word es_ma_flotte
    !word es_deja
    !word es_touche
    !word es_coule_pa
    !word es_coule_cr
    !word es_coule_sm
    !word es_coule_to
    !word es_eau
    !word es_vise
    !word es_o_eau
    !word es_o_touche
    !word es_r_eau
    !word es_r_vise
    !word es_r_o_eau
    !word es_r_o_touche
    !word es_o_coule_pa
    !word es_o_coule_cr
    !word es_o_coule_sm
    !word es_o_coule_to
    !word es_gagne
    !word es_perdu
    !word es_vue_ordi
    !word es_vue_adverse
    !word es_vue_joueur
    !word es_fin
    !word es_nom_defaut
    !word es_menu_bas
    !word es_parti_menu
    !word es_perdue
    !word es_code_faux
    !word es_plein
    !word es_refus
    !word es_echec
    !word es_modem
    !word es_saisie
    !word es_appel
    !word es_attente
    !word es_parti
    !word es_encore
    !word es_reseau_titre
    !word es_hasard
    !word es_creer
    !word es_rejoindre
    !word es_nom
    !word es_serveur
    !word es_retour
    !word es_donnez
    !word es_contre
    !word es_rec_titre
    !word es_rec_entete
    !word es_rec_ordi
    !word es_rec_gagne
    !word es_rec_perdu
    !word es_rec_parties
    !word es_rec_gagnees
    !word es_rec_perdues
    !word es_rec_sauve
    !word es_rec_charge
    !word es_rec_page
    !word es_rec_vide
    !word es_rec_bas
    !word es_sauver_titre
    !word es_charger_titre
    !word es_lecteur
    !word es_insere_1
    !word es_insere_2
    !word es_fichier
    !word es_patiente
    !word es_confirme
    !word es_existe
    !word es_sauves
    !word es_charges
    !word es_disque_erreur
    !word es_absent
    !word es_abime
es_titre:
    !text "     BATALLA NAVAL      ", 0
es_langue_titre:
    !text "LANGUAGE  LANGUE  IDIOMA  LINGUA", 0
es_langue_bas:
    !text "W, S   RETURN = OK", 0
es_langue_0:
    !text "ENGLISH", 0
es_langue_1:
    !text "FRAN", 30, "AIS", 0
es_langue_2:
    !text "ESPA", 28, "OL", 0
es_langue_3:
    !text "PORTUGU", 31, "S", 0
es_langue_4:
    !text "ITALIANO", 0
es_f1:
    !text "F1  AYUDA", 0
es_f2:
    !text "F2  RECORDS", 0
es_f3:
    !text "F3  JUGAR CONTRA EL ORDENADOR", 0
es_f5:
    !text "F5  DOS JUGADORES EN RED", 0
es_f7:
    !text "F7  IDIOMA: ESPA", 28, "OL", 0
es_titre_bas:
    !text "ARRIBA/W ABAJO/S: ELEGIR  RETURN: OK", 0
es_aide_clavier:
    !text "TECLADO", 0
es_aide_curseurs:
    !text "CURSOR O W A S D", 0
es_aide_case:
    !text "A-J, Y 1-9, 0", 0
es_aide_shift:
    !text "SHIFT+A, SHIFT+D", 0
es_aide_return:
    !text "RETURN", 0
es_aide_espace:
    !text "ESPACIO", 0
es_aide_r:
    !text "R", 0
es_aide_stop:
    !text "STOP", 0
es_aide_f:
    !text "F1, F2, F3, F5, F7: MENU DE INICIO", 0
es_aide_joystick:
    !text "JOYSTICK PUERTO 2", 0
es_aide_direction:
    !text "DIRECCION", 0
es_aide_feu:
    !text "FUEGO", 0
es_aide_feu_dir:
    !text "FUEGO + DIRECCION", 0
es_aide_deplace:
    !text "MOVERSE", 0
es_aide_choisit:
    !text "ELEGIR CASILLA", 0
es_aide_lignes:
    !text "FILAS A Y D", 0
es_aide_tire:
    !text "COLOCAR, DISPARAR", 0
es_aide_tourne:
    !text "GIRAR, OTRA VISTA", 0
es_aide_hasard:
    !text "FLOTA AL AZAR", 0
es_aide_quitte:
    !text "SALIR", 0
es_aide_regles:
    !text "REGLAS", 0
es_aide_regle_1:
    !text "HUNDE LOS 5 BARCOS: 17 CASILLAS.", 0
es_aide_regle_2:
    !text "TOCADO O HUNDIDO: JUEGAS OTRA VEZ.", 0
es_aide_bas:
    !text "RETURN: VOLVER AL INICIO", 0
es_legende_pa:
    !text "PORTAAVIONES", 0
es_legende_cr:
    !text "CRUCERO ", 0
es_legende_sm:
    !text "SUBMARINOS ", 0
es_legende_to:
    !text "TORPEDERO ", 0
es_legende_eau:
    !text "AGUA   ", 0
es_legende_touche:
    !text "TOCADO", 0
es_legende_stop:
    !text "STOP=VOLVER", 0
es_place_pa:
    !text "PORTAAVIONES RET=OK ESP=GIRAR R=AZAR", 0
es_place_cr:
    !text "CRUCERO RET=OK ESP=GIRAR R=AZAR", 0
es_place_sm:
    !text "SUBMARINO RET=OK ESP=GIRAR R=AZAR", 0
es_place_to:
    !text "TORPEDERO RET=OK ESP=GIRAR R=AZAR", 0
es_refuse:
    !text "IMPOSIBLE: YA HAY UN BARCO AHI", 0
es_prete:
    !text "FLOTA LISTA   RET=ACEPTAR   R=AZAR", 0
es_a_vous:
    !text "TU TURNO   RET=DISPARAR   ESP=MI FLOTA", 0
es_ma_flotte:
    !text "MI FLOTA   ESP=VOLVER A LOS TIROS", 0
es_deja:
    !text "CASILLA YA JUGADA", 0
es_touche:
    !text "TOCADO! JUEGAS OTRA VEZ", 0
es_coule_pa:
    !text "PORTAAVIONES HUNDIDO! JUEGAS OTRA VEZ", 0
es_coule_cr:
    !text "CRUCERO HUNDIDO! JUEGAS OTRA VEZ", 0
es_coule_sm:
    !text "SUBMARINO HUNDIDO! JUEGAS OTRA VEZ", 0
es_coule_to:
    !text "TORPEDERO HUNDIDO! JUEGAS OTRA VEZ", 0
es_eau:
    !text "AGUA! JUEGA EL ORDENADOR", 0
es_vise:
    !text "EL ORDENADOR APUNTA A TU FLOTA", 0
es_o_eau:
    !text "    : EL ORDENADOR FALLA", 0
es_o_touche:
    !text "    : EL ORDENADOR TE DA!", 0
es_r_eau:
    !text "AGUA! JUEGA EL RIVAL", 0
es_r_vise:
    !text "TURNO DEL RIVAL   STOP=SALIR", 0
es_r_o_eau:
    !text "    : EL RIVAL FALLA", 0
es_r_o_touche:
    !text "    : EL RIVAL TE DA!", 0
es_o_coule_pa:
    !text "    : TU PORTAAVIONES ESTA HUNDIDO!", 0
es_o_coule_cr:
    !text "    : TU CRUCERO ESTA HUNDIDO!", 0
es_o_coule_sm:
    !text "    : TU SUBMARINO ESTA HUNDIDO!", 0
es_o_coule_to:
    !text "    : TU TORPEDERO ESTA HUNDIDO!", 0
es_gagne:
    !text "  GANAS! TUS TIROS: ", 0
es_perdu:
    !text "PIERDES! RECIBIDOS: ", 0
es_vue_ordi:
    !text "FLOTA DEL ORDENADOR   ", 0
es_vue_adverse:
    !text "FLOTA DEL RIVAL       ", 0
es_vue_joueur:
    !text "TU FLOTA              ", 0
es_fin:
    !text "RET=NUEVA PARTIDA   ESP=OTRA FLOTA", 0
es_nom_defaut:
    !text "JUGADOR", 0
es_menu_bas:
    !text "ARRIBA/W ABAJO/S RETURN   STOP=INICIO", 0
es_parti_menu:
    !text "EL OTRO JUGADOR SE HA IDO", 0
es_perdue:
    !text "CONEXION CON EL SERVIDOR PERDIDA", 0
es_code_faux:
    !text "ESTE CODIGO NO EXISTE", 0
es_plein:
    !text "SERVIDOR LLENO: PRUEBA MAS TARDE", 0
es_refus:
    !text "EL SERVIDOR RECHAZA LA PETICION", 0
es_echec:
    !text "EL SERVIDOR NO RESPONDE", 0
es_modem:
    !text "SIN MODEM: SE NECESITA ACIA $DE00", 0
es_saisie:
    !text "ESCRIBE, DEL=BORRAR, RETURN=ACEPTAR", 0
es_appel:
    !text "LLAMANDO AL SERVIDOR...   STOP=ANULAR", 0
es_attente:
    !text "ESPERANDO AL RIVAL   STOP=MENU", 0
es_parti:
    !text "EL RIVAL SE HA IDO   RET=MENU", 0
es_encore:
    !text "EL RIVAL QUIERE REVANCHA   RET=SI", 0
es_reseau_titre:
    !text "   DOS JUGADORES EN RED", 0
es_hasard:
    !text "JUGAR CON UN RIVAL AL AZAR", 0
es_creer:
    !text "CREAR UNA PARTIDA PRIVADA", 0
es_rejoindre:
    !text "UNIRSE CON UN CODIGO", 0
es_nom:
    !text "NICK:", 0
es_serveur:
    !text "SERV:", 0
es_retour:
    !text "VOLVER", 0
es_donnez:
    !text "   DA ESTE CODIGO A TU RIVAL:", 0
es_contre:
    !text "CONTRA", 0
es_rec_titre:
    !text "RECORDS", 0
es_rec_entete:
    !text "NO  CONTRA      RESULTADO TIROS TIEMPO", 0
es_rec_ordi:
    !text "ORDENADOR", 0
es_rec_gagne:
    !text "GANADA", 0
es_rec_perdu:
    !text "PERDIDA", 0
es_rec_parties:
    !text " PARTIDAS   ", 0
es_rec_gagnees:
    !text " GANADAS   ", 0
es_rec_perdues:
    !text " PERDIDAS", 0
es_rec_sauve:
    !text "S  GUARDAR", 0
es_rec_charge:
    !text "C  CARGAR", 0
es_rec_page:
    !text "PAGINA ", 0
es_rec_vide:
    !text "NINGUNA PARTIDA", 0
es_rec_bas:
    !text "ARRIBA, ABAJO: PAGINA   STOP=VOLVER", 0
es_sauver_titre:
    !text "GUARDAR LOS RECORDS", 0
es_charger_titre:
    !text "CARGAR LOS RECORDS", 0
es_lecteur:
    !text "DISCO, UNIDAD ", 0
es_insere_1:
    !text "INSERTA TU DISCO DE GUARDADO", 0
es_insere_2:
    !text "YA FORMATEADO, NO EL DEL JUEGO", 0
es_fichier:
    !text "ARCHIVO: BN-RECORDS", 0
es_patiente:
    !text "ESPERA...", 0
es_confirme:
    !text "RETURN=OK   STOP=ANULAR", 0
es_existe:
    !text "YA EXISTE   RETURN=REEMPLAZAR", 0
es_sauves:
    !text "RECORDS GUARDADOS", 0
es_charges:
    !text "RECORDS CARGADOS", 0
es_disque_erreur:
    !text "ERROR DE DISCO", 0
es_absent:
    !text "NO HAY RECORDS EN ESTE DISCO", 0
es_abime:
    !text "ESTE ARCHIVO ESTA DA", 28, "ADO", 0
lettres_es:
    !byte 32, 225, 226, 127, 108, 226, 127, 124, 251, 226, 108, 226, 127, 225, 32, 32, 225, 32, 32, 108, 226, 127, 32, 32
    !byte 32, 225, 226, 127, 225, 98, 254, 32, 225, 32, 225, 98, 254, 225, 32, 32, 225, 32, 32, 225, 98, 254, 32, 32
    !byte 32, 225, 98, 255, 225, 32, 225, 32, 225, 32, 225, 32, 225, 225, 98, 98, 225, 98, 98, 225, 32, 225, 32, 32
    !byte 32, 32, 32, 32, 225, 123, 225, 108, 226, 127, 225, 32, 225, 108, 226, 127, 225, 32, 32, 32, 32, 32, 32, 32
    !byte 32, 32, 32, 32, 225, 124, 254, 225, 98, 254, 225, 32, 225, 225, 98, 254, 225, 32, 32, 32, 32, 32, 32, 32
    !byte 32, 32, 32, 32, 225, 32, 225, 225, 32, 225, 32, 127, 126, 225, 32, 225, 225, 98, 98, 32, 32, 32, 32, 32

; --- PT ---
langue_pt:
    !word pt_titre
    !word pt_langue_titre
    !word pt_langue_bas
    !word pt_langue_0
    !word pt_langue_1
    !word pt_langue_2
    !word pt_langue_3
    !word pt_langue_4
    !word pt_f1
    !word pt_f2
    !word pt_f3
    !word pt_f5
    !word pt_f7
    !word pt_titre_bas
    !word pt_aide_clavier
    !word pt_aide_curseurs
    !word pt_aide_case
    !word pt_aide_shift
    !word pt_aide_return
    !word pt_aide_espace
    !word pt_aide_r
    !word pt_aide_stop
    !word pt_aide_f
    !word pt_aide_joystick
    !word pt_aide_direction
    !word pt_aide_feu
    !word pt_aide_feu_dir
    !word pt_aide_deplace
    !word pt_aide_choisit
    !word pt_aide_lignes
    !word pt_aide_tire
    !word pt_aide_tourne
    !word pt_aide_hasard
    !word pt_aide_quitte
    !word pt_aide_regles
    !word pt_aide_regle_1
    !word pt_aide_regle_2
    !word pt_aide_bas
    !word pt_legende_pa
    !word pt_legende_cr
    !word pt_legende_sm
    !word pt_legende_to
    !word pt_legende_eau
    !word pt_legende_touche
    !word pt_legende_stop
    !word pt_place_pa
    !word pt_place_cr
    !word pt_place_sm
    !word pt_place_to
    !word pt_refuse
    !word pt_prete
    !word pt_a_vous
    !word pt_ma_flotte
    !word pt_deja
    !word pt_touche
    !word pt_coule_pa
    !word pt_coule_cr
    !word pt_coule_sm
    !word pt_coule_to
    !word pt_eau
    !word pt_vise
    !word pt_o_eau
    !word pt_o_touche
    !word pt_r_eau
    !word pt_r_vise
    !word pt_r_o_eau
    !word pt_r_o_touche
    !word pt_o_coule_pa
    !word pt_o_coule_cr
    !word pt_o_coule_sm
    !word pt_o_coule_to
    !word pt_gagne
    !word pt_perdu
    !word pt_vue_ordi
    !word pt_vue_adverse
    !word pt_vue_joueur
    !word pt_fin
    !word pt_nom_defaut
    !word pt_menu_bas
    !word pt_parti_menu
    !word pt_perdue
    !word pt_code_faux
    !word pt_plein
    !word pt_refus
    !word pt_echec
    !word pt_modem
    !word pt_saisie
    !word pt_appel
    !word pt_attente
    !word pt_parti
    !word pt_encore
    !word pt_reseau_titre
    !word pt_hasard
    !word pt_creer
    !word pt_rejoindre
    !word pt_nom
    !word pt_serveur
    !word pt_retour
    !word pt_donnez
    !word pt_contre
    !word pt_rec_titre
    !word pt_rec_entete
    !word pt_rec_ordi
    !word pt_rec_gagne
    !word pt_rec_perdu
    !word pt_rec_parties
    !word pt_rec_gagnees
    !word pt_rec_perdues
    !word pt_rec_sauve
    !word pt_rec_charge
    !word pt_rec_page
    !word pt_rec_vide
    !word pt_rec_bas
    !word pt_sauver_titre
    !word pt_charger_titre
    !word pt_lecteur
    !word pt_insere_1
    !word pt_insere_2
    !word pt_fichier
    !word pt_patiente
    !word pt_confirme
    !word pt_existe
    !word pt_sauves
    !word pt_charges
    !word pt_disque_erreur
    !word pt_absent
    !word pt_abime
pt_titre:
    !text "     BATALHA NAVAL      ", 0
pt_langue_titre:
    !text "LANGUAGE  LANGUE  IDIOMA  LINGUA", 0
pt_langue_bas:
    !text "W, S   RETURN = OK", 0
pt_langue_0:
    !text "ENGLISH", 0
pt_langue_1:
    !text "FRAN", 30, "AIS", 0
pt_langue_2:
    !text "ESPA", 28, "OL", 0
pt_langue_3:
    !text "PORTUGU", 31, "S", 0
pt_langue_4:
    !text "ITALIANO", 0
pt_f1:
    !text "F1  AJUDA", 0
pt_f2:
    !text "F2  RECORDES", 0
pt_f3:
    !text "F3  JOGAR CONTRA O COMPUTADOR", 0
pt_f5:
    !text "F5  DOIS JOGADORES EM REDE", 0
pt_f7:
    !text "F7  IDIOMA: PORTUGU", 31, "S", 0
pt_titre_bas:
    !text "CIMA/W BAIXO/S: ESCOLHER  RETURN: OK", 0
pt_aide_clavier:
    !text "TECLADO", 0
pt_aide_curseurs:
    !text "CURSOR OU W A S D", 0
pt_aide_case:
    !text "A-J, E 1-9, 0", 0
pt_aide_shift:
    !text "SHIFT+A, SHIFT+D", 0
pt_aide_return:
    !text "RETURN", 0
pt_aide_espace:
    !text "ESPA", 30, "O", 0
pt_aide_r:
    !text "R", 0
pt_aide_stop:
    !text "STOP", 0
pt_aide_f:
    !text "F1, F2, F3, F5, F7: MENU INICIAL", 0
pt_aide_joystick:
    !text "JOYSTICK PORTA 2", 0
pt_aide_direction:
    !text "DIRECAO", 0
pt_aide_feu:
    !text "FOGO", 0
pt_aide_feu_dir:
    !text "FOGO + DIRECAO", 0
pt_aide_deplace:
    !text "MOVER", 0
pt_aide_choisit:
    !text "ESCOLHER CASA", 0
pt_aide_lignes:
    !text "LINHAS A E D", 0
pt_aide_tire:
    !text "COLOCAR, ATIRAR", 0
pt_aide_tourne:
    !text "GIRAR, OUTRA VISTA", 0
pt_aide_hasard:
    !text "FROTA AO ACASO", 0
pt_aide_quitte:
    !text "SAIR", 0
pt_aide_regles:
    !text "REGRAS", 0
pt_aide_regle_1:
    !text "AFUNDE OS 5 NAVIOS: 17 CASAS.", 0
pt_aide_regle_2:
    !text "ACERTO OU AFUNDADO: JOGUE DE NOVO.", 0
pt_aide_bas:
    !text "RETURN: VOLTAR AO INICIO", 0
pt_legende_pa:
    !text "PORTA-AVIOES", 0
pt_legende_cr:
    !text "CRUZADOR", 0
pt_legende_sm:
    !text "SUBMARINOS ", 0
pt_legende_to:
    !text "TORPEDEIRO", 0
pt_legende_eau:
    !text "AGUA   ", 0
pt_legende_touche:
    !text "ACERTO", 0
pt_legende_stop:
    !text "STOP=VOLTAR", 0
pt_place_pa:
    !text "PORTA-AVIOES RET=OK ESP=GIRAR R=SORTEAR", 0
pt_place_cr:
    !text "CRUZADOR RET=OK ESP=GIRAR R=SORTEAR", 0
pt_place_sm:
    !text "SUBMARINO RET=OK ESP=GIRAR R=SORTEAR", 0
pt_place_to:
    !text "TORPEDEIRO RET=OK ESP=GIRAR R=SORTEAR", 0
pt_refuse:
    !text "IMPOSSIVEL: JA HA UM NAVIO AI", 0
pt_prete:
    !text "FROTA PRONTA   RET=ACEITAR   R=SORTEAR", 0
pt_a_vous:
    !text "SUA VEZ   RET=ATIRAR   ESP=MINHA FROTA", 0
pt_ma_flotte:
    !text "MINHA FROTA   ESP=VOLTAR AOS TIROS", 0
pt_deja:
    !text "CASA JA JOGADA", 0
pt_touche:
    !text "ACERTOU! JOGUE DE NOVO", 0
pt_coule_pa:
    !text "PORTA-AVIOES AFUNDADO! JOGUE DE NOVO", 0
pt_coule_cr:
    !text "CRUZADOR AFUNDADO! JOGUE DE NOVO", 0
pt_coule_sm:
    !text "SUBMARINO AFUNDADO! JOGUE DE NOVO", 0
pt_coule_to:
    !text "TORPEDEIRO AFUNDADO! JOGUE DE NOVO", 0
pt_eau:
    !text "AGUA! JOGA O COMPUTADOR", 0
pt_vise:
    !text "O COMPUTADOR MIRA A SUA FROTA", 0
pt_o_eau:
    !text "    : O COMPUTADOR ERRA", 0
pt_o_touche:
    !text "    : O COMPUTADOR ACERTOU!", 0
pt_r_eau:
    !text "AGUA! JOGA O ADVERSARIO", 0
pt_r_vise:
    !text "VEZ DO ADVERSARIO   STOP=SAIR", 0
pt_r_o_eau:
    !text "    : O ADVERSARIO ERRA", 0
pt_r_o_touche:
    !text "    : O ADVERSARIO ACERTOU!", 0
pt_o_coule_pa:
    !text "    : SEU PORTA-AVIOES AFUNDOU!", 0
pt_o_coule_cr:
    !text "    : SEU CRUZADOR AFUNDOU!", 0
pt_o_coule_sm:
    !text "    : SEU SUBMARINO AFUNDOU!", 0
pt_o_coule_to:
    !text "    : SEU TORPEDEIRO AFUNDOU!", 0
pt_gagne:
    !text "  VITORIA! TIROS: ", 0
pt_perdu:
    !text "DERROTA! RECEBIDOS: ", 0
pt_vue_ordi:
    !text "FROTA DO COMPUTADOR   ", 0
pt_vue_adverse:
    !text "FROTA DO ADVERSARIO   ", 0
pt_vue_joueur:
    !text "SUA FROTA             ", 0
pt_fin:
    !text "RET=NOVO JOGO   ESP=OUTRA FROTA", 0
pt_nom_defaut:
    !text "JOGADOR", 0
pt_menu_bas:
    !text "CIMA/W BAIXO/S RETURN   STOP=INICIO", 0
pt_parti_menu:
    !text "O OUTRO JOGADOR SAIU", 0
pt_perdue:
    !text "CONEXAO COM O SERVIDOR PERDIDA", 0
pt_code_faux:
    !text "ESTE CODIGO NAO EXISTE", 0
pt_plein:
    !text "SERVIDOR CHEIO: TENTE MAIS TARDE", 0
pt_refus:
    !text "O SERVIDOR RECUSA O PEDIDO", 0
pt_echec:
    !text "O SERVIDOR NAO RESPONDE", 0
pt_modem:
    !text "SEM MODEM: PRECISA DE ACIA $DE00", 0
pt_saisie:
    !text "DIGITE, DEL=APAGAR, RETURN=ACEITAR", 0
pt_appel:
    !text "CHAMANDO O SERVIDOR...   STOP=ANULAR", 0
pt_attente:
    !text "ESPERANDO O ADVERSARIO   STOP=MENU", 0
pt_parti:
    !text "O ADVERSARIO SAIU   RET=MENU", 0
pt_encore:
    !text "ADVERSARIO QUER REVANCHE   RET=SIM", 0
pt_reseau_titre:
    !text "  DOIS JOGADORES EM REDE", 0
pt_hasard:
    !text "JOGAR COM ADVERSARIO AO ACASO", 0
pt_creer:
    !text "CRIAR UM JOGO PRIVADO", 0
pt_rejoindre:
    !text "ENTRAR COM UM CODIGO", 0
pt_nom:
    !text "NOME:", 0
pt_serveur:
    !text "SERV:", 0
pt_retour:
    !text "VOLTAR", 0
pt_donnez:
    !text "  DE ESTE CODIGO AO ADVERSARIO:", 0
pt_contre:
    !text "CONTRA", 0
pt_rec_titre:
    !text "RECORDES", 0
pt_rec_entete:
    !text "NO  CONTRA      RESULTADO TIROS TEMPO", 0
pt_rec_ordi:
    !text "COMPUTADOR", 0
pt_rec_gagne:
    !text "GANHA", 0
pt_rec_perdu:
    !text "PERDIDA", 0
pt_rec_parties:
    !text " PARTIDAS   ", 0
pt_rec_gagnees:
    !text " GANHAS   ", 0
pt_rec_perdues:
    !text " PERDIDAS", 0
pt_rec_sauve:
    !text "S  SALVAR", 0
pt_rec_charge:
    !text "C  CARREGAR", 0
pt_rec_page:
    !text "PAGINA ", 0
pt_rec_vide:
    !text "NENHUMA PARTIDA", 0
pt_rec_bas:
    !text "CIMA, BAIXO: PAGINA   STOP=VOLTAR", 0
pt_sauver_titre:
    !text "SALVAR OS RECORDES", 0
pt_charger_titre:
    !text "CARREGAR OS RECORDES", 0
pt_lecteur:
    !text "DISQUETE, UNIDADE ", 0
pt_insere_1:
    !text "INSIRA A SUA DISQUETE DE GRAVA", 30, "AO", 0
pt_insere_2:
    !text "JA FORMATADA, NAO A DO JOGO", 0
pt_fichier:
    !text "ARQUIVO: BN-RECORDS", 0
pt_patiente:
    !text "AGUARDE...", 0
pt_confirme:
    !text "RETURN=OK   STOP=ANULAR", 0
pt_existe:
    !text "JA EXISTE   RETURN=SUBSTITUIR", 0
pt_sauves:
    !text "RECORDES SALVOS", 0
pt_charges:
    !text "RECORDES CARREGADOS", 0
pt_disque_erreur:
    !text "ERRO DE DISQUETE", 0
pt_absent:
    !text "SEM RECORDES NESTA DISQUETE", 0
pt_abime:
    !text "ESTE ARQUIVO ESTA DANIFICADO", 0
lettres_pt:
    !byte 32, 225, 226, 127, 108, 226, 127, 124, 251, 226, 108, 226, 127, 225, 32, 32, 225, 32, 225, 108, 226, 127, 32, 32
    !byte 32, 225, 226, 127, 225, 98, 254, 32, 225, 32, 225, 98, 254, 225, 32, 32, 225, 226, 251, 225, 98, 254, 32, 32
    !byte 32, 225, 98, 255, 225, 32, 225, 32, 225, 32, 225, 32, 225, 225, 98, 98, 225, 32, 225, 225, 32, 225, 32, 32
    !byte 32, 32, 32, 32, 225, 123, 225, 108, 226, 127, 225, 32, 225, 108, 226, 127, 225, 32, 32, 32, 32, 32, 32, 32
    !byte 32, 32, 32, 32, 225, 124, 254, 225, 98, 254, 225, 32, 225, 225, 98, 254, 225, 32, 32, 32, 32, 32, 32, 32
    !byte 32, 32, 32, 32, 225, 32, 225, 225, 32, 225, 32, 127, 126, 225, 32, 225, 225, 98, 98, 32, 32, 32, 32, 32

; --- IT ---
langue_it:
    !word it_titre
    !word it_langue_titre
    !word it_langue_bas
    !word it_langue_0
    !word it_langue_1
    !word it_langue_2
    !word it_langue_3
    !word it_langue_4
    !word it_f1
    !word it_f2
    !word it_f3
    !word it_f5
    !word it_f7
    !word it_titre_bas
    !word it_aide_clavier
    !word it_aide_curseurs
    !word it_aide_case
    !word it_aide_shift
    !word it_aide_return
    !word it_aide_espace
    !word it_aide_r
    !word it_aide_stop
    !word it_aide_f
    !word it_aide_joystick
    !word it_aide_direction
    !word it_aide_feu
    !word it_aide_feu_dir
    !word it_aide_deplace
    !word it_aide_choisit
    !word it_aide_lignes
    !word it_aide_tire
    !word it_aide_tourne
    !word it_aide_hasard
    !word it_aide_quitte
    !word it_aide_regles
    !word it_aide_regle_1
    !word it_aide_regle_2
    !word it_aide_bas
    !word it_legende_pa
    !word it_legende_cr
    !word it_legende_sm
    !word it_legende_to
    !word it_legende_eau
    !word it_legende_touche
    !word it_legende_stop
    !word it_place_pa
    !word it_place_cr
    !word it_place_sm
    !word it_place_to
    !word it_refuse
    !word it_prete
    !word it_a_vous
    !word it_ma_flotte
    !word it_deja
    !word it_touche
    !word it_coule_pa
    !word it_coule_cr
    !word it_coule_sm
    !word it_coule_to
    !word it_eau
    !word it_vise
    !word it_o_eau
    !word it_o_touche
    !word it_r_eau
    !word it_r_vise
    !word it_r_o_eau
    !word it_r_o_touche
    !word it_o_coule_pa
    !word it_o_coule_cr
    !word it_o_coule_sm
    !word it_o_coule_to
    !word it_gagne
    !word it_perdu
    !word it_vue_ordi
    !word it_vue_adverse
    !word it_vue_joueur
    !word it_fin
    !word it_nom_defaut
    !word it_menu_bas
    !word it_parti_menu
    !word it_perdue
    !word it_code_faux
    !word it_plein
    !word it_refus
    !word it_echec
    !word it_modem
    !word it_saisie
    !word it_appel
    !word it_attente
    !word it_parti
    !word it_encore
    !word it_reseau_titre
    !word it_hasard
    !word it_creer
    !word it_rejoindre
    !word it_nom
    !word it_serveur
    !word it_retour
    !word it_donnez
    !word it_contre
    !word it_rec_titre
    !word it_rec_entete
    !word it_rec_ordi
    !word it_rec_gagne
    !word it_rec_perdu
    !word it_rec_parties
    !word it_rec_gagnees
    !word it_rec_perdues
    !word it_rec_sauve
    !word it_rec_charge
    !word it_rec_page
    !word it_rec_vide
    !word it_rec_bas
    !word it_sauver_titre
    !word it_charger_titre
    !word it_lecteur
    !word it_insere_1
    !word it_insere_2
    !word it_fichier
    !word it_patiente
    !word it_confirme
    !word it_existe
    !word it_sauves
    !word it_charges
    !word it_disque_erreur
    !word it_absent
    !word it_abime
it_titre:
    !text "    BATTAGLIA NAVALE    ", 0
it_langue_titre:
    !text "LANGUAGE  LANGUE  IDIOMA  LINGUA", 0
it_langue_bas:
    !text "W, S   RETURN = OK", 0
it_langue_0:
    !text "ENGLISH", 0
it_langue_1:
    !text "FRAN", 30, "AIS", 0
it_langue_2:
    !text "ESPA", 28, "OL", 0
it_langue_3:
    !text "PORTUGU", 31, "S", 0
it_langue_4:
    !text "ITALIANO", 0
it_f1:
    !text "F1  AIUTO", 0
it_f2:
    !text "F2  RECORD", 0
it_f3:
    !text "F3  GIOCA CONTRO IL COMPUTER", 0
it_f5:
    !text "F5  DUE GIOCATORI IN RETE", 0
it_f7:
    !text "F7  LINGUA: ITALIANO", 0
it_titre_bas:
    !text "SU/W, GIU/S: SCEGLI   RET, FUOCO: OK", 0
it_aide_clavier:
    !text "TASTIERA", 0
it_aide_curseurs:
    !text "CURSORI O W A S D", 0
it_aide_case:
    !text "A-J, POI 1-9, 0", 0
it_aide_shift:
    !text "SHIFT+A, SHIFT+D", 0
it_aide_return:
    !text "RETURN", 0
it_aide_espace:
    !text "SPAZIO", 0
it_aide_r:
    !text "R", 0
it_aide_stop:
    !text "STOP", 0
it_aide_f:
    !text "F1, F2, F3, F5, F7: MENU INIZIALE", 0
it_aide_joystick:
    !text "JOYSTICK PORTA 2", 0
it_aide_direction:
    !text "DIREZIONE", 0
it_aide_feu:
    !text "FUOCO", 0
it_aide_feu_dir:
    !text "FUOCO + DIREZIONE", 0
it_aide_deplace:
    !text "MUOVERE", 0
it_aide_choisit:
    !text "SCEGLIERE CASELLA", 0
it_aide_lignes:
    !text "RIGHE A E D", 0
it_aide_tire:
    !text "POSARE, SPARARE", 0
it_aide_tourne:
    !text "GIRARE, ALTRA VISTA", 0
it_aide_hasard:
    !text "FLOTTA A CASO", 0
it_aide_quitte:
    !text "USCIRE", 0
it_aide_regles:
    !text "REGOLE", 0
it_aide_regle_1:
    !text "AFFONDA LE 5 NAVI: 17 CASELLE.", 0
it_aide_regle_2:
    !text "COLPITO O AFFONDATO: GIOCA ANCORA.", 0
it_aide_bas:
    !text "RETURN: TORNA AL TITOLO", 0
it_legende_pa:
    !text "PORTAEREI  ", 0
it_legende_cr:
    !text "INCROCIATORE", 0
it_legende_sm:
    !text "SOMMERGIBILI", 0
it_legende_to:
    !text "TORPEDINIERA", 0
it_legende_eau:
    !text "ACQUA  ", 0
it_legende_touche:
    !text "COLPITO", 0
it_legende_stop:
    !text "STOP=INDIETRO", 0
it_place_pa:
    !text "PORTAEREI RET=OK SPZ=GIRA R=CASO", 0
it_place_cr:
    !text "INCROCIATORE RET=OK SPZ=GIRA R=CASO", 0
it_place_sm:
    !text "SOMMERGIBILE RET=OK SPZ=GIRA R=CASO", 0
it_place_to:
    !text "TORPEDINIERA RET=OK SPZ=GIRA R=CASO", 0
it_refuse:
    !text "IMPOSSIBILE: C'E GIA UNA NAVE", 0
it_prete:
    !text "FLOTTA PRONTA   RET=CONFERMA   R=CASO", 0
it_a_vous:
    !text "TOCCA A TE   RET=SPARA   SPZ=MIA FLOTTA", 0
it_ma_flotte:
    !text "MIA FLOTTA   SPZ=TORNA AI TIRI", 0
it_deja:
    !text "CASELLA GIA GIOCATA", 0
it_touche:
    !text "COLPITO! GIOCA ANCORA", 0
it_coule_pa:
    !text "PORTAEREI AFFONDATA! GIOCA ANCORA", 0
it_coule_cr:
    !text "INCROCIATORE AFFONDATO! GIOCA ANCORA", 0
it_coule_sm:
    !text "SOMMERGIBILE AFFONDATO! GIOCA ANCORA", 0
it_coule_to:
    !text "TORPEDINIERA AFFONDATA! GIOCA ANCORA", 0
it_eau:
    !text "ACQUA! GIOCA IL COMPUTER", 0
it_vise:
    !text "IL COMPUTER MIRA ALLA TUA FLOTTA", 0
it_o_eau:
    !text "    : IL COMPUTER SBAGLIA", 0
it_o_touche:
    !text "    : IL COMPUTER TI COLPISCE!", 0
it_r_eau:
    !text "ACQUA! GIOCA L'AVVERSARIO", 0
it_r_vise:
    !text "TURNO DELL'AVVERSARIO   STOP=ESCI", 0
it_r_o_eau:
    !text "    : L'AVVERSARIO SBAGLIA", 0
it_r_o_touche:
    !text "    : L'AVVERSARIO TI COLPISCE!", 0
it_o_coule_pa:
    !text "    : TUA PORTAEREI AFFONDATA!", 0
it_o_coule_cr:
    !text "    : TUO INCROCIATORE AFFONDATO!", 0
it_o_coule_sm:
    !text "    : TUO SOMMERGIBILE AFFONDATO!", 0
it_o_coule_to:
    !text "    : TUA TORPEDINIERA AFFONDATA!", 0
it_gagne:
    !text "  HAI VINTO! TIRI: ", 0
it_perdu:
    !text "HAI PERSO! SUBITI: ", 0
it_vue_ordi:
    !text "FLOTTA DEL COMPUTER   ", 0
it_vue_adverse:
    !text "FLOTTA AVVERSARIA     ", 0
it_vue_joueur:
    !text "LA TUA FLOTTA         ", 0
it_fin:
    !text "RET=NUOVA PARTITA   SPZ=ALTRA FLOTTA", 0
it_nom_defaut:
    !text "MARINAIO", 0
it_menu_bas:
    !text "SU/W, GIU/S, RETURN   STOP=TITOLO", 0
it_parti_menu:
    !text "L'ALTRO GIOCATORE E USCITO", 0
it_perdue:
    !text "CONNESSIONE COL SERVER PERSA", 0
it_code_faux:
    !text "QUESTO CODICE NON ESISTE", 0
it_plein:
    !text "SERVER PIENO: RIPROVA PIU TARDI", 0
it_refus:
    !text "IL SERVER RIFIUTA LA RICHIESTA", 0
it_echec:
    !text "IL SERVER NON RISPONDE", 0
it_modem:
    !text "NESSUN MODEM: SERVE ACIA $DE00", 0
it_saisie:
    !text "SCRIVI, DEL=CANCELLA, RETURN=OK", 0
it_appel:
    !text "CHIAMO IL SERVER...   STOP=ANNULLA", 0
it_attente:
    !text "ATTESA AVVERSARIO   STOP=MENU", 0
it_parti:
    !text "L'AVVERSARIO E USCITO   RET=MENU", 0
it_encore:
    !text "L'AVVERSARIO RIGIOCA   RET=SI", 0
it_reseau_titre:
    !text "  DUE GIOCATORI IN RETE", 0
it_hasard:
    !text "GIOCA CON AVVERSARIO A CASO", 0
it_creer:
    !text "CREA UNA PARTITA PRIVATA", 0
it_rejoindre:
    !text "ENTRA CON UN CODICE", 0
it_nom:
    !text "NOME:", 0
it_serveur:
    !text "SERV:", 0
it_retour:
    !text "INDIETRO", 0
it_donnez:
    !text " DAI QUESTO CODICE ALL'AVVERSARIO:", 0
it_contre:
    !text "CONTRO", 0
it_rec_titre:
    !text "RECORD", 0
it_rec_entete:
    !text "NO  CONTRO      RISULTATO TIRI  TEMPO", 0
it_rec_ordi:
    !text "COMPUTER", 0
it_rec_gagne:
    !text "VINTA", 0
it_rec_perdu:
    !text "PERSA", 0
it_rec_parties:
    !text " PARTITE   ", 0
it_rec_gagnees:
    !text " VINTE   ", 0
it_rec_perdues:
    !text " PERSE", 0
it_rec_sauve:
    !text "S  SALVA", 0
it_rec_charge:
    !text "C  CARICA", 0
it_rec_page:
    !text "PAGINA ", 0
it_rec_vide:
    !text "NESSUNA PARTITA", 0
it_rec_bas:
    !text "SU, GIU: PAGINA   STOP=INDIETRO", 0
it_sauver_titre:
    !text "SALVA I RECORD", 0
it_charger_titre:
    !text "CARICA I RECORD", 0
it_lecteur:
    !text "DISCO, DRIVE ", 0
it_insere_1:
    !text "INSERISCI IL TUO DISCO DI SALVATAGGIO", 0
it_insere_2:
    !text "GIA FORMATTATO, NON QUELLO DEL GIOCO", 0
it_fichier:
    !text "FILE: BN-RECORDS", 0
it_patiente:
    !text "ATTENDI...", 0
it_confirme:
    !text "RETURN=OK   STOP=ANNULLA", 0
it_existe:
    !text "ESISTE GIA   RETURN=SOSTITUISCI", 0
it_sauves:
    !text "RECORD SALVATI", 0
it_charges:
    !text "RECORD CARICATI", 0
it_disque_erreur:
    !text "ERRORE DEL DISCO", 0
it_absent:
    !text "NESSUN RECORD SU QUESTO DISCO", 0
it_abime:
    !text "QUESTO FILE E DANNEGGIATO", 0
lettres_it:
    !byte 236, 127, 108, 226, 127, 124, 251, 226, 124, 251, 226, 108, 226, 127, 108, 226, 126, 97, 32, 124, 236, 108, 226, 127
    !byte 236, 127, 225, 98, 254, 32, 225, 32, 32, 225, 32, 225, 98, 254, 225, 124, 97, 97, 32, 32, 97, 225, 98, 254
    !byte 252, 255, 225, 32, 225, 32, 225, 32, 32, 225, 32, 225, 32, 225, 124, 98, 97, 252, 98, 108, 252, 225, 32, 225
    !byte 32, 32, 32, 252, 32, 97, 255, 226, 123, 97, 32, 97, 255, 226, 123, 97, 32, 32, 236, 226, 126, 32, 32, 32
    !byte 32, 32, 32, 97, 127, 97, 252, 98, 97, 97, 32, 97, 252, 98, 97, 97, 32, 32, 236, 226, 32, 32, 32, 32
    !byte 32, 32, 32, 97, 32, 97, 97, 32, 97, 124, 255, 32, 97, 32, 97, 252, 98, 123, 252, 98, 123, 32, 32, 32
}
