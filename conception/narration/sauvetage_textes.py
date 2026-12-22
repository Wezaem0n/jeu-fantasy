# -*- coding: utf-8 -*-
"""[04] Suite narrative « emporté au repaire » (demande de [02], 2.8). Provisoire.

python3 sauvetage_textes.py -> textes/sauvetage_textes.json, vérifié (familles couvrant toutes les
espèces de combat/v1/profils_ia_v1.json qui emportent un corps, marqueurs connus, pas de tiret cadratin).

Règles de [02] reprises telles quelles : un héros à terre tiré au hasard est emporté au repaire de la
zone ; les autres se réveillent à 1 PV avec 1 niveau d'épuisement ; le héros emporté vit 3 jours
(Provisoire), puis meurt ; le repaire devient un petit donjon avec les monstres blessés du combat.
Seul : 3 tentatives d'évasion, une par aube, Force ou Dextérité DD 15 ; réussite = sortie à 1 PV sans
équipement ; 3 échecs = le héros meurt ; si c'était le dernier héros, la partie est perdue (décision du 15 déc., plus de nouveau héros).
"""
import json, os, re
ICI = os.path.dirname(os.path.abspath(__file__))
PROFILS = "/mnt/project-files/combat/v1/profils_ia_v1.json"

MARQUEURS = {
 "emporte": "nom du héros emporté",
 "survivants": "noms des héros qui se réveillent (« Aldric et Mira »)",
 "espece": "le groupe vainqueur, au pluriel ou au singulier (« les goules », « l'ours »)",
 "repaire": "nom du repaire (« la crypte du Vallon »), tiré de la famille",
 "a_repaire": "« à la crypte du Vallon » / « au terrier »",
 "jours": "jours qui restent avant la mort du héros emporté",
 "direction": "direction du repaire depuis le lieu du combat (« vers le nord »)",
}

# Le cœur commun de la quête, complété par la couleur de chaque famille.
QUETE = {
 "type": "sauver", "taille": "selon les monstres du repaire (règle du tableau, tableau.py)",
 "donneur": "aucun : quête personnelle, ouverte au réveil des survivants, sans récompense en or ni renommée",
 "delai_jours": 3,
 "compte_a_rebours": "affiché dans le journal et sur la carte (« {emporte} : encore {jours} jours ») ; vérifié à l'aube",
 "fins": {
  "sauve_a_temps": "le héros emporté est libéré vivant (captif_libere) avant la 3e aube : il revient à 1 PV, avec 1 niveau d'épuisement",
  "trouve_mort": "les héros entrent dans le repaire après la 3e aube : le corps est là ; résurrection seulement si on rapporte le corps à un grand temple de sa religion (D-1214-RESU-TEMPLES)",
  "jamais_retrouve": "personne n'entre dans le repaire dans les 30 jours : le corps est perdu, pas de résurrection",
 },
}

def fam(especes, repaires, accroches, rappels, sauve, mort, perdu, reveil_solo, force, dex, evade, echec, fin_solo):
    return {"especes": especes, "repaires": repaires, "accroche_reveil": accroches,
            "rappel": rappels, "sauve_a_temps": sauve, "trouve_mort": mort, "jamais_retrouve": perdu,
            "solo": {"reveil": reveil_solo, "tentative": {"force": force, "dexterite": dex},
                     "reussite": evade, "echec": echec, "echec_final": fin_solo}}

