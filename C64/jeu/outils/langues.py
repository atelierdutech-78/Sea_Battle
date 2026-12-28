"""Textes du jeu en français, anglais, espagnol, portugais et italien, pour le C64 et pour le PC.

Usage : langues.py
Vérifie les longueurs, puis écrit langues.asm. La version PC lit la même table avec
pc/outils/genere_donnees.py. Pour changer un texte, modifier TEXTES puis relancer les deux.

Les textes n'ont pas d'accents, comme le jeu d'origine. Seuls Ñ, Ç et Ê ont un caractère redéfini.
"""
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
LANGUES = ["EN", "FR", "ES", "PT", "IT"]          # ordre de la page des langues
DEPART = LANGUES.index("FR")
CODES = {"Ñ": 28, "Ç": 30, "Ê": 31}         # codes écran redéfinis

BATEAUX = {  # porte-avions, croiseur, sous-marin, torpilleur
    "EN": ["CARRIER", "CRUISER", "SUBMARINE", "DESTROYER"],
    "FR": ["PORTE-AVION", "CROISEUR", "SOUS-MARIN", "TORPILLEUR"],
    "ES": ["PORTAAVIONES", "CRUCERO", "SUBMARINO", "TORPEDERO"],
    "PT": ["PORTA-AVIOES", "CRUZADOR", "SUBMARINO", "TORPEDEIRO"],
    "IT": ["PORTAEREI", "INCROCIATORE", "SOMMERGIBILE", "TORPEDINIERA"],
}
CLES = ["PA", "CR", "SM", "TO"]
ACCORDS = "AOOA"                            # genre de chaque bateau en italien
MESSAGE, TEXTE = "message", "texte"         # un message est aussi coupé en deux lignes de 24


def pour_bateaux(cle, en, fr, es, pt, it):
    modeles = {"EN": en, "FR": fr, "ES": es, "PT": pt, "IT": it}
    return [(f"{cle}_{c}", MESSAGE, *(modeles[l].format(BATEAUX[l][n], ACCORDS[n]) for l in LANGUES))
            for n, c in enumerate(CLES)]


