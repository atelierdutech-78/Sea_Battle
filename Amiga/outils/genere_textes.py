"""Textes de la version Amiga : ceux du C64, avec les accents et les touches de l'Amiga.

Usage : genere_textes.py DOSSIER
Lit C64/outils/langues.py et écrit textes.asm, en Latin-1 comme la police Topaz de l'Amiga.
Pour changer un texte commun, modifier C64/outils/langues.py. Les textes propres à l'Amiga sont ici.
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "C64" / "outils"))
import langues                                              # noqa: E402

MAXIMUM = 39                                                # un écran fait 40 caractères, l'ombre dépasse d'un point
CLES = """TITRE LANGUE_TITRE LANGUE_BAS LANGUE_0 LANGUE_1 LANGUE_2 LANGUE_3 LANGUE_4 F1 F2 F3 F5 F7 TITRE_BAS AIDE_CLAVIER
AIDE_CURSEURS AIDE_CASE AIDE_SHIFT AIDE_RETURN AIDE_ESPACE AIDE_R AIDE_STOP AIDE_F AIDE_JOYSTICK AIDE_DIRECTION AIDE_FEU
AIDE_FEU_DIR AIDE_DEPLACE AIDE_CHOISIT AIDE_LIGNES AIDE_TIRE AIDE_TOURNE AIDE_HASARD AIDE_QUITTE AIDE_REGLES AIDE_REGLE_1
AIDE_REGLE_2 AIDE_BAS LEGENDE_PA LEGENDE_CR LEGENDE_SM LEGENDE_TO LEGENDE_EAU LEGENDE_TOUCHE LEGENDE_STOP PLACE_PA PLACE_CR
PLACE_SM PLACE_TO REFUSE PRETE A_VOUS MA_FLOTTE DEJA TOUCHE COULE_PA COULE_CR COULE_SM COULE_TO EAU VISE O_EAU O_TOUCHE VUE_ORDI
R_EAU R_VISE R_O_EAU R_O_TOUCHE VUE_ADVERSE
O_COULE_PA O_COULE_CR O_COULE_SM O_COULE_TO GAGNE PERDU VUE_JOUEUR FIN NOM_DEFAUT MENU_BAS PARTI_MENU PERDUE
CODE_FAUX PLEIN REFUS ECHEC MODEM SAISIE APPEL ATTENTE PARTI ENCORE RESEAU_TITRE HASARD CREER REJOINDRE NOM SERVEUR DONNEZ
CONTRE REC_TITRE REC_ENTETE REC_ORDI REC_GAGNE REC_PERDU REC_PARTIES REC_GAGNEES REC_PERDUES REC_SAUVE REC_CHARGE REC_PAGE
REC_VIDE REC_BAS SAUVER_TITRE CHARGER_TITRE INSERE_1 INSERE_2 FICHIER PATIENTE CONFIRME EXISTE SAUVES CHARGES DISQUE_ERREUR
ABSENT ABIME""".split()
# En réseau, texte_adverse prend le texte placé cinq rangs plus loin : même ordre pour les deux séries.
assert [CLES.index(r) - CLES.index(o) for o, r in zip("EAU VISE O_EAU O_TOUCHE VUE_ORDI".split(), "R_EAU R_VISE R_O_EAU R_O_TOUCHE VUE_ADVERSE".split())] == [5] * 5
# Textes propres à l'Amiga : anglais, français, espagnol, portugais, italien.
PROPRES = {
    "QUITTER": ("ESC QUIT", "ESC QUITTER", "ESC SALIR", "ESC SAIR", "ESC ESCI"),
    "TITRE_BAS": ("MOUSE, JOYSTICK OR CURSOR, RETURN", "SOURIS, JOYSTICK OU CURSEURS, RETURN", "RATON, JOYSTICK O CURSOR, RETURN",
                  "RATO, JOYSTICK OU CURSOR, RETURN", "MOUSE, JOYSTICK O CURSORI, RETURN"),
    "LANGUE_BAS": ("MOUSE, JOYSTICK OR CURSOR, RETURN",) * 5,
    "MENU_BAS": ("MOUSE, CURSOR, RETURN   ESC=TITLE", "SOURIS, CURSEURS, RETURN   ESC=TITRE", "RATON, CURSOR, RETURN   ESC=INICIO",
                 "RATO, CURSOR, RETURN   ESC=INICIO", "MOUSE, CURSORI, RETURN   ESC=TITOLO"),
    "MODEM": ("NO MODEM ON THE SERIAL PORT", "PAS DE MODEM SUR LE PORT SÉRIE", "SIN MÓDEM EN EL PUERTO SERIE",
              "SEM MODEM NA PORTA SÉRIE", "NESSUN MODEM SULLA PORTA SERIALE"),
    "REGARDE": ("OPPONENT IS WATCHING YOUR LAST SHOT", "L'ADVERSAIRE REGARDE VOTRE TIR", "EL RIVAL MIRA TU DISPARO",
                "O ADVERSARIO VÊ O SEU TIRO", "L'AVVERSARIO GUARDA IL TUO TIRO"),
    "AIDE_SOURIS": ("MOUSE", "SOURIS", "RATON", "RATO", "MOUSE"),
    "AIDE_GAUCHE": ("LEFT BUTTON", "BOUTON GAUCHE", "BOTON IZQUIERDO", "BOTAO ESQUERDO", "TASTO SINISTRO"),
    "AIDE_DROIT": ("RIGHT BUTTON", "BOUTON DROIT", "BOTON DERECHO", "BOTAO DIREITO", "TASTO DESTRO"),
    "AIDE_F": ("F1 - F6: TITLE MENU", "F1 - F6 : MENU DU TITRE", "F1 - F6: MENU DE INICIO",
               "F1 - F6: MENU INICIAL", "F1 - F6: MENU INIZIALE"),
    "DISQUE_DF0": ("DISK DF0:", "DISQUETTE DF0:", "DISQUETE DF0:", "DISQUETE DF0:", "DISCHETTO DF0:"),
    "DISQUE_DF1": ("DISK DF1:", "DISQUETTE DF1:", "DISQUETE DF1:", "DISQUETE DF1:", "DISCHETTO DF1:"),
    "DISQUE_DUR": ("HARD DISK", "DISQUE DUR", "DISCO DURO", "DISCO RÍGIDO", "DISCO RIGIDO"),
    "DISQUE_ERREUR": ("DISK ERROR", "ERREUR DE DISQUE", "ERROR DE DISCO", "ERRO DE DISCO", "ERRORE DEL DISCO"),
    "ABSENT": ("NO RECORDS FILE ON THIS DISK", "PAS DE RECORDS SUR CE DISQUE", "NO HAY RECORDS EN ESTE DISCO",
               "SEM RECORDES NESTE DISCO", "NESSUN RECORD SU QUESTO DISCO"),
    "MENU_REGLAGES": ("F5  SETTINGS", "F5  RÉGLAGES", "F5  AJUSTES", "F5  AJUSTES", "F5  OPZIONI"),
    "LEGENDE_REGLAGES": ("F5=SETTINGS", "F5=RÉGLAGES", "F5=AJUSTES", "F5=AJUSTES", "F5=OPZIONI"),
    "REGLAGES": ("SETTINGS", "RÉGLAGES", "AJUSTES", "AJUSTES", "OPZIONI"),
    "RETOUR": ("BACK", "RETOUR", "VOLVER", "VOLTAR", "INDIETRO"),
    "MUSIQUE_OUI": ("MUSIC: ON", "MUSIQUE : OUI", "MÚSICA: SÍ", "MÚSICA: SIM", "MUSICA: SÌ"),
    "MUSIQUE_NON": ("MUSIC: OFF", "MUSIQUE : NON", "MÚSICA: NO", "MÚSICA: NÃO", "MUSICA: NO"),
    "EFFETS_OUI": ("SOUND EFFECTS: ON", "EFFETS SONORES : OUI", "EFECTOS DE SONIDO: SÍ", "EFEITOS SONOROS: SIM", "EFFETTI SONORI: SÌ"),
    "EFFETS_NON": ("SOUND EFFECTS: OFF", "EFFETS SONORES : NON", "EFECTOS DE SONIDO: NO", "EFEITOS SONOROS: NÃO", "EFFETTI SONORI: NO"),
    "MER_OUI": ("SEA ANIMATION: ON", "ANIMATION DE LA MER : OUI", "ANIMACIÓN DEL MAR: SÍ", "ANIMAÇÃO DO MAR: SIM", "ANIMAZIONE DEL MARE: SÌ"),
    "MER_NON": ("SEA ANIMATION: OFF", "ANIMATION DE LA MER : NON", "ANIMACIÓN DEL MAR: NO", "ANIMAÇÃO DO MAR: NÃO", "ANIMAZIONE DEL MARE: NO"),
    "TIRS_OUI": ("SHOT ANIMATION: ON", "ANIMATION DES TIRS : OUI", "ANIMACIÓN DE DISPAROS: SÍ", "ANIMAÇÃO DOS TIROS: SIM", "ANIMAZIONE DEI TIRI: SÌ"),
    "TIRS_NON": ("SHOT ANIMATION: OFF", "ANIMATION DES TIRS : NON", "ANIMACIÓN DE DISPAROS: NO", "ANIMAÇÃO DOS TIROS: NÃO", "ANIMAZIONE DEI TIRI: NO"),
}
# Le menu du titre a F1, F2, F3, F5 et F7 sur C64. Il a F1 à F6 sur Amiga.
TOUCHES_F = {"F2": "F6", "F3": "F2", "F5": "F3", "F7": "F4"}
# Mots à accentuer. Le jeu C64 n'a pas d'accents.
ACCENTS = {
    "EN": {},
    "FR": {"A L'EAU": "À L'EAU", "A VOUS": "À VOUS", "TOUCHE": "TOUCHÉ", "COULE": "COULÉ", "DEJA LA": "DÉJÀ LÀ", "DEJA": "DÉJÀ",
           "JOUEE": "JOUÉE", "PRETE": "PRÊTE", "DEPLACER": "DÉPLACER", "REGLES": "RÈGLES", "RECUS": "REÇUS", "GAGNE": "GAGNÉ",
           "RESEAU": "RÉSEAU", "CREER": "CRÉER", "PRIVEE": "PRIVÉE", "REPOND": "RÉPOND", "CODE A": "CODE À",
           "RESULTAT": "RÉSULTAT", "GAGNEES": "GAGNÉES", "INSEREZ": "INSÉREZ", "FORMATEE": "FORMATÉE", "SAUVES": "SAUVÉS",
           "CHARGES": "CHARGÉS", "ABIME": "ABÎMÉ"},
    "ES": {"DIRECCION": "DIRECCIÓN", "RATON": "RATÓN", "BOTON": "BOTÓN", "ESTA": "ESTÁ", "AHI": "AHÍ", "CODIGO": "CÓDIGO", "CONEXION": "CONEXIÓN",
           "PETICION": "PETICIÓN", "MAS": "MÁS", "SI": "SÍ", "PAGINA": "PÁGINA"},
    "PT": {"DIRECAO": "DIREÇÃO", "PORTA-AVIOES": "PORTA-AVIÕES", "IMPOSSIVEL": "IMPOSSÍVEL", "JA": "JÁ", "HA": "HÁ", "AI": "AÍ",
           "INICIO": "INÍCIO", "BOTAO": "BOTÃO", "VITORIA": "VITÓRIA", "CODIGO": "CÓDIGO", "CONEXAO": "CONEXÃO",
           "NAO": "NÃO", "ADVERSARIO": "ADVERSÁRIO", "PAGINA": "PÁGINA",
           "GRAVAÇAO": "GRAVAÇÃO", "ESTA DANIFICADO": "ESTÁ DANIFICADO"},
    "IT": {"C'E GIA": "C'È GIÀ", "GIA": "GIÀ", "E USCITO": "È USCITO", "PIU": "PIÙ", "SI": "SÌ", "E DANNEGGIATO": "È DANNEGGIATO"},
}


def adapte(cle, textes):
    sortie = []
    for langue, t in zip(langues.LANGUES, PROPRES.get(cle, textes)):
        t = t.replace("STOP=", "ESC=")
        if cle == "AIDE_STOP":
            t = "ESC"
        if cle in TOUCHES_F:
            t = t.replace(cle, TOUCHES_F[cle], 1)
        if not cle.startswith("LANGUE_"):
            for avant, apres in ACCENTS[langue].items():
                t = re.sub(rf"(?<![\w-]){re.escape(avant)}(?![\w-])", apres, t)
            t = t.replace("VOUS TOUCHÉ", "VOUS TOUCHE")     # ici, un verbe
        t = t if cle.startswith(("O_", "R_O_")) else t.strip()        # O_ : les 4 premiers caractères reçoivent la case
        if cle in ("GAGNE", "PERDU"):
            t += " "                                        # le nombre de tirs suit
        assert t and len(t) <= MAXIMUM, (cle, t, len(t))
        t.encode("latin-1")
        sortie.append(t)
    return sortie


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    table = {cle: textes for cle, _, *textes in langues.TEXTES}
    table = {cle: adapte(cle, table.get(cle)) for cle in CLES + [c for c in PROPRES if c not in CLES]}
    s = ["; Fichier produit par outils/genere_textes.py. Ne pas le modifier à la main.", "", f"NB_LANGUES\tequ\t{len(langues.LANGUES)}",
         f"LANGUE_DEPART\tequ\t{langues.DEPART}", "", "; Place de chaque texte dans la table d'une langue"]
    s += [f"T_{cle}\tequ\t{2 * n}" for n, cle in enumerate(table)]
    s += ["", "\tsection\tdonnees,data", "langues:\tdc.l\t" + ",".join(f"langue_{l.lower()}" for l in langues.LANGUES),
          "logos:\tdc.l\t" + ",".join(f"logo_{l.lower()}" for l in langues.LANGUES)]
    for n, l in enumerate(langues.LANGUES):
        p = l.lower()
        s += [f"langue_{p}:"] + [f"\tdc.w\t{p}_{cle}-langue_{p}" for cle in table]
        s += [f'{p}_{cle}:\tdc.b\t"{textes[n]}",0' for cle, textes in table.items()]
        s += [f"logo_{p}:\tdc.b\t" + ",".join(f'"{mot}",0' for mot in langues.MOTS[l]), "\teven"]
    (Path(sys.argv[1]) / "textes.asm").write_text("\n".join(s) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
