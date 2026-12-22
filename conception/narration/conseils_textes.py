"""Les 11 conseils du début de partie (fil [04], Proposé). Règle des Règles du jeu : pas de niveau
tutoriel ; chaque conseil s'affiche une seule fois, sans coût de temps, sans changer les règles ni la seed.
Écrit textes/conseils_textes.json et le vérifie."""
import json, os, re
ICI = os.path.dirname(os.path.abspath(__file__))

def c(id_, quand, titre, texte):
    return {"id": id_, "quand": quand, "titre": titre, "texte": texte}

CONSEILS = [
 c("ville", "la première fois que l'écran de la ville s'ouvre (jour 1)", "Votre ville",
   "C'est ici que tout commence. Construire, embaucher et changer les impôts coûte un ordre, et vos ordres sont comptés. "
   "Regarder, trier et changer les priorités ne coûte rien."),
 c("gouverner", "le premier ordre donné avec Gouverner", "Gouverner",
   "Gouverner demande que votre héros soit en ville, ou un intendant. Chaque ordre utilisé ici est une action de moins "
   "pour l'aventure : choisissez entre bâtir et partir."),
 c("carte", "la première sortie de la ville sur la carte", "La carte",
   "Chaque journée a 4 actions de 3 heures. Marcher, explorer, chasser ou se battre en prend une. "
   "Les actions que vous ne jouez pas deviennent du repos au crépuscule."),
 c("rencontre", "la première rencontre dont la jauge s'affiche, avant le premier combat", "Avant le combat",
   "La jauge estime vos chances : favorable, incertain ou défavorable. Ce n'est qu'une estimation : vous pouvez attaquer, "
   "contourner ou rentrer. En combat, placez les plus solides devant."),
 c("defaite", "la première défaite", "Une défaite",
   "Vous avez perdu, mais vous êtes en vie : la mort est rare. Une défaite coûte surtout du temps, environ un jour, "
   "et le butin. Soignez-vous, puis revenez plus fort ou mieux accompagné."),
 c("fin_de_journee", "le premier crépuscule (panneau « Finir la journée »)", "La fin de la journée",
   "Le soir, le groupe se repose et mange ses rations. Plus il reste d'actions libres, plus le repos est long. "
   "À l'aube, le rapport de la nuit résume ce qui a changé dans le monde."),
 c("niveau", "la première montée de niveau", "Un niveau de plus",
   "Votre héros gagne en force. Choisissez ses nouvelles capacités à l'écran de montée de niveau. "
   "Rien ne presse : le choix ne coûte pas de temps."),
 c("auberge", "la première visite à l'auberge", "L'auberge",
   "On y recrute des compagnons et on y entend des rumeurs. Un compagnon se paie et a son caractère : "
   "bien traité, il vous suit partout. Les rumeurs de taverne ne sont pas toujours vraies."),
 c("marchand", "le premier achat ou la première vente chez un marchand", "Les marchands",
   "Les prix dépendent de ce que la faction du marchand pense de vous. Aidez-la et ses prix baissent. "
   "Fâchez-la et elle peut refuser de vous vendre."),
 c("voyage_long", "le premier ordre de voyage de plus d'une journée", "Le voyage",
   "Un long voyage dure plusieurs jours. Emportez assez de rations pour tout le groupe. "
   "Le voyage s'arrête si quelque chose vous barre la route."),
 c("anneau_2", "le premier chemin qui entre dans l'anneau 2 (conseil d'anneau de [01])", "Plus loin de la ville",
   "Plus on s'éloigne de la ville, plus les monstres sont forts. Le niveau conseillé s'affiche à l'entrée de chaque anneau. "
   "Il n'interdit rien : à vous de juger."),
]

T = {
 "_regle": "Conseils du début de partie (fil [04], Proposé). Chacun s'affiche une seule fois, dans un encadré qui ne bloque pas "
           "la carte, avec un bouton « Compris ». Aucun coût de temps, aucun effet sur les règles ni sur la seed. "
           "La sauvegarde garde les conseils déjà vus. Option dans les réglages : « Afficher les conseils » (oui par défaut).",
 "bouton": "Compris",
 "conseils": CONSEILS,
}

def verifier(t):
    err = []
    ids = [x["id"] for x in t["conseils"]]
    if len(ids) != len(set(ids)): err.append("ids en double")
    if len(ids) != 11: err.append(f"{len(ids)} conseils au lieu de 11 (Règles du jeu)")
    for x in t["conseils"]:
        phrases = [p for p in re.split(r"(?<=[.!?:])\s", x["texte"]) if p]
        if len(x["texte"]) > 260: err.append(f"{x['id']} : trop long ({len(x['texte'])} signes)")
        if "—" in x["texte"] + x["titre"]: err.append(f"{x['id']} : tiret cadratin")
        if "%" in x["texte"]: err.append(f"{x['id']} : pourcentage affiché")
    return err

if __name__ == "__main__":
    e = verifier(T)
    json.dump(T, open(os.path.join(ICI, "textes", "conseils_textes.json"), "w"), ensure_ascii=False, indent=1)
    print(len(T["conseils"]), "conseils ; vérification :", "aucune erreur" if not e else "\n".join(e))