# Clé, genre, puis anglais, français, espagnol, portugais, italien.
TEXTES = [
    # Titre et choix de la langue
    ("TITRE", TEXTE, *(t.center(24) for t in ("SEA BATTLE", "LA BATAILLE NAVALE", "BATALLA NAVAL", "BATALHA NAVAL",
                                               "BATTAGLIA NAVALE"))),
    ("LANGUE_TITRE", TEXTE, *["LANGUAGE  LANGUE  IDIOMA  LINGUA"] * 5),
    ("LANGUE_BAS", MESSAGE, *["W, S   RETURN = OK"] * 5),
    ("LANGUE_0", TEXTE, *["ENGLISH"] * 5),
    ("LANGUE_1", TEXTE, *["FRANÇAIS"] * 5),
    ("LANGUE_2", TEXTE, *["ESPAÑOL"] * 5),
    ("LANGUE_3", TEXTE, *["PORTUGUÊS"] * 5),
    ("LANGUE_4", TEXTE, *["ITALIANO"] * 5),
    ("F1", TEXTE, "F1  HELP", "F1  AIDE", "F1  AYUDA", "F1  AJUDA", "F1  AIUTO"),
    ("F3", TEXTE, "F3  YOU VS THE COMPUTER", "F3  VOUS CONTRE L'ORDINATEUR", "F3  JUGAR CONTRA EL ORDENADOR",
     "F3  JOGAR CONTRA O COMPUTADOR", "F3  GIOCA CONTRO IL COMPUTER"),
    ("F5", TEXTE, "F5  TWO PLAYERS ONLINE", "F5  DEUX JOUEURS EN RESEAU", "F5  DOS JUGADORES EN RED",
     "F5  DOIS JOGADORES EM REDE", "F5  DUE GIOCATORI IN RETE"),
    ("F7", TEXTE, "F7  LANGUAGE: ENGLISH", "F7  LANGUE : FRANÇAIS", "F7  IDIOMA: ESPAÑOL", "F7  IDIOMA: PORTUGUÊS",
     "F7  LINGUA: ITALIANO"),
    ("TITRE_BAS", MESSAGE, "UP/W, DOWN/S: SELECT   RET, FIRE: OK", "HAUT/W, BAS/S : CHOISIR  RET, FEU : OK",
     "ARRIBA/W ABAJO/S: ELEGIR  RETURN: OK", "CIMA/W BAIXO/S: ESCOLHER  RETURN: OK",
     "SU/W, GIU/S: SCEGLI   RET, FUOCO: OK"),
    # Page d'aide : titres, puis commandes en colonne 2 et actions en colonne 20
    ("AIDE_CLAVIER", TEXTE, "KEYBOARD", "CLAVIER", "TECLADO", "TECLADO", "TASTIERA"),
    ("AIDE_CURSEURS", TEXTE, "CURSOR OR W A S D", "CURSEURS, W A S D", "CURSOR O W A S D", "CURSOR OU W A S D",
     "CURSORI O W A S D"),
    ("AIDE_CASE", TEXTE, "A-J, THEN 1-9, 0", "A-J, PUIS 1-9, 0", "A-J, Y 1-9, 0", "A-J, E 1-9, 0", "A-J, POI 1-9, 0"),
    ("AIDE_SHIFT", TEXTE, *["SHIFT+A, SHIFT+D"] * 5),
    ("AIDE_RETURN", TEXTE, *["RETURN"] * 5),
    ("AIDE_ESPACE", TEXTE, "SPACE", "ESPACE", "ESPACIO", "ESPAÇO", "SPAZIO"),
    ("AIDE_R", TEXTE, *["R"] * 5),
    ("AIDE_STOP", TEXTE, *["STOP"] * 5),
    ("AIDE_F", TEXTE, "F1, F3, F5, F7: TITLE MENU", "F1, F3, F5, F7 : MENU DU TITRE",
     "F1, F3, F5, F7: MENU DE INICIO", "F1, F3, F5, F7: MENU INICIAL", "F1, F3, F5, F7: MENU INIZIALE"),
    ("AIDE_JOYSTICK", TEXTE, "JOYSTICK PORT 2", "JOYSTICK PORT 2", "JOYSTICK PUERTO 2", "JOYSTICK PORTA 2",
     "JOYSTICK PORTA 2"),
    ("AIDE_DIRECTION", TEXTE, "DIRECTION", "DIRECTION", "DIRECCION", "DIRECAO", "DIREZIONE"),
    ("AIDE_FEU", TEXTE, "FIRE", "FEU", "FUEGO", "FOGO", "FUOCO"),
    ("AIDE_FEU_DIR", TEXTE, "FIRE + DIRECTION", "FEU + DIRECTION", "FUEGO + DIRECCION", "FOGO + DIRECAO",
     "FUOCO + DIREZIONE"),
    ("AIDE_DEPLACE", TEXTE, "MOVE", "SE DEPLACER", "MOVERSE", "MOVER", "MUOVERE"),
    ("AIDE_CHOISIT", TEXTE, "CHOOSE A SQUARE", "CHOISIR UNE CASE", "ELEGIR CASILLA", "ESCOLHER CASA",
     "SCEGLIERE CASELLA"),
    ("AIDE_LIGNES", TEXTE, "ROWS A AND D", "LIGNES A ET D", "FILAS A Y D", "LINHAS A E D", "RIGHE A E D"),
    ("AIDE_TIRE", TEXTE, "PLACE, FIRE", "POSER, TIRER", "COLOCAR, DISPARAR", "COLOCAR, ATIRAR", "POSARE, SPARARE"),
    ("AIDE_TOURNE", TEXTE, "TURN, OTHER VIEW", "TOURNER, AUTRE VUE", "GIRAR, OTRA VISTA", "GIRAR, OUTRA VISTA",
     "GIRARE, ALTRA VISTA"),
    ("AIDE_HASARD", TEXTE, "RANDOM FLEET", "FLOTTE AU HASARD", "FLOTA AL AZAR", "FROTA AO ACASO", "FLOTTA A CASO"),
    ("AIDE_QUITTE", TEXTE, "QUIT", "QUITTER", "SALIR", "SAIR", "USCIRE"),
    ("AIDE_REGLES", TEXTE, "RULES", "REGLES", "REGLAS", "REGRAS", "REGOLE"),
    ("AIDE_REGLE_1", TEXTE, "SINK THE 5 SHIPS: 17 SQUARES.", "COULEZ LES 5 BATEAUX : 17 CASES.",
     "HUNDE LOS 5 BARCOS: 17 CASILLAS.", "AFUNDE OS 5 NAVIOS: 17 CASAS.", "AFFONDA LE 5 NAVI: 17 CASELLE."),
    ("AIDE_REGLE_2", TEXTE, "HIT OR SUNK: YOU PLAY AGAIN.", "TOUCHE OU COULE : VOUS REJOUEZ.",
     "TOCADO O HUNDIDO: JUEGAS OTRA VEZ.", "ACERTO OU AFUNDADO: JOGUE DE NOVO.",
     "COLPITO O AFFONDATO: GIOCA ANCORA."),
    ("AIDE_BAS", MESSAGE, "RETURN: BACK TO TITLE", "RETURN : RETOUR AU TITRE", "RETURN: VOLVER AL INICIO",
     "RETURN: VOLTAR AO INICIO", "RETURN: TORNA AL TITOLO"),
    # Légende du plateau
    *((f"LEGENDE_{c}", TEXTE, *(BATEAUX[l][n] for l in LANGUES)) for n, c in ((0, "PA"), (1, "CR"))),
    ("LEGENDE_SM", TEXTE, "SUBMARINES", "SOUS-MARINS", "SUBMARINOS", "SUBMARINOS", "SOMMERGIBILI"),
    ("LEGENDE_TO", TEXTE, *(BATEAUX[l][3] for l in LANGUES)),
    ("LEGENDE_EAU", TEXTE, "MISS", "A L'EAU", "AGUA", "AGUA", "ACQUA"),
    ("LEGENDE_TOUCHE", TEXTE, "HIT", "TOUCHE", "TOCADO", "ACERTO", "COLPITO"),
    ("LEGENDE_STOP", TEXTE, "STOP=BACK", "STOP=RETOUR", "STOP=VOLVER", "STOP=VOLTAR", "STOP=INDIETRO"),
    # Placement
    *pour_bateaux("PLACE", "{} RET=OK SPC=TURN R=RANDOM", "{} RET=OK ESP=TOURNER R=HASARD",
                  "{} RET=OK ESP=GIRAR R=AZAR", "{} RET=OK ESP=GIRAR R=SORTEAR", "{} RET=OK SPZ=GIRA R=CASO"),
    ("REFUSE", MESSAGE, "IMPOSSIBLE: A SHIP IS ALREADY THERE", "IMPOSSIBLE : UN BATEAU EST DEJA LA",
     "IMPOSIBLE: YA HAY UN BARCO AHI", "IMPOSSIVEL: JA HA UM NAVIO AI", "IMPOSSIBILE: C'E GIA UNA NAVE"),
    ("PRETE", MESSAGE, "FLEET READY   RET=CONFIRM   R=RANDOM", "FLOTTE PRETE   RET=VALIDER   R=HASARD",
     "FLOTA LISTA   RET=ACEPTAR   R=AZAR", "FROTA PRONTA   RET=ACEITAR   R=SORTEAR",
     "FLOTTA PRONTA   RET=CONFERMA   R=CASO"),
    # Tour du joueur
    ("A_VOUS", MESSAGE, "YOUR TURN   RET=FIRE   SPC=MY FLEET", "A VOUS   RET=TIRER   ESP=MA FLOTTE",
     "TU TURNO   RET=DISPARAR   ESP=MI FLOTA", "SUA VEZ   RET=ATIRAR   ESP=MINHA FROTA",
     "TOCCA A TE   RET=SPARA   SPZ=MIA FLOTTA"),
    ("MA_FLOTTE", MESSAGE, "MY FLEET   SPC=BACK TO SHOTS", "MA FLOTTE   ESP=RETOUR AUX TIRS",
     "MI FLOTA   ESP=VOLVER A LOS TIROS", "MINHA FROTA   ESP=VOLTAR AOS TIROS", "MIA FLOTTA   SPZ=TORNA AI TIRI"),
    ("DEJA", MESSAGE, "SQUARE ALREADY PLAYED", "CASE DEJA JOUEE", "CASILLA YA JUGADA", "CASA JA JOGADA",
     "CASELLA GIA GIOCATA"),
    ("TOUCHE", MESSAGE, "HIT! PLAY AGAIN", "TOUCHE ! VOUS REJOUEZ", "TOCADO! JUEGAS OTRA VEZ", "ACERTOU! JOGUE DE NOVO",
     "COLPITO! GIOCA ANCORA"),
    *pour_bateaux("COULE", "{} SUNK! PLAY AGAIN", "{} COULE ! VOUS REJOUEZ", "{} HUNDIDO! JUEGAS OTRA VEZ",
                  "{} AFUNDADO! JOGUE DE NOVO", "{} AFFONDAT{}! GIOCA ANCORA"),
    # Tour de l'autre : contre l'ordinateur, puis en réseau
    ("EAU", MESSAGE, "MISS! THE COMPUTER PLAYS", "A L'EAU ! L'ORDINATEUR JOUE", "AGUA! JUEGA EL ORDENADOR",
     "AGUA! JOGA O COMPUTADOR", "ACQUA! GIOCA IL COMPUTER"),
    ("VISE", MESSAGE, "THE COMPUTER IS AIMING AT YOUR FLEET", "L'ORDINATEUR VISE VOTRE FLOTTE",
     "EL ORDENADOR APUNTA A TU FLOTA", "O COMPUTADOR MIRA A SUA FROTA", "IL COMPUTER MIRA ALLA TUA FLOTTA"),
    ("O_EAU", MESSAGE, "    : THE COMPUTER MISSES", "    : L'ORDINATEUR TIRE A L'EAU", "    : EL ORDENADOR FALLA",
     "    : O COMPUTADOR ERRA", "    : IL COMPUTER SBAGLIA"),
    ("O_TOUCHE", MESSAGE, "    : THE COMPUTER HITS YOU!", "    : L'ORDINATEUR VOUS TOUCHE !",
     "    : EL ORDENADOR TE DA!", "    : O COMPUTADOR ACERTOU!", "    : IL COMPUTER TI COLPISCE!"),
    ("R_EAU", MESSAGE, "MISS! YOUR OPPONENT PLAYS", "A L'EAU ! L'ADVERSAIRE JOUE", "AGUA! JUEGA EL RIVAL",
     "AGUA! JOGA O ADVERSARIO", "ACQUA! GIOCA L'AVVERSARIO"),
    ("R_VISE", MESSAGE, "OPPONENT'S TURN   STOP=QUIT", "TOUR DE L'ADVERSAIRE   STOP=QUITTER",
     "TURNO DEL RIVAL   STOP=SALIR", "VEZ DO ADVERSARIO   STOP=SAIR", "TURNO DELL'AVVERSARIO   STOP=ESCI"),
    ("R_O_EAU", MESSAGE, "    : YOUR OPPONENT MISSES", "    : L'ADVERSAIRE TIRE A L'EAU", "    : EL RIVAL FALLA",
     "    : O ADVERSARIO ERRA", "    : L'AVVERSARIO SBAGLIA"),
    ("R_O_TOUCHE", MESSAGE, "    : YOUR OPPONENT HITS YOU!", "    : L'ADVERSAIRE VOUS TOUCHE !",
     "    : EL RIVAL TE DA!", "    : O ADVERSARIO ACERTOU!", "    : L'AVVERSARIO TI COLPISCE!"),
    *pour_bateaux("O_COULE", "    : YOUR {} IS SUNK!", "    : VOTRE {} EST COULE !", "    : TU {} ESTA HUNDIDO!",
                  "    : SEU {} AFUNDOU!", "    : TU{1} {0} AFFONDAT{1}!"),
    # Écran de fin. Le nombre de tirs suit, 3 chiffres au plus.
    ("GAGNE", TEXTE, "  VICTORY! SHOTS: ", "   GAGNE ! TIRS : ", "  GANAS! TUS TIROS: ", "  VITORIA! TIROS: ",
     "  HAI VINTO! TIRI: "),
    ("PERDU", TEXTE, "DEFEAT! ENEMY SHOTS: ", "PERDU ! TIRS RECUS : ", "PIERDES! RECIBIDOS: ", "DERROTA! RECEBIDOS: ",
     "HAI PERSO! SUBITI: "),
    *((c, TEXTE, *(t.ljust(22) for t in ts)) for c, *ts in (
        ("VUE_ORDI", "COMPUTER'S FLEET", "FLOTTE DE L'ORDINATEUR", "FLOTA DEL ORDENADOR", "FROTA DO COMPUTADOR",
         "FLOTTA DEL COMPUTER"),
        ("VUE_ADVERSE", "OPPONENT'S FLEET", "FLOTTE DE L'ADVERSAIRE", "FLOTA DEL RIVAL", "FROTA DO ADVERSARIO",
         "FLOTTA AVVERSARIA"),
        ("VUE_JOUEUR", "YOUR FLEET", "VOTRE FLOTTE", "TU FLOTA", "SUA FROTA", "LA TUA FLOTTA"))),
    ("FIN", MESSAGE, "RET=NEW GAME   SPC=OTHER FLEET", "RET=NOUVELLE PARTIE   ESP=AUTRE FLOTTE",
     "RET=NUEVA PARTIDA   ESP=OTRA FLOTA", "RET=NOVO JOGO   ESP=OUTRA FROTA", "RET=NUOVA PARTITA   SPZ=ALTRA FLOTTA"),
    # Réseau
    ("NOM_DEFAUT", TEXTE, "PLAYER", "JOUEUR", "JUGADOR", "JOGADOR", "MARINAIO"),
    ("MENU_BAS", MESSAGE, "UP/W, DOWN/S, RETURN   STOP=TITLE", "HAUT/W, BAS/S, RETURN   STOP=TITRE",
     "ARRIBA/W ABAJO/S RETURN   STOP=INICIO", "CIMA/W BAIXO/S RETURN   STOP=INICIO",
     "SU/W, GIU/S, RETURN   STOP=TITOLO"),
    ("PARTI_MENU", MESSAGE, "THE OTHER PLAYER HAS LEFT", "L'AUTRE JOUEUR EST PARTI", "EL OTRO JUGADOR SE HA IDO",
     "O OUTRO JOGADOR SAIU", "L'ALTRO GIOCATORE E USCITO"),
    ("PERDUE", MESSAGE, "CONNECTION TO THE SERVER LOST", "LIAISON AVEC LE SERVEUR PERDUE",
     "CONEXION CON EL SERVIDOR PERDIDA", "CONEXAO COM O SERVIDOR PERDIDA", "CONNESSIONE COL SERVER PERSA"),
    ("CODE_FAUX", MESSAGE, "THIS CODE DOES NOT EXIST", "CE CODE N'EXISTE PAS", "ESTE CODIGO NO EXISTE",
     "ESTE CODIGO NAO EXISTE", "QUESTO CODICE NON ESISTE"),
    ("PLEIN", MESSAGE, "SERVER FULL: TRY AGAIN LATER", "SERVEUR PLEIN : ESSAYEZ PLUS TARD",
     "SERVIDOR LLENO: PRUEBA MAS TARDE", "SERVIDOR CHEIO: TENTE MAIS TARDE", "SERVER PIENO: RIPROVA PIU TARDI"),
    ("REFUS", MESSAGE, "THE SERVER REFUSES THE REQUEST", "LE SERVEUR REFUSE LA DEMANDE",
     "EL SERVIDOR RECHAZA LA PETICION", "O SERVIDOR RECUSA O PEDIDO", "IL SERVER RIFIUTA LA RICHIESTA"),
    ("ECHEC", MESSAGE, "THE SERVER DOES NOT ANSWER", "LE SERVEUR NE REPOND PAS", "EL SERVIDOR NO RESPONDE",
     "O SERVIDOR NAO RESPONDE", "IL SERVER NON RISPONDE"),
    ("MODEM", MESSAGE, "NO MODEM: ACIA $DE00 REQUIRED", "MODEM ABSENT : ACIA $DE00 NECESSAIRE",
     "SIN MODEM: SE NECESITA ACIA $DE00", "SEM MODEM: PRECISA DE ACIA $DE00", "NESSUN MODEM: SERVE ACIA $DE00"),
    ("SAISIE", MESSAGE, "TYPE, DEL=ERASE, RETURN=CONFIRM", "TAPEZ, DEL=EFFACER, RETURN=VALIDER",
     "ESCRIBE, DEL=BORRAR, RETURN=ACEPTAR", "DIGITE, DEL=APAGAR, RETURN=ACEITAR", "SCRIVI, DEL=CANCELLA, RETURN=OK"),
    ("APPEL", MESSAGE, "CALLING THE SERVER...   STOP=CANCEL", "APPEL DU SERVEUR...   STOP=ANNULER",
     "LLAMANDO AL SERVIDOR...   STOP=ANULAR", "CHAMANDO O SERVIDOR...   STOP=ANULAR",
     "CHIAMO IL SERVER...   STOP=ANNULLA"),
    ("ATTENTE", MESSAGE, "WAITING FOR OTHER PLAYER   STOP=MENU", "ATTENTE DE L'AUTRE JOUEUR   STOP=MENU",
     "ESPERANDO AL RIVAL   STOP=MENU", "ESPERANDO O ADVERSARIO   STOP=MENU", "ATTESA AVVERSARIO   STOP=MENU"),
    ("PARTI", MESSAGE, "THE OTHER PLAYER LEFT   RET=MENU", "L'AUTRE JOUEUR EST PARTI   RET=MENU",
     "EL RIVAL SE HA IDO   RET=MENU", "O ADVERSARIO SAIU   RET=MENU", "L'AVVERSARIO E USCITO   RET=MENU"),
    ("ENCORE", MESSAGE, "OPPONENT WANTS A REMATCH   RET=YES", "L'AUTRE JOUEUR VEUT REJOUER   RET=OUI",
     "EL RIVAL QUIERE REVANCHA   RET=SI", "ADVERSARIO QUER REVANCHE   RET=SIM", "L'AVVERSARIO RIGIOCA   RET=SI"),
    ("RESEAU_TITRE", TEXTE, *(" " * ((42 - len(t)) // 2 - 8) + t for t in (
        "TWO PLAYERS ONLINE", "DEUX JOUEURS EN RESEAU", "DOS JUGADORES EN RED", "DOIS JOGADORES EM REDE",
        "DUE GIOCATORI IN RETE"))),
    ("HASARD", TEXTE, "PLAY A RANDOM OPPONENT", "JOUER AVEC UN JOUEUR AU HASARD", "JUGAR CON UN RIVAL AL AZAR",
     "JOGAR COM ADVERSARIO AO ACASO", "GIOCA CON AVVERSARIO A CASO"),
    ("CREER", TEXTE, "CREATE A PRIVATE GAME", "CREER UNE PARTIE PRIVEE", "CREAR UNA PARTIDA PRIVADA",
     "CRIAR UM JOGO PRIVADO", "CREA UNA PARTITA PRIVATA"),
    ("REJOINDRE", TEXTE, "JOIN WITH A CODE", "REJOINDRE AVEC UN CODE", "UNIRSE CON UN CODIGO", "ENTRAR COM UM CODIGO",
     "ENTRA CON UN CODICE"),
    ("NOM", TEXTE, "NAME:", "NOM :", "NICK:", "NOME:", "NOME:"),
    ("SERVEUR", TEXTE, "SERVER:", "SERVEUR :", "SERVIDOR:", "SERVIDOR:", "SERVER:"),
    ("RETOUR", TEXTE, "BACK", "RETOUR", "VOLVER", "VOLTAR", "INDIETRO"),
    ("DONNEZ", TEXTE, "GIVE THIS CODE TO YOUR OPPONENT:", "DONNEZ CE CODE A L'AUTRE JOUEUR :",
     "   DA ESTE CODIGO A TU RIVAL:", "  DE ESTE CODIGO AO ADVERSARIO:", " DAI QUESTO CODICE ALL'AVVERSARIO:"),
    ("CONTRE", TEXTE, "    VS", "CONTRE", "CONTRA", "CONTRA", "CONTRO"),
]
# La légende recouvre les textes français de l'écran de base.
TEXTES = [(cle, genre, *(t.ljust(len(ts[LANGUES.index("FR")])) for t in ts)) if cle.startswith("LEGENDE_")
          else (cle, genre, *ts) for cle, genre, *ts in TEXTES]
