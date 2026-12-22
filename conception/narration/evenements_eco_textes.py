"""Textes des événements économiques mensuels de [05] (ville-territoire/v1/evenements_eco_v1.json).
Écrit textes/evenements_eco_textes.json et le vérifie. Fil [04], Proposé."""
import json, os, re
ICI = os.path.dirname(os.path.abspath(__file__))
ECO = json.load(open(os.path.join(ICI, "..", "ville-territoire", "v1", "evenements_eco_v1.json")))
ANNONCES = {"disette", "intemperies", "foire", "fievre", "colons"}     # liste de [05]

MARQUEURS = {
 "ville": "la ville du joueur", "village": "nom du village PNJ ; s'il porte un article, le code contracte « à » et « de » comme au tableau (« au Gué », « du Gué »)",
 "batiment": "le bâtiment touché, avec son article (« la scierie ») ; les textes ne le mettent jamais après « à » ou « de »", "ressource": "la ressource, sans article",
 "saison": "la saison en minuscules", "jours": "durée en jours", "pct": "pourcentage (malades, prix)",
 "direction": "direction depuis la ville du joueur (« au nord »)", "faction": "la faction du village",
 "or": "coût des soins au temple en pièces d'or (10 po par 100 habitants ; marqueur ajouté par [04])",
}

VILLE = {
 "rien": {"journal": ["Un mois calme à {ville}.", "Rien de neuf à {ville} ce mois-ci : le travail avance."]},
 "belle_recolte": {
  "journal": ["Belle récolte à {ville} : les greniers se remplissent.", "Les champs de {ville} donnent plus que prévu ce mois-ci."],
  "fin": "La belle récolte est rentrée. Les fermes reprennent leur rythme."},
 "disette": {
  "annonce": "Les paysans de {ville} regardent le ciel et les champs : la récolte s'annonce maigre.",
  "journal": ["Disette à {ville} : les fermes produisent moins pendant {jours} jours.",
              "La récolte est mauvaise à {ville}. Il faudra puiser dans les réserves."],
  "aggravation": "Les réserves de {ville} sont presque vides : des familles partent chercher du pain ailleurs.",
  "conseil": "Gardez au moins 10 jours de nourriture en stock.",
  "fin": "La disette est passée. {ville} respire."},
 "intemperies": {
  "annonce": "Les anciens de {ville} n'aiment pas ce ciel. Le temps va tourner.",
  "par_saison": {
   "printemps": {"journal": ["Un gel tardif a brûlé les jeunes pousses de {ville}.", "Gel tardif : les fermes de {ville} souffrent."],
                 "fin": "Les champs de {ville} se remettent du gel."},
   "ete": {"journal": ["La grêle a haché les champs de {ville}.", "Un orage de grêle a frappé les fermes de {ville}."],
           "fin": "Les champs de {ville} se remettent de la grêle."},
   "automne": {"journal": ["Des pluies sans fin noient les chantiers de {ville}.", "Il pleut depuis des jours : les chantiers de {ville} avancent mal."],
               "fin": "La pluie a cessé. Les chantiers de {ville} reprennent."},
   "hiver": {"journal": ["Une tempête de neige bloque {ville} : les chantiers s'arrêtent et les routes sont lentes.",
                         "La neige recouvre tout autour de {ville}. Personne ne travaille dehors pendant {jours} jours."],
             "fin": "La tempête est passée. On dégage les routes autour de {ville}."}}},
 "foire": {
  "annonce": "Des marchands annoncent une foire à {ville} : on prépare les étals.",
  "journal": ["C'est jour de foire à {ville} ! Les impôts rentrent et les matériaux se vendent mieux pendant {jours} jours.",
              "La foire attire du monde à {ville}. Un marchand propose quelques objets rares."],
  "fin": "La foire est finie. Les étals sont démontés, mais certains visiteurs restent."},
 "fievre": {
  "annonce": "On dit qu'une fièvre court dans un village voisin, {direction}.",
  "journal": ["Une fièvre frappe {ville} : {pct} % des habitants sont alités pour {jours} jours.",
              "La fièvre est entrée dans {ville}. Les malades ne travaillent plus."],
  "soins": "Le temple peut soigner les malades contre {or} pièces d'or.",
  "fin_soignee": "La fièvre est vaincue. Le temple a sauvé tous les malades.",
  "fin": "La fièvre est passée. {ville} enterre ses morts."},
 "filon": {
  "journal": ["Un nouveau filon à {ville} : {batiment} produit deux fois plus pendant {jours} jours.",
              "Les ouvriers ont trouvé une veine riche dans {batiment}. La production double."],
  "fin": "Le filon est épuisé : {batiment} produit de nouveau comme avant."},
 "incendie": {
  "journal": ["Le feu a pris dans {batiment} ! Le bâtiment est arrêté pendant {jours} jours.",
              "Incendie à {ville} : {batiment} a brûlé en partie. Il faudra le réparer."],
  "eteint": "Un début d'incendie dans {batiment}, vite éteint par les gardes. Plus de peur que de mal.",
  "fin": "{batiment} est réparé et reprend le travail."},
 "colons": {
  "annonce": "Des familles sur les routes cherchent une terre où s'installer. Elles parlent de {ville}.",
  "journal": ["Des colons arrivent à {ville} pour s'y installer.", "Des familles entières viennent vivre à {ville} ce mois-ci."],
  "sans_logement": "Des colons sont venus à {ville}, mais n'ont trouvé aucun logement. Ils sont repartis.",
  "fin": "Les colons se sont installés. {ville} a grandi."},
 "marchand_ambulant": {
  "journal": ["Un marchand ambulant s'arrête à {ville} pour {jours} jours, avec des objets peu communs.",
              "Une roulotte bariolée entre dans {ville} : un marchand ambulant déballe ses curiosités."],
  "fin": "Le marchand ambulant a repris la route."},
 "pelerins": {
  "journal": ["Des pèlerins viennent prier au temple de {ville}. Ils paient leur passage et racontent des nouvelles.",
              "Le temple de {ville} attire des pèlerins cette semaine."],
  "fin": "Les pèlerins sont repartis."},
}

