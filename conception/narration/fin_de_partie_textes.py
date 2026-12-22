"""Écran de défaite : tous les héros sont morts (décision d'Alexandre du 15 déc. : plus de nouveau héros).
Écrit textes/fin_de_partie_textes.json et le vérifie. Fil [04], Proposé."""
import json, os, re
ICI = os.path.dirname(os.path.abspath(__file__))

MARQUEURS = {
 "heros": "nom du héros principal", "dernier": "nom du dernier héros mort", "jour": "jour de la mort du dernier héros",
 "annee": "année en jeu", "cause": "cause de la dernière mort, en minuscules (« tué par un dragon rouge »)",
 "lieu": "lieu de la dernière mort", "ville": "la ville du joueur", "niveau_ville": "niveau de la ville (Campement à Cité)",
 "habitants": "habitants à la fin", "or": "or au trésor", "niveau": "plus haut niveau atteint par un héros",
 "quetes": "quêtes réussies", "histoires": "histoires terminées par une bonne fin", "monstres": "monstres tués",
 "nommes": "ennemis nommés tués", "finale": "titre de la finale si elle a eu lieu, sinon rien",
 "faction_amie": "faction la plus amicale", "faction_ennemie": "faction la plus hostile", "seed": "graine de la partie",
}

T = {
 "_regle": "Écran de défaite (fil [04], Proposé). S'ouvre à l'aube qui suit la mort du dernier héros, quand plus aucune "
           "résurrection n'est possible (aucun héros vivant pour porter un corps). Aucun coût, aucune action ensuite : "
           "la sauvegarde est close. Une variante tirée par le flux « textes », « fin_de_partie ».",
 "marqueurs": MARQUEURS,
 "titre": "Plus personne ne marche sous votre bannière",
 "annonce": ["{dernier} est tombé le jour {jour}, {cause}, près de {lieu}. Il était le dernier.",
             "Le jour {jour}, {dernier} est mort {cause}. Personne n'était là pour le relever."],
 "ville": {
  "_quand": "selon l'état de la ville du joueur à ce moment",
  "debout": "{ville} est toujours debout. On y racontera longtemps vos exploits, puis on les oubliera doucement.",
  "detruite": "{ville} n'est plus qu'un souvenir. Le vent souffle sur ses ruines.",
  "sans_ville": "Vous n'aviez pas de ville. Seules les routes se souviennent de vous."},
 "resume": {
  "_quand": "liste affichée sous l'annonce, une ligne par valeur ; une ligne dont la valeur est 0 ou vide n'est pas affichée",
  "lignes": [
   "Durée : {jour} jours, an {annee}",
   "Ville : {ville}, {niveau_ville}, {habitants} habitants, {or} pièces d'or au trésor",
   "Plus haut niveau atteint : {niveau}",
   "Quêtes réussies : {quetes}",
   "Histoires bien terminées : {histoires}",
   "Monstres tués : {monstres}, dont {nommes} ennemis nommés",
   "Finale : {finale}",
   "Plus fidèle alliée : {faction_amie} · Pire ennemie : {faction_ennemie}",
   "Graine de la partie : {seed}"]},
 "epitaphe": {
  "_quand": "une phrase de conclusion, choisie selon la partie (première condition remplie, dans cet ordre)",
  "finale_gagnee": "Vous avez sauvé le monde une fois. C'est plus que la plupart des héros.",
  "beaucoup_d_histoires": "Le monde a changé grâce à vous. Les bardes chanteront vos noms.",
  "ville_cite": "Vous laissez une cité. C'est la plus belle des épitaphes.",
  "partie_courte": "Votre histoire a été courte. Le monde est dur pour les nouveaux venus.",
  "defaut": "Votre aventure s'arrête ici. D'autres viendront."},
 "boutons": {"nouvelle_partie": "Nouvelle partie", "meme_graine": "Rejouer la même graine", "menu": "Menu principal"},
 "avertissement_dernier_heros": {
  "_quand": "rapport de l'aube, quand il ne reste qu'un seul héros vivant (une fois par partie)",
  "texte": "{dernier} est le dernier héros. S'il tombe, l'aventure s'arrête."},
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
    json.dump(T, open(os.path.join(ICI, "textes", "fin_de_partie_textes.json"), "w"), ensure_ascii=False, indent=1)
    print("vérification :", "aucune erreur" if not e else "\n".join(e))