# Textes propres au PC. Ailleurs, la touche STOP devient ECHAP ou ESC.
TEXTES_PC = {
    "AIDE_STOP": ["ESC", "ECHAP", "ESC", "ESC", "ESC"],
    "AIDE_JOYSTICK": ["GAMEPAD", "MANETTE", "GAMEPAD", "GAMEPAD", "GAMEPAD"],
    "AIDE_FEU": ["BUTTON", "BOUTON", "BOTON", "BOTAO", "TASTO"],
    "AIDE_FEU_DIR": ["BUTTON+DIRECTION", "BOUTON+DIRECTION", "BOTON+DIRECCION", "BOTAO+DIRECAO",
                     "TASTO+DIREZIONE"],
}
ECHAP = ["ESC", "ECHAP", "ESC", "ESC", "ESC"]
# Longueur permise pour les textes suivis d'autre chose.
MAXIMUMS = {"TITRE": 24, "NOM_DEFAUT": 8, "REJOINDRE": 23, "NOM": 5, "CONTRE": 6, "GAGNE": 21, "PERDU": 21,
            **{f"LEGENDE_{c}": 15 for c in CLES + ["STOP"]}, "LEGENDE_EAU": 13, "LEGENDE_TOUCHE": 13, "DONNEZ": 36,
            "F1": 34, "F3": 34, "F5": 34, "F7": 34, "RESEAU_TITRE": 32,
            **{f"AIDE_{c}": 17 for c in ("CURSEURS", "CASE", "SHIFT", "RETURN", "ESPACE", "R", "STOP", "DIRECTION", "FEU", "FEU_DIR")},
            **{f"AIDE_{c}": 20 for c in ("DEPLACE", "CHOISIT", "LIGNES", "TIRE", "TOURNE", "HASARD", "QUITTE")},
            **{f"AIDE_{c}": 38 for c in ("F", "REGLE_1", "REGLE_2")}}

