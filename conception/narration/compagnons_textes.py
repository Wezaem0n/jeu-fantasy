"""Dialogues des compagnons selon l'affinité de [03] (progression-groupe/affinite_compagnons.json).
Écrit textes/compagnons_textes.json et le vérifie. Fil [04], Proposé."""
import json, os, re
ICI = os.path.dirname(os.path.abspath(__file__))

MARQUEURS = {
 "heros": "nom du héros principal",
 "nom": "nom du compagnon qui parle",
 "autre": "nom de l'autre membre de la paire (celui qui part, qui trahit, qui est mort, l'élève…)",
 "or": "pièces d'or volées (trahison par vol de la bourse)",
 "jours": "jours de solde impayée",
}
PALIERS_LOYAUTE = [  # affinité du compagnon avec le héros principal (= sa loyauté)
 {"id": "devoue", "min": 50, "max": 100}, {"id": "fidele", "min": 20, "max": 49},
 {"id": "neutre", "min": -19, "max": 19}, {"id": "froid", "min": -59, "max": -20},
 {"id": "hostile", "min": -100, "max": -60}]
PALIERS_PAIRE = [  # affinité entre celui qui parle et {autre}
 {"id": "proche", "min": 60, "max": 100}, {"id": "ami", "min": 20, "max": 59},
 {"id": "neutre", "min": -19, "max": 19}, {"id": "rival", "min": -59, "max": -20},
 {"id": "rancune", "min": -100, "max": -60}]