FAMILLES = {
 "garde_manger": fam(
  ["Goule", "Blême (ghast)", "Ogre", "Géant des collines"],
  ["la fosse aux os", "le charnier", "la cave aux crochets"],
  ["{survivants} se réveillent dans la boue, la tête lourde. {emporte} n'est plus là. Des traces de pieds nus s'éloignent {direction}, avec un sillon : on l'a traîné.",
   "Quand {survivants} rouvrent les yeux, {espece} sont partis. {emporte} aussi. Ils ne l'ont pas achevé : ils le gardent pour plus tard."],
  {"3": "{espece} gardent {emporte} {a_repaire}. Ils ne mangent pas tout de suite. Il reste {jours} jours.",
   "2": "{emporte} est toujours {a_repaire}. Il reste {jours} jours, peut-être moins.",
   "1": "Dernier jour. Si personne n'arrive avant l'aube, {espece} passeront à table."},
  "Dans un coin {de_repaire}, entre les os, {emporte} respire encore. Il a les poignets liés et ne parle pas, mais il vous a reconnus.",
  "Vous arrivez trop tard. Il ne reste de {emporte} que ce que {espece} n'ont pas voulu. Il faudra porter le corps à un grand temple, et beaucoup d'or.",
  "Personne n'est venu chercher {emporte}. {repaire} a gardé son secret.",
  "{emporte} se réveille dans le noir, suspendu par les poignets. L'odeur est insoutenable. Quelque part, quelque chose mâche.",
  "{emporte} tire sur ses liens de toutes ses forces.",
  "{emporte} se tord pour faire glisser une main hors de la corde.",
  "La corde cède. {emporte} rampe entre les os jusqu'à l'air libre, sans armes, sans armure, mais vivant.",
  "Les liens tiennent. Un bruit de pas : {espece} viennent voir si la viande est toujours fraîche.",
  "À la troisième aube, {espece} reviennent avec faim. L'histoire de {emporte} s'arrête ici. Un autre prendra la suite."),
 "taniere": fam(
  ["Loup", "Hyène", "Lion", "Ours (brun, noir, polaire)", "Sanglier", "Hibours (owlbear)", "Chimère"],
  ["la tanière", "la grotte aux ossements", "le fourré épais"],
  ["{survivants} se relèvent péniblement. Des traces de sang mènent {direction}. {espece} ont emporté {emporte} dans leur tanière.",
   "Plus un bruit dans la clairière. {emporte} a disparu ; des touffes de poils et des traînées rouges montrent le chemin."],
  {"3": "{emporte} a été traîné jusqu'à {repaire}. Les bêtes nourrissent leurs petits. Il reste {jours} jours.",
   "2": "On entend parfois des grognements du côté {de_repaire}. Il reste {jours} jours.",
   "1": "Dernier jour pour {emporte}."},
  "Au fond {de_repaire}, sous un tas de feuilles, {emporte} est vivant. Mordu, couvert de terre, mais vivant.",
  "Les bêtes n'ont pas attendu. Ce qui reste de {emporte} est au fond {de_repaire}.",
  "Personne n'a trouvé {repaire}. Les bêtes, elles, ont trouvé leur repas.",
  "{emporte} reprend conscience dans une odeur de fauve. Des petits jouent avec sa botte.",
  "{emporte} pousse le rocher qui ferme le fond de la tanière.",
  "{emporte} attend que les adultes dorment et se glisse vers la sortie.",
  "{emporte} est dehors. Il court sans se retourner, à demi nu, jusqu'à ce que la forêt s'éclaircisse.",
  "Une bête relève la tête et grogne. {emporte} se fige et attend la prochaine aube.",
  "La meute rentre de la chasse bredouille. Pour {emporte}, c'est fini. Un autre prendra la suite."),
 "nid": fam(
  ["Aigle géant", "Roc", "Griffon", "Hippogriffe", "Vouivre", "Cocatrix"],
  ["le nid de la falaise", "l'aire au sommet du pic", "le nid de branches mortes"],
  ["{survivants} se réveillent seuls. Une ombre immense est passée au-dessus d'eux : {espece} ont emporté {emporte} dans les airs, {direction}.",
   "Des plumes, du sang, et le ciel vide. {emporte} a été enlevé vers les hauteurs."],
  {"3": "{emporte} est quelque part dans {repaire}. Il reste {jours} jours.",
   "2": "On voit tourner {espece} au-dessus des falaises. Il reste {jours} jours.",
   "1": "Dernier jour. Les petits du nid ont faim."},
  "Tout en haut, au bord du nid, {emporte} s'accroche à une branche. Il vous voit et rit, d'un rire nerveux.",
  "Le nid est vide de vie. {emporte} y est, mais trop tard.",
  "Personne n'a pu atteindre {repaire}. Le vent garde ce qui reste de {emporte}.",
  "{emporte} se réveille au bord du vide, dans un nid immense. Le sol est à cent mètres.",
  "{emporte} arrache une longue branche du nid pour s'en faire une prise.",
  "{emporte} descend la paroi, prise après prise, sans regarder en bas.",
  "Ses pieds touchent enfin le sol. {emporte} tremble, mais il est sauf.",
  "Une prise cède. {emporte} remonte de justesse dans le nid.",
  "Le parent revient avec le vent du matin. {emporte} ne verra pas le soir. Un autre prendra la suite."),
 "terrier": fam(
  ["Ankheg", "Bulette", "Ver pourpre"],
  ["le terrier", "les galeries sous la plaine", "le trou béant"],
  ["Le sol s'est refermé. {emporte} a été tiré sous terre. Une galerie part {direction}.",
   "{survivants} se réveillent au bord d'un trou. {emporte} est dessous, quelque part."],
  {"3": "{emporte} est dans les galeries {de_repaire}. Il reste {jours} jours.",
   "2": "Le sol tremble parfois. Il reste {jours} jours.",
   "1": "Dernier jour pour {emporte}."},
  "Au bout d'une galerie, coincé dans la terre, {emporte} gratte encore. Il est vivant.",
  "Les galeries ne rendent qu'un corps.",
  "Personne n'est descendu dans {repaire}. La terre garde {emporte}.",
  "{emporte} se réveille dans la terre, à peine de quoi respirer.",
  "{emporte} pousse de toutes ses forces contre la terre meuble.",
  "{emporte} se faufile dans une fissure trop étroite pour la bête.",
  "{emporte} jaillit de terre en pleine lumière, couvert de boue, vivant.",
  "La galerie s'effondre un peu plus. {emporte} attend l'aube suivante.",
  "Le sol vibre une dernière fois. Un autre prendra la suite de {emporte}."),
 "cocon": fam(
  ["Araignée géante", "Mimique"],
  ["le bois aux toiles", "la grotte tapissée de soie", "la salle piégée"],
  ["Des fils de soie partent {direction}. {emporte} a été emballé et emporté vivant.",
   "{survivants} se réveillent collés au sol par des fils. {emporte} n'est plus là."],
  {"3": "{emporte} pend dans un cocon {a_repaire}. Il reste {jours} jours.",
   "2": "Le poison engourdit {emporte}. Il reste {jours} jours.",
   "1": "Dernier jour : le cocon ne bouge presque plus."},
  "Un cocon bouge encore. Vous le tranchez : c'est {emporte}, engourdi mais vivant.",
  "Le cocon ne bouge plus. Il faudra trouver un grand temple.",
  "Personne n'a trouvé {repaire}. Les toiles gardent leur prise.",
  "{emporte} se réveille emballé dans la soie, la tête en bas.",
  "{emporte} tend les muscles pour déchirer le cocon.",
  "{emporte} fait glisser sa dague cachée entre deux fils.",
  "Le cocon se déchire. {emporte} tombe au sol, se relève et s'enfuit.",
  "La soie tient. Le poison fait son œuvre.",
  "Le poison a gagné. Un autre prendra la suite de {emporte}."),
 "racines": fam(
  ["Sylvanien (treant)", "Arbre éveillé", "Brindilles malfaisantes (blights)"],
  ["le cœur du bois", "le cercle d'arbres morts", "le hallier noir"],
  ["Des racines ont traîné {emporte} {direction}, vers le cœur du bois.",
   "{survivants} se réveillent dans les feuilles. {emporte} a été emporté par la forêt elle-même."],
  {"3": "{emporte} est pris dans les racines {de_repaire}. Il reste {jours} jours.",
   "2": "Les racines serrent un peu plus chaque jour. Il reste {jours} jours.",
   "1": "Dernier jour : la forêt va digérer {emporte}."},
  "{emporte} est pris dans les racines, mais il respire. Vous le dégagez à la hache.",
  "Les racines ont fini leur œuvre. Il faudra trouver un grand temple.",
  "Personne n'est revenu dans {repaire}. Un arbre de plus y pousse.",
  "{emporte} se réveille enserré par les racines, enfoncé dans la terre noire.",
  "{emporte} tire pour arracher une racine.",
  "{emporte} se tortille pour glisser hors de l'étreinte.",
  "La racine casse. {emporte} sort du bois en titubant.",
  "Les racines se resserrent.",
  "La forêt garde {emporte}. Un autre prendra la suite."),
 "crypte": fam(
  ["Squelette", "Zombie", "Ombre", "Feu follet"],
  ["la crypte oubliée", "le tertre des morts", "le marais aux lueurs"],
  ["{survivants} se réveillent dans le froid. {espece} ont emporté {emporte} {direction}, sans un bruit, comme on porte un des leurs.",
   "{emporte} a disparu. Les morts n'achèvent pas : ils rangent."],
  {"3": "{emporte} a été déposé {a_repaire}. Il reste {jours} jours.",
   "2": "Le froid de {repaire} ronge {emporte}. Il reste {jours} jours.",
   "1": "Dernier jour : les morts attendent qu'il les rejoigne."},
  "Allongé sur une dalle, au milieu des morts, {emporte} ouvre les yeux. Il est glacé, mais vivant.",
  "{emporte} est allongé parmi les morts. Il est des leurs à présent. Il faudra trouver un grand temple.",
  "Personne n'est descendu dans {repaire}. Il compte un mort de plus.",
  "{emporte} se réveille sur une dalle de pierre, dans le noir. Autour de lui, des formes immobiles.",
  "{emporte} pousse la lourde dalle qui ferme le caveau.",
  "{emporte} se glisse sans bruit entre les morts, vers une faible lueur.",
  "{emporte} sort au grand air. Il ne s'était jamais réjoui d'une aube grise à ce point.",
  "Un mort se tourne vers lui. {emporte} se couche et attend.",
  "Le froid gagne. {emporte} rejoint les morts. Un autre prendra la suite."),
 "gardien": fam(
  ["Armure animée", "Gargouille"],
  ["la salle gardée", "la tour en ruine", "le cachot oublié"],
  ["{espece} ont soulevé {emporte} et l'ont porté {direction}, vers ce qu'ils gardent.",
   "{survivants} se réveillent seuls. Les gardiens ont fait un prisonnier."],
  {"3": "{emporte} est enfermé dans {repaire}. Il reste {jours} jours.",
   "2": "Ni eau ni pain pour {emporte}. Il reste {jours} jours.",
   "1": "Dernier jour : la soif aura raison de lui."},
  "Derrière une grille rouillée, {emporte} vous attend, la gorge sèche.",
  "Trop tard : {emporte} est mort de soif derrière la grille.",
  "Personne n'a trouvé {repaire}. La grille ne s'est jamais rouverte.",
  "{emporte} se réveille derrière une grille, dans une salle de pierre.",
  "{emporte} secoue la grille de toutes ses forces.",
  "{emporte} glisse le bras entre les barreaux pour atteindre le loquet.",
  "La grille s'ouvre. {emporte} passe devant le gardien immobile et s'en va.",
  "La grille ne bouge pas. Le gardien n'a pas bougé non plus.",
  "La soif l'emporte. Un autre prendra la suite de {emporte}."),
 "celeste": fam(
  ["Licorne", "Qilin (ki-rin)", "Cheval (de selle, de trait, de guerre)"],
  ["la clairière sacrée", "le vallon secret", "la prairie cachée"],
  ["{emporte} a été emporté {direction}. Les traces sont légères, presque invisibles.",
   "{survivants} se réveillent. {emporte} a disparu, sans trace de lutte."],
  {"3": "{emporte} est dans {repaire}. Il reste {jours} jours.",
   "2": "Il reste {jours} jours.",
   "1": "Dernier jour pour {emporte}."},
  "{emporte} est étendu dans l'herbe, vivant.",
  "{emporte} est étendu dans l'herbe, sans vie.",
  "Personne n'a trouvé {repaire}.",
  "{emporte} se réveille dans une clairière inconnue.",
  "{emporte} se lève et cherche la sortie.",
  "{emporte} se glisse hors du vallon.",
  "{emporte} retrouve le chemin.",
  "{emporte} tourne en rond.",
  "{emporte} ne retrouvera pas le chemin. Un autre prendra la suite."),
}