# Grand titre : deux mots par langue, en points de quart de caractère.
MOTS = {"EN": ("SEA", "BATTLE"), "FR": ("BATAILLE", "NAVALE"), "ES": ("BATALLA", "NAVAL"), "PT": ("BATALHA", "NAVAL"),
        "IT": ("BATTAGLIA", "NAVALE")}
LETTRES = {
    "A": ".###. #...# #...# ##### #...# #...#", "B": "####. #...# ####. #...# #...# ####.",
    "E": "##### #.... ####. #.... #.... #####", "G": ".#### #.... #..## #...# #...# .####",
    "H": "#...# #...# ##### #...# #...# #...#",
    "I": "### .#. .#. .#. .#. ###", "L": "#.... #.... #.... #.... #.... #####",
    "N": "#...# ##..# #.#.# #..## #...# #...#", "S": ".#### #.... .###. ....# ....# ####.",
    "T": "##### ..#.. ..#.. ..#.. ..#.. ..#..", "V": "#...# #...# #...# #...# .#.#. ..#..",
}
# Lettres étroites, pour un mot trop large.
ETROITES = {"B": "###. #..# ###. #..# #..# ###.", "G": ".### #... #.## #..# #..# .###", "L": "#... #... #... #... #... ####"}
LARGEUR = 24
# Code écran de chaque quart : haut gauche 1, haut droit 2, bas gauche 4, bas droit 8.
QUARTS = [32, 126, 124, 226, 123, 97, 255, 236, 108, 127, 225, 251, 98, 252, 254, 160]