VILLAGES = {
 "_regle": "Journal de la ville du joueur ; rumeur seulement pour un village à 24 cases ou moins (ligne commerce, en priorité).",
 "disette": {"journal": "Disette à {village} : on y paie la nourriture une fois et demie son prix pendant {jours} jours.",
             "rumeur": "{village} manque de nourriture. Qui leur en apporte fera une bonne affaire."},
 "bonne_recolte": {"journal": "Bonne récolte à {village} : la nourriture s'y vend à bas prix pendant {jours} jours.",
                   "rumeur": "À {village}, on brade la nourriture. Les greniers débordent."},
 "foire": {"journal": "Foire à {village} : les prix y baissent pendant {jours} jours.",
           "rumeur": "Il y a foire à {village}. Les prix sont bas et les marchands nombreux."},
 "fievre": {"journal": "Une fièvre frappe {village}. Quelques habitants en meurent.",
            "rumeur": "Évitez {village} : la fièvre y court. Qui y entre risque de l'attraper."},
 "filon": {"journal": "Un filon de fer a été trouvé près de {village} : le fer s'y vend à bas prix pendant {jours} jours.",
           "rumeur": "{village} a trouvé du fer. Il s'en vend à bon prix, pour qui achète."},
 "depart_de_colons": {"journal": "Des familles quittent {village} pour chercher une vie meilleure.",
                      "vers_le_joueur": "Des familles venues de {village} demandent à s'installer à {ville}.",
                      "rumeur": "Des gens de {village} partent sur les routes, {direction}. Ils cherchent une terre."},
}

MONDE = {
 "_regle": "Remplace la ligne de journal quand un événement du monde de l'app agit (liens_evenements_du_monde de [05]).",
 "famine": "La famine frappe la région : la disette revient à {ville}, pire qu'avant.",
 "epidemie": "L'épidémie atteint {ville} : la fièvre s'étend, {pct} % des habitants sont malades.",
 "grande_foire": "Pas de foire à {ville} ce mois-ci : tout le monde est parti à la grande foire de {village}.",
}

T = {"_regle": "Textes des événements économiques mensuels (fil [04], Proposé), d'après evenements_eco_v1.json de [05]. "
               "Annonce = rumeur d'avant, quelques jours avant la fin du mois (seulement pour les 5 événements que [05] annonce). "
               "Journal = 2 variantes, flux « textes ». Fin = quand l'effet s'arrête.",
     "marqueurs": MARQUEURS, "ville": VILLE, "villages": VILLAGES, "evenements_du_monde": MONDE}

def verifier(t):
    err = []
    for i in ECO["evenements"]:
        if i not in t["ville"]: err.append(f"ville : {i} sans texte")
    for i in t["ville"]:
        if i not in ECO["evenements"]: err.append(f"ville : {i} inconnu de [05]")
        if ("annonce" in t["ville"][i]) != (i in ANNONCES): err.append(f"ville : {i}, annonce en trop ou manquante")
    for s in ECO["evenements"]["intemperies"]["effets"]:
        if s not in t["ville"]["intemperies"]["par_saison"]: err.append(f"intempéries : saison {s} sans texte")
    for v in ECO["villages"]["d6"]:
        if v["id"] not in t["villages"]: err.append(f"villages : {v['id']} sans texte")
    for k in ECO["liens_evenements_du_monde"]:
        if k not in t["evenements_du_monde"] and k != "ruee_vers_l_or": err.append(f"monde : {k} sans texte")
    def textes(x, c):
        if isinstance(x, str): yield c, x
        elif isinstance(x, list):
            for i, y in enumerate(x): yield from textes(y, f"{c}[{i}]")
        elif isinstance(x, dict):
            for k, v in x.items():
                if not k.startswith("_") and k != "marqueurs": yield from textes(v, f"{c}.{k}")
    for c, s in textes(t, "t"):
        for m in re.findall(r"\{(\w+)\}", s):
            if m not in t["marqueurs"]: err.append(f"{c} : marqueur inconnu {{{m}}}")
        if "—" in s: err.append(f"{c} : tiret cadratin")
    return err

if __name__ == "__main__":
    e = verifier(T)
    json.dump(T, open(os.path.join(ICI, "textes", "evenements_eco_textes.json"), "w"), ensure_ascii=False, indent=1)
    print("vérification :", "aucune erreur" if not e else "\n".join(e))