T = {
 "_regle": "Dialogues des compagnons (fil [04], Proposé), d'après affinite_compagnons.json de [03]. "
           "Une phrase tirée par le flux « dialogue », id du compagnon, situation, jour. "
           "Le code remplit les marqueurs puis met une majuscule au premier caractère.",
 "marqueurs": MARQUEURS,
 "paliers_loyaute": PALIERS_LOYAUTE,
 "paliers_paire": PALIERS_PAIRE,

 # ---------------------------------------------------------------- 1. ordres risqués
 "ordre_risque": {
  "_quand": "le joueur donne un ordre risqué (fil [03]). Le palier de cohésion décide s'il y a un refus (Tendu 25 %, Brisé 50 %) ; "
            "une loyauté de 50 ou plus accepte toujours. Phrase d'acceptation : 1 fois sur 3 seulement, pour ne pas lasser.",
  "accepte": {
   "devoue": ["J'y vais, {heros}. Couvre-moi.", "Si c'est toi qui le demandes, ça me suffit.", "Encore une folie ? Allons-y."],
   "fidele": ["D'accord. Mais tu me revaudras ça.", "C'est risqué. Je le fais quand même.", "Bien. On fait comme tu dis."],
   "neutre": ["Si c'est l'ordre…", "Je le fais. Pour la paie.", "Ça ne me plaît pas, mais d'accord."],
   "froid": ["Je le fais. Ne t'habitue pas.", "Encore moi en première ligne. Comme par hasard.", "Bien. Mais je m'en souviendrai."],
   "hostile": ["Tu veux me voir mourir, c'est ça ?", "J'y vais. Pas pour toi.", "Un jour, c'est toi qui iras devant."]},
  "accepte_malgre_le_groupe": {
   "_quand": "groupe Tendu ou Brisé, mais loyauté de 50 ou plus : il accepte quand même",
   "phrases": ["Les autres traînent les pieds. Pas moi.", "Je ne suis pas d'accord avec eux. Je te suis.",
               "Laisse-les râler, {heros}. Je suis là."]},
  "refus": {
   "_quand": "le tirage de refus tombe ; le compagnon garde son tour et agit seul",
   "Tendu": ["Non. Pas cette fois.", "C'est du suicide. Trouve quelqu'un d'autre.", "Je ne bouge pas. Pas pour ça."],
   "Brisé": ["Tu nous as menés assez loin dans la boue. Non.", "Fais-le toi-même, {heros}.",
             "Je ne risque plus ma peau pour toi."]},
  "journal_refus": "{nom} refuse l'ordre : le groupe est {cohesion}.",
 },

 # ---------------------------------------------------------------- 2. départs
 "depart": {
  "_quand": "il quitte le groupe à l'aube suivante ; la phrase est dite au moment de la décision, la ligne de journal à l'aube",
  "causes": {
   "solde_impayee": {
    "_quand": "7e jour d'affilée sans solde",
    "phrases": ["Sept jours sans solde, {heros}. Je ne travaille pas pour rien.",
                "Pas d'or, pas d'épée. C'était le marché.",
                "Je m'en vais. Paie tes gens, la prochaine fois."],
    "journal": "{nom} est parti à l'aube : {jours} jours sans solde."},
   "groupe_brise": {
    "_quand": "groupe Brisé : chaque semaine, 10 % que le moins loyal parte",
    "phrases": ["Ce groupe est fini. Je ne veux pas mourir avec lui.",
                "On ne se fait plus confiance. Moi, je pars.",
                "Bonne chance. Vous en aurez besoin."],
    "journal": "{nom} a quitté le groupe à l'aube. Personne ne l'a retenu."},
   "loyaute_au_plus_bas": {
    "_quand": "affinité avec le héros principal à −100 : il part aussitôt, avec son équipement",
    "phrases": ["J'en ai assez de toi, {heros}. Adieu.",
                "Ne me cherche pas. Ne me suis pas.",
                "Garde ton or. Je garde mes affaires et je pars."],
    "journal": "{nom} est parti sur-le-champ, avec son équipement."}},
  "reaction_des_autres": {
   "_quand": "chaque membre restant qui a une paire avec celui qui part ; palier de sa paire avec {autre}",
   "proche": ["{autre}, reste… Non ? Alors prends soin de toi.", "Je n'aurais jamais cru le voir partir.",
              "Il va me manquer, cet entêté."],
   "ami": ["Dommage. C'était un bon compagnon.", "Bonne route, {autre}.", "On aurait pu faire mieux pour le garder."],
   "neutre": ["Un de moins à nourrir.", "Il a fait son choix.", "Bon. On continue ?"],
   "rival": ["Tant mieux. On respire.", "Je ne vais pas pleurer.", "Il ne valait pas sa paie."],
   "rancune": ["Bon débarras.", "Qu'il ne repasse jamais par ici.", "Enfin."]},
 },

 # ---------------------------------------------------------------- 3. trahison
 "trahison": {
  "_quand": "loyauté de −80 ou moins dans un groupe Brisé : il trahit au lieu de partir (fil [03])",
  "vol_de_la_bourse": {
   "_quand": "25 % : il vole la bourse du groupe et disparaît pendant la nuit",
   "journal": "À l'aube, {nom} a disparu avec {or} pièces d'or de la bourse.",
   "mot_laisse": ["« Ma part. Avec les intérêts. »", "« Tu ne payais pas assez. Je me suis servi. »",
                  "« Ne me cherche pas, {heros}. »"]},
  "passe_a_l_ennemi": {
   "_quand": "sinon : au combat suivant, il change de camp au début du premier tour",
   "phrases": ["J'ai trouvé de meilleurs amis, {heros}.", "Désolé. Non, en fait, pas désolé.",
               "Tu aurais dû mieux me traiter."],
   "journal": "{nom} a trahi le groupe en plein combat et s'est battu contre vous."},
  "reaction_des_autres": {
   "_quand": "chaque membre restant, selon sa paire avec le traître {autre}",
   "proche": ["{autre}… pourquoi ?", "Je lui faisais confiance. Je lui confiais ma vie.", "Je ne comprends pas. Je ne comprendrai jamais."],
   "ami": ["Je n'aurais pas cru ça de lui.", "Le traître. Et moi qui le défendais.", "Ça fait mal."],
   "neutre": ["Il fallait s'y attendre.", "Un traître de plus dans ce monde.", "Comptons ce qui reste."],
   "rival": ["Je vous l'avais dit.", "J'ai toujours su qu'il était pourri.", "Personne ne m'écoute jamais."],
   "rancune": ["Laissez-le-moi.", "La prochaine fois que je le vois, il est mort.", "Enfin, il montre son vrai visage."]},
 },

 # ---------------------------------------------------------------- 4. deuil
 "deuil": {
  "_quand": "un membre est mort et le joueur renonce à le ressusciter (ou le corps est perdu). "
            "Chaque survivant parle, selon sa paire avec le mort {autre}, au repos suivant.",
  "choc": {"_quand": "au moment de la mort, avant toute décision de résurrection : une phrase d'un compagnon présent",
           "phrases": ["{autre} ! Non !", "Il ne respire plus…", "On peut encore le ramener. Il faut trouver un grand temple."]},
  "proche": ["Il est mort à ma place. Je ne l'oublierai pas.", "Repose en paix, {autre}. Je finirai ce qu'on a commencé.",
             "Je n'ai plus envie de parler. Pas ce soir."],
  "ami": ["C'était un bon compagnon. Le meilleur, peut-être.", "On boira à sa santé ce soir.", "Il méritait mieux que ça."],
  "neutre": ["C'est le métier. Ça finit comme ça.", "On l'enterre, et on repart.", "Je ne le connaissais pas vraiment."],
  "rival": ["On ne s'aimait pas. Ça ne voulait pas dire ça.", "Il était pénible. Il était brave aussi.",
            "Je ne vais pas faire semblant de pleurer."],
  "rancune": ["Je ne dirai rien de gentil. Je ne dirai rien du tout.", "Il ne me manquera pas.", "Le monde est plus calme sans lui."],
  "heros_principal_mort": {
   "_quand": "le héros principal est mort et n'est pas ressuscité (décision du 15 déc. : plus de nouveau héros ; la partie continue tant qu'un héros vit) : chaque compagnon parle selon sa loyauté envers lui.",
   "devoue": ["Je reste. Il l'aurait voulu.", "Je finirai sa route à sa place.", "Je tiendrai sa promesse."],
   "fidele": ["Je reste encore un peu. Pour lui.", "On ne laisse pas son œuvre à moitié faite.", "Je resterai tant que vous tiendrez debout."],
   "neutre": ["Qui me paie, maintenant ?", "Je reste tant que la solde suit.", "Rien ne me retient. Rien ne me chasse non plus."],
   "froid": ["Il n'était pas si bon chef.", "Je ne sais pas si je resterai.", "On verra ce que vaut le suivant."],
   "hostile": ["Je ne le regretterai pas.", "Il nous a menés à ça. Voilà où ça mène.", "Je pars dès que je peux."]},
  "journal": "{autre} est mort. Le groupe porte le deuil.",
 },

 # ---------------------------------------------------------------- 5. liens de paire (bonus)
 "liens": {
  "_quand": "une paire atteint ou perd un lien de [03] ; une phrase, et une ligne de journal",
  "Frères d'armes": {"phrase": ["Avec toi à côté, {autre}, je ne crains rien.", "On fait une bonne équipe, toi et moi.",
                                "Dos à dos, comme d'habitude ?"],
                     "journal": "{nom} et {autre} sont devenus frères d'armes."},
  "Protecteur": {"phrase": ["Personne ne touche à {autre}. Personne.", "Reste derrière moi.", "Je veille sur toi, {autre}."],
                 "journal": "{nom} veille désormais sur {autre}."},
  "Mentor et élève": {"phrase": ["Regarde bien, {autre}. Je ne le montrerai qu'une fois.", "Tu apprends vite.",
                                 "Un jour, tu seras meilleur que moi."],
                      "journal": "{nom} a pris {autre} sous son aile."},
  "Rivalité": {"phrase": ["Je parie que je fais mieux que toi, {autre}.", "Encore toi ? On verra qui frappe le plus fort.",
                          "Tu ne vaux pas mieux que moi."],
               "journal": "{nom} et {autre} sont devenus rivaux."},
  "Rancune": {"phrase": ["Ne compte pas sur moi pour te soigner, {autre}.", "Ne me tourne pas le dos.",
                         "Je ne lèverai pas le petit doigt pour toi."],
              "journal": "{nom} garde rancune à {autre}."},
  "lien_perdu": "{nom} et {autre} : le lien « {lien} » est perdu.",
 },

 # ---------------------------------------------------------------- 6. cohésion du groupe
 "cohesion": {
  "_quand": "le palier de cohésion change ; ligne du rapport de l'aube, puis une phrase d'un compagnon tiré au hasard",
  "monte": {"Soudé": "Le groupe est soudé.", "Uni": "Le groupe est uni.", "Neutre": "Les tensions retombent dans le groupe.",
            "Tendu": "Le groupe va un peu mieux, mais reste tendu."},
  "descend": {"Uni": "Le groupe est un peu moins soudé.", "Neutre": "L'entente du groupe s'effrite.",
              "Tendu": "Le groupe est tendu. Les ordres risqués peuvent être refusés.",
              "Brisé": "Le groupe est brisé. Quelqu'un pourrait partir, ou pire."},
  "phrases": {"Soudé": ["On est bien, tous ensemble.", "Je n'échangerais ce groupe contre rien.", "Prêts à tout."],
              "Uni": ["Ça commence à ressembler à une équipe.", "On se comprend mieux.", "Pas mal, ce groupe."],
              "Neutre": ["On fait le travail. C'est déjà ça.", "Chacun pour soi, mais ensemble.", "Ça pourrait être pire."],
              "Tendu": ["L'ambiance est lourde, ce soir.", "Quelqu'un va finir par craquer.", "On ne se parle plus beaucoup."],
              "Brisé": ["Je ne sais même plus pourquoi je suis là.", "Ce groupe ne tiendra pas.", "Chacun pour soi, maintenant."]},
 },
}
T["marqueurs"]["cohesion"] = "palier de cohésion en minuscules (« tendu », « brisé »)"
T["marqueurs"]["lien"] = "nom du lien perdu"