def grand_mot(mot, debut=None):
    """Trois lignes de 24 codes écran. debut : première colonne de points."""
    for lettres in (LETTRES, LETTRES | ETROITES):
        lignes = [".".join(lettres[c].split()[n] for c in mot) for n in range(6)]
        if len(lignes[0]) <= 2 * LARGEUR:
            break
    if debut is None:
        debut = (2 * LARGEUR - len(lignes[0])) // 2
    lignes = [("." * debut + l).ljust(2 * LARGEUR, ".") for l in lignes]
    assert all(len(l) == 2 * LARGEUR for l in lignes), mot
    return [[QUARTS[sum((lignes[y + dy][x + dx] == "#") << (dx + 2 * dy) for dy in (0, 1) for dx in (0, 1))]
             for x in range(0, 2 * LARGEUR, 2)] for y in (0, 2, 4)]


def grand_titre(langue):
    # Le titre français garde sa place d'origine.
    return [r for n, mot in enumerate(MOTS[langue]) for r in grand_mot(mot, (2, 6)[n] if langue == "FR" else None)]


def coupe(texte):
    """Coupe un message comme bords.asm : deux lignes de 24 caractères au plus."""
    t = texte.rstrip()
    if len(t) <= 24:
        return t, ""
    mini = max(len(t) - 25, 9)
    n = next((n for n in range(24, mini - 1, -1) if t[n] == " " and t[n - 1] in " !"), None) \
        or next((n for n in range(24, 0, -1) if t[n] == " "), 24)
    return t[:n].rstrip(), t[n:].lstrip()