def verifier(fichier):
    err = []
    connus = set(MARQUEURS) | {"de_repaire"}
    texte = json.dumps(fichier, ensure_ascii=False)
    for m in set(re.findall(r"\{([a-z_]+)\}", texte)):
        if m not in connus:
            err.append(f"marqueur inconnu {{{m}}}")
    if "—" in texte:
        err.append("tiret cadratin")
    prof = json.load(open(PROFILS))["monstres"]
    items = prof.items() if isinstance(prof, dict) else [(x.get("nom"), x) for x in prof]
    emportent = {k for k, v in items if "emporte" in str(v.get("apres_victoire", ""))}
    couvertes = {e for f in FAMILLES.values() for e in f["especes"]}
    for e in sorted(emportent - couvertes):
        err.append(f"espèce sans famille : {e}")
    return err, len(emportent)

if __name__ == "__main__":
    MARQUEURS["de_repaire"] = "« de la crypte du Vallon » / « du terrier »"
    out = {"_regle": "Suite « emporté au repaire » (demande de [02], 2.8), Provisoire, fil [04]. Textes jouables pour [06].",
           "marqueurs": MARQUEURS, "quete_sauvetage": QUETE, "evasion_solo": {
              "regle": "seul (aucun survivant) : 3 tentatives, une par aube ; le joueur choisit Force ou Dextérité, DD 15 ; réussite = sortie à 1 PV sans équipement, l'équipement reste au repaire ; 3 échecs = le héros meurt ; si c'était le dernier héros, la partie est perdue (décision du 15 déc., plus de nouveau héros)",
              "chance_affichee": "le % de réussite est affiché avant le choix (règle Validée des tests en %)"},
           "choix_famille": "par espèce du groupe vainqueur (liste « especes » de chaque famille) ; repaire et variante d'accroche tirés par le flux « quete », id du sauvetage, « texte »",
           "familles": FAMILLES}
    err, n = verifier(out)
    os.makedirs(os.path.join(ICI, "textes"), exist_ok=True)
    json.dump(out, open(os.path.join(ICI, "textes", "sauvetage_textes.json"), "w"), ensure_ascii=False, indent=1)
    print(f"{len(FAMILLES)} familles, {n} espèces qui emportent un corps dans les profils de [02]")
    print("\n".join(err) if err else "vérification : aucune erreur")