def verifier(t):
    err, connus = [], set(t["marqueurs"])
    def textes(x, chemin):
        if isinstance(x, str):
            if not chemin.split(".")[-1].startswith("_"): yield chemin, x
        elif isinstance(x, list):
            for i, y in enumerate(x): yield from textes(y, f"{chemin}[{i}]")
        elif isinstance(x, dict):
            for k, v in x.items():
                if not k.startswith("_") and k not in ("marqueurs", "paliers_loyaute", "paliers_paire"):
                    yield from textes(v, f"{chemin}.{k}")
    for c, s in textes(t, "t"):
        for m in re.findall(r"\{(\w+)\}", s):
            if m not in connus: err.append(f"{c} : marqueur inconnu {{{m}}}")
        if "—" in s: err.append(f"{c} : tiret cadratin")
    def listes(x, c):
        if isinstance(x, list) and x and isinstance(x[0], str) and len(x) != 3: err.append(f"{c} : {len(x)} variantes au lieu de 3")
        if isinstance(x, dict):
            for k, v in x.items(): listes(v, f"{c}.{k}")
    listes({k: v for k, v in t.items() if k not in ("paliers_loyaute", "paliers_paire")}, "t")
    lp, pp = [p["id"] for p in PALIERS_LOYAUTE], [p["id"] for p in PALIERS_PAIRE]
    for c, d, ids in [("ordre_risque.accepte", t["ordre_risque"]["accepte"], lp),
                      ("depart.reaction_des_autres", t["depart"]["reaction_des_autres"], pp),
                      ("trahison.reaction_des_autres", t["trahison"]["reaction_des_autres"], pp),
                      ("deuil", t["deuil"], pp), ("deuil.heros_principal_mort", t["deuil"]["heros_principal_mort"], lp)]:
        for i in ids:
            if i not in d: err.append(f"{c} : palier {i} manquant")
    aff = json.load(open(os.path.join(ICI, "..", "progression-groupe", "affinite_compagnons.json")))
    cohe = [p["nom"] for p in aff["effets"]["cohesion_du_groupe"]["paliers"]]
    liens = [l["nom"] for l in aff["effets"]["liens_de_paire"]]
    for p in cohe:
        if p not in t["cohesion"]["phrases"]: err.append(f"cohésion : palier {p} sans phrase")
    for p in cohe[:-1]:
        if p not in t["cohesion"]["descend"] and p != cohe[0]: err.append(f"cohésion : {p} sans texte de descente")
    for p in cohe[1:]:
        if p not in t["cohesion"]["monte"] and p != cohe[-1]: err.append(f"cohésion : {p} sans texte de montée")
    for l in liens:
        if l not in t["liens"]: err.append(f"lien {l} sans texte")
    for p in ("Tendu", "Brisé"):
        if p not in t["ordre_risque"]["refus"]: err.append(f"refus : palier {p} manquant")
    return err

if __name__ == "__main__":
    e = verifier(T)
    json.dump(T, open(os.path.join(ICI, "textes", "compagnons_textes.json"), "w"), ensure_ascii=False, indent=1)
    print("vérification :", "aucune erreur" if not e else "\n".join(e))