def textes_pc():
    """La table du PC : (clé, genre, textes). Un texte plus court garde sa longueur, avec des espaces."""
    return [(cle, genre, *(t.replace("STOP=", ECHAP[n] + "=").ljust(len(t)) for n, t in enumerate(TEXTES_PC.get(cle, textes))))
            for cle, genre, *textes in TEXTES]


def controle(table):
    cles = [t[0] for t in table]
    assert len(set(cles)) == len(cles) <= 128
    for cle, genre, *textes in table:
        assert len(textes) == len(LANGUES), cle
        for t in textes:
            assert t and all(c in CODES or 32 <= ord(c) < 91 for c in t), (cle, t)
            assert len(t) <= MAXIMUMS.get(cle, 40), (cle, t, len(t))
            if genre == MESSAGE:
                haut, bas = coupe(t)
                assert len(haut) <= 24 and len(bas) <= 24, (cle, haut, bas)


def code_ecran(texte):
    return bytes(CODES.get(c, ord(c) & 0x3F) for c in texte)


def ligne_asm(texte):
    morceaux, suite = [], ""
    for c in texte:
        if c in CODES:
            morceaux += [f'"{suite}"'] * bool(suite) + [str(CODES[c])]
            suite = ""
        else:
            suite += c
    return "    !text " + ", ".join(morceaux + [f'"{suite}"'] * bool(suite) + ["0"])


