"""Textes des religions anciennes et des grands temples (décision d'Alexandre du 14 déc., D-1214-RESU-TEMPLES) :
les religions existent depuis longtemps, leurs grands temples se trouvent en explorant ; un héros qui suit une
religion n'est ressuscité que dans un grand temple de cette religion ; le joueur peut aussi fonder son propre culte
et bâtir son grand temple. Écrit textes/religions_textes.json et le vérifie. Fil [04], Proposé."""
import json, os, re
ICI = os.path.dirname(os.path.abspath(__file__))

MARQUEURS = {
 "religion": "nom de la religion (« la Lumière », « le culte de {dieu} »)", "dieu": "nom du dieu ou du principe vénéré",
 "temple": "nom du grand temple trouvé (« le temple de l'Aube »)", "direction": "direction depuis le lieu du joueur",
 "zone": "nom de la zone", "heros": "héros principal", "mort": "le héros mort", "jours": "jours restants",
 "or": "prix en pièces d'or", "culte": "nom du culte fondé par le joueur", "ville": "la ville du joueur",
}

T = {
 "_regle": "Religions anciennes et grands temples (fil [04], Proposé, d'après la décision d'Alexandre du 14 déc.). "
           "2 variantes par ligne quand c'est une liste, tirées par le flux « textes ».",
 "marqueurs": MARQUEURS,
 "rumeurs": {
  "_quand": "rumeurs (4.3) et taverne : un grand temple pas encore trouvé ; loin = direction seulement, zone = nom de la zone, proche = case à 1 près",
  "loin": ["Des pèlerins de {religion} passent par ici. Ils marchent {direction}, vers un temple plus vieux que les royaumes.",
           "On dit qu'un grand temple de {religion} se dresse quelque part {direction}."],
  "zone": ["Le grand temple de {religion} serait dans {zone}. Peu de gens savent encore le chemin.",
           "Les prêtres de {religion} parlent d'un sanctuaire dans {zone}, où les morts reviennent."],
  "proche": ["Les ruines {direction}, à une journée d'ici ? Ce n'est pas une ruine. C'est le grand temple de {religion}.",
             "Suivez les cairns {direction}. Ils mènent au temple de {dieu}."],
  "apres_une_mort": "Si vous voulez revoir {mort}, il faut trouver un grand temple de sa religion. Le plus proche serait {direction}.",
 },
 "decouverte": {
  "_quand": "un héros entre pour la première fois sur la case d'un grand temple",
  "journal": ["Vous avez trouvé {temple}, grand temple de {religion}. Ses pierres sont plus vieilles que toutes les villes.",
              "Au bout du chemin se dresse {temple}. Les fidèles de {religion} y prient depuis des siècles."],
  "accueil_fidele": "Bienvenue, enfant de {dieu}. Ce temple est le tien.",
  "accueil_autre": "Tu n'es pas des nôtres, voyageur. Tu peux prier, mais nos miracles sont pour les fidèles.",
  "accueil_hostile": "La faction de ce temple vous est hostile : les portes restent fermées.",
 },
 "suivre": {
  "_quand": "le héros choisit de suivre une religion (au grand temple, ou auprès d'un prêtre de cette religion)",
  "proposition": "Veux-tu suivre {dieu} ? On ne change pas de foi comme de manteau.",
  "accepter": ["Alors {dieu} veillera sur toi, {heros}.", "Que {dieu} te garde. Ce temple sera toujours ouvert pour toi."],
  "journal": "{heros} suit désormais {religion}.",
  "quitter": "Tu tournes le dos à {dieu}. Ne reviens pas mourir à nos portes.",
 },
 "resurrection": {
  "_quand": "un héros mort, corps rapporté dans un grand temple ; seulement s'il suivait cette religion. Un héros sans religion n'est jamais ressuscité (Alexandre, 14 déc.)",
  "refus_sans_religion": ["{mort} n'a prié aucun dieu de son vivant. Aucun dieu ne le rappellera.",
                          "Les dieux ne connaissent pas {mort}. Nous ne pouvons rien pour lui."],
  "avertissement_sans_religion": "Un héros sans religion ne peut pas être ressuscité. Il garde sa liberté, et ce qui va avec.",
  "trajet": {"_quand": "quête automatique tant que la mort n'est pas définitive",
             "titre": "Le dernier voyage",
             "offre": "Portez le corps de {mort} au grand temple de sa religion. Vous avez {jours} jours avant qu'il soit trop tard.",
             "rappel": "Porter le corps de {mort} à un grand temple. Il reste {jours} jours.",
             "sans_religion": "{mort} ne suivait aucune religion : aucun temple ne le ramènera.",
             "aucun_temple_connu": "Vous ne connaissez aucun grand temple de la religion de {mort}. Cherchez, ou renoncez."},
  "demande": "Vous ramenez {mort} ? {dieu} peut le rendre aux vivants. L'offrande est de {or} pièces d'or.",
  "reussite": ["La lumière emplit le temple. {mort} ouvre les yeux.", "Un souffle, puis un autre. {mort} est revenu."],
  "journal": "{mort} a été ressuscité à {temple}.",
  "refus_autre_religion": "{mort} ne suivait pas {dieu}. Ce n'est pas à nous de le rappeler.",
  "refus_or": "{dieu} ne demande pas d'or, mais le temple, si. Revenez avec l'offrande.",
  "trop_tard": "Il est trop tard. L'âme de {mort} est partie trop loin.",
 },
 "sans_religion": {
  "_statut": "Validé par Alexandre le 15 décembre (Héritage + Esprit libre) ; chiffres dans ville-territoire/v1/religions_v1.json (sans_religion_options)",
  "choix": "Ne suivre aucun dieu. Pas de résurrection, mais un esprit libre, et un héritage pour ceux qui restent.",
  "esprit_libre": {"nom": "Esprit libre",
                   "description": "Avantage aux jets de sauvegarde contre le charme, la peur et les sorts des prêtres ennemis.",
                   "en_combat": ["{heros} secoue la tête : aucun dieu ne lui dicte sa peur.", "Le sort glisse sur {heros} sans prise."]},
  "heritage": {"nom": "Héritage",
               "description": "À sa mort, ses compagnons survivants se partagent 40 % de son XP, et il lègue un objet qu'il portait.",
               "journal": "{mort} ne reviendra pas. Ce qu'il a appris vit dans ceux qui restent.",
               "choix_objet": "{mort} laisse un dernier souvenir. Qui le prend ?",
               "phrase": ["Il m'a appris à tenir une lame. Je ne l'oublierai pas.", "Je porterai ça pour lui."]},
 },
 "fonder_un_culte": {
  "_quand": "le joueur fonde son propre culte ; il ressuscite seulement une fois son grand temple bâti",
  "fondation": "Vous fondez {culte}. Pour l'instant, ce n'est qu'une poignée de fidèles et une idée.",
  "premiers_fideles": ["Quelques habitants de {ville} viennent prier avec vous.", "On parle de {culte} au marché. Certains se moquent, d'autres écoutent."],
  "rumeur_ailleurs": "Un nouveau culte est né à {ville}. Les vieux prêtres de {religion} n'aiment pas ça.",
  "chantier": "Les fondations du grand temple de {culte} sont posées à {ville}.",
  "temple_acheve": "Le grand temple de {culte} est achevé. Vos fidèles pourront revenir de la mort.",
  "sans_temple": "{culte} n'a pas encore de grand temple. Personne ici ne peut ramener {mort}.",
 },
}

def verifier(t):
    err = []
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
    json.dump(T, open(os.path.join(ICI, "textes", "religions_textes.json"), "w"), ensure_ascii=False, indent=1)
    print("vérification :", "aucune erreur" if not e else "\n".join(e))