def main():
    controle(TEXTES)
    controle(textes_pc())
    s = ["; Fichier produit par outils/langues.py. Ne pas le modifier à la main.", "",
         f"NB_LANGUES  = {len(LANGUES)}", f"LANGUE_DEPART = {DEPART}", "", "; Numéro de chaque texte"]
    s += [f"T_{t[0]} = {n}" for n, t in enumerate(TEXTES)]
    s += ["", "!ifndef SANS_TEXTES {"]
    for nom in ("langue", "lettres"):
        for octet, signe in (("lo", "<"), ("hi", ">")):
            s += [f"{nom}_{octet}:", "    !byte " + ", ".join(f"{signe}{nom}_{l.lower()}" for l in LANGUES)]
    for n, l in enumerate(LANGUES):
        p = l.lower()
        s += ["", f"; --- {l} ---", f"langue_{p}:"] + [f"    !word {p}_{t[0].lower()}" for t in TEXTES]
        for t in TEXTES:
            s += [f"{p}_{t[0].lower()}:", ligne_asm(t[2 + n])]
        s += [f"lettres_{p}:"] + ["    !byte " + ", ".join(map(str, r)) for r in grand_titre(l)]
    s += ["}"]
    (RACINE / "langues.asm").write_text("\n".join(s) + "\n", encoding="utf-8", newline="\n")
    for l in LANGUES:
        print("\n".join("".join(" ▘▝▀▖▌▞▛▗▚▐▜▄▙▟█"[QUARTS.index(c)] for c in r) for r in grand_titre(l)))


if __name__ == "__main__":
    import sys
    sys.stdout.reconfigure(encoding="utf-8")
    main()
