# -*- coding: utf-8 -*-
"""[04] Textes jouables des 18 histoires V1 (intro, étapes, quêtes, choix, conclusions).

python3 histoires_textes.py  -> textes/histoires/<id>.json, vérifiés contre histoires/<id>.json
(mêmes étapes, mêmes fins, chaque marqueur est un rôle de la fiche ou {heros}).

Proposé, fil [04]. Les marqueurs {ROLE} sont remplis par le code avec le nom du rôle ; {heros}
est le héros principal. La version « finale » des trois invasions (horde, dragon, nécromancien)
a ses textes propres (finale à chances égales, Validé le 14 déc.).
"""
import json, os, re
ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "textes", "histoires")

def Q(offre, accepter, refuser, reussite, echec, rappel=None):
    return {"offre": offre, "accepter": accepter, "refuser": refuser, "rappel": rappel, "reussite": reussite, "echec": echec}

def E(n, journal, rumeur_7j, quete=None, rumeur_30j=None, sautee=None, choix=None):
    return {"n": n, "rumeur_30j": rumeur_30j, "rumeur_7j": rumeur_7j, "journal": journal,
            "quete": quete, "choix": choix, "si_sautee": sautee}

def F(journal, epilogue):
    return {"journal": journal, "epilogue": epilogue}

T = {}

T["la_bete_de_la_region"] = {
 "titre": "La bête de la région",
 "intro": "On parle de {BETE} partout autour de {VILLAGE}. Les bergers rentrent les troupeaux avant la nuit.",
 "etapes": [
  E(1, "Les {BETE} pullulent autour de {VILLAGE}. Une meute rôde aux portes.",
    "À {VILLAGE}, on trouve des carcasses de moutons chaque matin. Les {BETE} sont de plus en plus nombreux.",
    Q("Une meute de {BETE} tourne autour du village depuis trois nuits. Elle finira par entrer. Abattez-la avant.",
      "Merci. Les enfants dormiront mieux.", "Alors on barricadera les portes et on priera.",
      "La meute ne reviendra pas. Tenez, c'est tout ce que le village a pu réunir.",
      "La meute est entrée cette nuit. Nous avons enterré des gens ce matin.",
      "Abattre la meute de {BETE} près de {VILLAGE}."),
    rumeur_30j="Les bergers de {VILLAGE} disent que les {BETE} n'ont jamais été aussi nombreux."),
  E(2, "{VILLAGE} paie une prime pour chaque tête de {BETE}.",
    "{VILLAGE} va offrir une prime aux chasseurs.",
    Q("Le conseil a voté une prime : de l'or pour chaque tête de {BETE} rapportée. Il y en a pour tout le monde.",
      "Rapportez les têtes au conseil, on paie comptant.", "Tant pis, d'autres chasseurs viendront.",
      "Belle chasse. Voilà la prime, et notre reconnaissance.", "La saison de chasse est finie. La prime est close.",
      "Rapporter des têtes de {BETE} à {VILLAGE}.")),
  E(3, "Il ne reste presque plus de {BETE} autour de {VILLAGE}. {DRUIDE} est venu plaider pour les derniers.",
    "Un druide est arrivé à {VILLAGE}. Il parle d'équilibre et de bêtes qu'on ne reverra plus.",
    Q("Vous les avez presque tous tués. Il en reste deux ou trois. Laissez-les vivre, et chassez ceux qui les traquent encore.",
      "La forêt s'en souviendra.", "Alors la forêt perdra une part d'elle-même.",
      "Ils vivent. Le cercle n'oublie pas ceux qui épargnent.", "Le dernier est mort. Ce qui suivra, vous l'aurez voulu.",
      "Garder en vie les derniers {BETE} de la zone."),
    sautee="Les {BETE} sont encore nombreux : le druide repart sans rien demander."),
 ],
 "fins": {
  "equilibre": F("Les {BETE} se font plus rares, mais ils sont toujours là.", "La région a trouvé son équilibre. Les {BETE} se reproduisent à nouveau, lentement, et les bergers ont appris à compter avec eux."),
  "disparition": F("Plus aucun {BETE} dans la zone de {VILLAGE}.", "On ne voit plus de {BETE} autour de {VILLAGE}. Leurs proies, elles, se multiplient dans les champs. Les druides ne vous le pardonnent pas tout à fait."),
 },
}

T["la_route_des_marchands"] = {
 "titre": "La route des marchands",
 "intro": "{VILLE_A} et {VILLE_B} ouvrent une route commerciale. Les premières caravanes prennent la route.",
 "etapes": [
  E(1, "Une route relie désormais {VILLE_A} et {VILLE_B}. Les prix baissent un peu.", "On trace une route entre {VILLE_A} et {VILLE_B}."),
  E(2, "Des {BANDITS} ont attaqué une caravane sur la route de {VILLE_B}.",
    "On a vu des hommes armés le long de la route de {VILLE_B}.",
    Q("Ils ont pris trois chariots et tué un cocher. La prochaine caravane part dans une semaine. Accompagnez-la, ou trouvez leur camp.",
      "Je préviens les cochers. Ils seront contents d'avoir de l'escorte.", "Alors je ne sais pas si la route survivra à l'hiver.",
      "La caravane est arrivée entière. La route vivra.", "La caravane n'est jamais arrivée. Plus personne ne veut prendre la route.",
      "Escorter la caravane de {VILLE_A} à {VILLE_B}."),
    rumeur_30j="Les caravaniers de {VILLE_A} parlent d'une bande qui s'installe près de la route."),
  E(3, "{VILLE_B} manque de {RESSOURCE}. Les prix y ont doublé.",
    "À {VILLE_B}, on ne trouve plus de {RESSOURCE}.",
    Q("Plus un grain de {RESSOURCE} à vendre ici. Apportez-en, je paie le double du prix normal.",
      "Faites vite, avant qu'un autre ne vous devance.", "Dommage. Quelqu'un d'autre fera fortune.",
      "Parfait. Comme promis : le double, et un peu plus.", "Trop tard. La pénurie a fait ses dégâts.",
      "Livrer du {RESSOURCE} à {VILLE_B}.")),
  E(4, "La route a tenu : une grande foire s'ouvre à {VILLE_A}.",
    "Les marchands de toute la région convergent vers {VILLE_A} pour une foire.",
    sautee="La route n'est pas sûre : pas de foire cette année."),
 ],
 "fins": {
  "route_coupee": F("La route de {VILLE_B} est coupée.", "Les caravanes ne passent plus entre {VILLE_A} et {VILLE_B}. Chacune vit sur ses réserves, et tout coûte un peu plus cher."),
  "route_sure": F("La route entre {VILLE_A} et {VILLE_B} est sûre.", "Les caravanes passent sans escorte. Les prix ont baissé dans les deux villes, et les marchands disent votre nom avec respect."),
 },
}

T["les_colons"] = {
 "titre": "Les colons",
 "intro": "{VILLE} est trop pleine. Des familles de {ESPECE} veulent fonder un hameau plus loin.",
 "etapes": [
  E(1, "Dix familles quittent {VILLE} pour s'installer à {CASE}.",
    "À {VILLE}, des familles chargent leurs charrettes.",
    Q("Dix familles partent fonder un hameau à {CASE}. Elles ne savent pas se battre. Veillez à ce qu'elles arrivent.",
      "Elles partent à l'aube. Merci.", "Elles partiront quand même. Que les dieux les gardent.",
      "Ils sont arrivés et ont déjà planté les premiers piquets.", "Le convoi n'est jamais arrivé à {CASE}.",
      "Escorter les colons jusqu'à {CASE}.")),
  E(2, "Des {MONSTRE} ont surgi près du chantier de {CASE}.",
    "Les colons de {CASE} entendent des bruits dans la grotte voisine.",
    Q("Des {MONSTRE} sont sortis de la grotte. Ils ont tué deux bêtes et blessé un homme. Sans vous, nous ne passerons pas l'hiver.",
      "Faites vite. Les enfants dorment dans les charrettes.", "Alors nous reviendrons à {VILLE}, si nous le pouvons.",
      "La grotte est vide. Le hameau peut grandir.", "Nous abandonnons. Ce lieu est maudit.",
      "Nettoyer le nid près de {CASE}."),
    rumeur_30j="On dit qu'une grotte près de {CASE} n'est pas vide."),
  E(3, "Le hameau de {CASE} veut se gouverner seul.",
    "À {CASE}, on parle de liberté.",
    Q("Nous avons tout bâti nous-mêmes. Nous voulons décider seuls. Êtes-vous avec nous ?",
      "Merci. Nous nous en souviendrons.", "Alors nous déciderons sans vous.",
      "Le hameau a trouvé sa voie.", "Le hameau reste amer.",
      "Répondre aux colons de {CASE}."),
    choix=[{"option": "Soutenir la colonie", "texte": "Vous êtes libres. Que ce hameau prospère."},
           {"option": "La garder", "texte": "Vous restez des nôtres. En échange, l'impôt baissera."}],
    sautee="Il n'y a plus de colonie à {CASE}."),
 ],
 "fins": {
  "colonie_perdue": F("Les colons de {VILLE} ont échoué.", "Les colons sont morts ou revenus à {VILLE}, plus pauvres qu'avant. La grotte de {CASE} est devenue un repaire."),
  "colonie_prospere": F("Un hameau de {ESPECE} est né à {CASE}.", "Le hameau de {CASE} grandit. Ses habitants n'oublient pas qui les a aidés."),
 },
}

T["les_pelerins"] = {
 "titre": "Les pèlerins",
 "intro": "Des pèlerins de {FACTION} se rassemblent à {DEPART} pour marcher jusqu'à {LIEU}.",
 "etapes": [
  E(1, "Douze pèlerins partent de {DEPART} vers {LIEU}.",
    "À {DEPART}, des fidèles préparent un long voyage.",
    Q("Douze fidèles partent pour {LIEU}. Ils ont la foi, mais pas d'épées. Marchez avec eux.",
      "Que la Lumière guide vos pas.", "Alors nous prierons pour qu'ils arrivent.",
      "Ils sont arrivés. Leurs chants montent jusqu'au ciel.", "Les pèlerins ne sont jamais arrivés.",
      "Escorter les pèlerins de {DEPART} à {LIEU}.")),
  E(2, "Des {BANDITS} guettent les pèlerins sur la route de {LIEU}.",
    "On a vu des brigands rôder sur la route de {LIEU}.",
    Q("Des brigands attendent les pèlerins à mi-chemin. Les offrandes les attirent. Soyez là quand ils frapperont.",
      "La Lumière vous voit.", "Alors seuls les dieux les protégeront.",
      "Les brigands ont fui. Pas un pèlerin n'a été touché.", "Les brigands ont frappé. Il n'y a pas eu de survivant.",
      "Défendre les pèlerins contre les brigands."),
    rumeur_30j="Les auberges de la route parlent d'une bande qui guette les voyageurs."),
  E(3, "{FACTION} lève des croisés contre {BANDITS}.",
    "{FACTION} prêche la croisade à {DEPART}.",
    Q("Le sang des pèlerins appelle justice. Les croisés marchent sur le camp des brigands. Joignez-vous à eux.",
      "Votre épée servira la Lumière.", "La justice se fera sans vous.",
      "Le camp est détruit. Justice est faite.", "Les brigands ont repoussé les croisés.",
      "Nettoyer le camp des brigands avec les croisés."),
    sautee="Les pèlerins sont arrivés : il n'y a pas de croisade."),
 ],
 "fins": {
  "massacre": F("Les pèlerins ont été massacrés.", "Le massacre des pèlerins a mis {FACTION} en colère. Les croisés battent la campagne à la recherche des coupables."),
  "pelerinage_reussi": F("Les pèlerins sont arrivés à {LIEU}.", "Le pèlerinage a réussi. À {DEPART}, on dit votre nom dans les prières."),
 },
}

T["la_ruee_vers_l_or"] = {
 "titre": "La ruée vers l'or",
 "intro": "Un prospecteur jure avoir trouvé de l'or près de {LIEU}.",
 "etapes": [
  E(1, "De l'or à {LIEU} : un village de mineurs pousse en quelques jours.",
    "Un prospecteur montre des pépites dans les tavernes de {VILLE}.",
    Q("On parle d'or dans les collines de {LIEU}. Allez planter notre bannière avant les autres.",
      "Ne traînez pas. Tout le monde a entendu la même rumeur.", "Quelqu'un d'autre le fera.",
      "La mine est à nous. Les mineurs travaillent déjà.", "D'autres ont réclamé la mine avant nous.",
      "Réclamer la mine de {LIEU} au nom de {VILLE}.")),
  E(2, "Des {BANDITS} attaquent les convois d'or.",
    "On dit que l'or de {LIEU} n'arrive pas toujours à {VILLE}.",
    Q("Le dernier convoi n'est jamais arrivé. Celui-ci doit passer. Escortez-le.",
      "Il part demain. Gardez l'œil ouvert.", "Alors on perdra encore de l'or.",
      "L'or est arrivé. Voilà votre part.", "Le convoi a été pris. Les mineurs commencent à partir.",
      "Escorter le convoi d'or jusqu'à {VILLE}.")),
  E(3, "Les {BANDITS} attaquent le village de mineurs.",
    "Les mineurs de {LIEU} ont vu des feux de camp sur la crête.",
    Q("Ils reviennent en force. Si la mine tombe, elle devient leur repaire. Tenez-la.",
      "Les mineurs ont des pioches. Ils se battront avec vous.", "Alors la mine est perdue.",
      "Les bandits ont fui. La mine est sauvée.", "La mine est tombée.",
      "Défendre le village de mineurs."),
    rumeur_30j="Les mineurs de {LIEU} disent que les bandits préparent un gros coup."),
 ],
 "fins": {
  "le_repaire": F("La mine de {LIEU} est tombée aux mains des {BANDITS}.", "Le village de mineurs a brûlé. La mine est devenue un repaire de bandits, et l'or sert à payer leurs lames."),
  "la_mine_prospere": F("La mine de {LIEU} prospère.", "L'or coule vers {VILLE}. Les coffres se remplissent, et les marchands ont trouvé un nouvel ami."),
 },
}

T["la_guerre_de_succession"] = {
 "titre": "La guerre de succession",
 "intro": "Le chef de {VILLE} est mort cette nuit. Il n'avait pas désigné d'héritier.",
 "etapes": [
  E(1, "Le chef de {VILLE} est mort. {HERITIER} et {RIVAL} se disputent le pouvoir.",
    "On dit que le chef de {VILLE} est très malade.",
    Q("Le vieux chef se portait bien la veille. On murmure qu'il a été empoisonné. Découvrez ce qui s'est passé.",
      "Soyez discret. Les murs ont des oreilles.", "Alors la vérité restera enterrée avec lui.",
      "Le poison venait des proches de {RIVAL}. Gardez cela pour vous, pour l'instant.", "Les preuves ont disparu.",
      "Enquêter sur la mort du chef de {VILLE}.")),
  E(2, "{RIVAL} a pris le pouvoir par la force. {HERITIER} est en fuite.",
    "La garde de {VILLE} ne répond plus qu'à {RIVAL}.",
    [Q("{HERITIER} doit fuir la ville. Les gardes de {RIVAL} le traquent. Mettez-le à l'abri.",
       "Je savais qu'on pouvait compter sur vous.", "Alors je fuirai seul.",
       "{HERITIER} est en sécurité. Il n'oubliera pas.", "{HERITIER} a été pris.",
       "Mettre {HERITIER} à l'abri."),
     Q("{RIVAL} cherche des épées loyales. Servez-le, et la ville sera à vous aussi.",
       "Sage décision.", "Vous choisissez le mauvais camp.",
       "La garde vous salue comme un des siens.", "{RIVAL} n'a pas aimé votre hésitation.",
       "Rallier la garde à {RIVAL}.")],
    choix=[{"option": "Protéger {HERITIER}", "texte": "Le trône revient à l'héritier."},
           {"option": "Servir {RIVAL}", "texte": "La ville a besoin d'une main ferme."}]),
  E(3, "{VOISIN} attaque {VILLE}.",
    "L'armée de {VOISIN} se rassemble à la frontière.",
    Q("L'armée de {VOISIN} approche. Elle profite de notre faiblesse. Tenez les murs jusqu'à ce qu'elle lève le camp.",
      "Aux murs, alors.", "Que les dieux nous gardent.",
      "Ils ont levé le camp. {VILLE} tient.", "Les portes ont cédé.",
      "Défendre {VILLE} contre {VOISIN}."),
    rumeur_30j="Les espions disent que {VOISIN} lorgne sur {VILLE}, affaiblie par la crise."),
  E(4, "La paix est signée entre {VILLE} et {VOISIN}.",
    "On parle de paix entre {VILLE} et {VOISIN}.",
    Q("Le traité doit arriver signé. Accompagnez l'ambassadeur.",
      "Il part à l'aube.", "Il partira seul.",
      "Le traité est signé. La guerre est finie.", "L'ambassadeur n'est jamais arrivé.",
      "Escorter l'ambassadeur."),
    sautee="Il n'y a pas de traité : {VILLE} est tombée."),
 ],
 "fins": {
  "rival_regne": F("{RIVAL} règne sur {VILLE}.", "{RIVAL} tient {VILLE} d'une main de fer. La ville devient plus agressive, et elle se souvient de ceux qui ont aidé {HERITIER}."),
  "heritier_regne": F("{HERITIER} monte sur le trône de {VILLE}.", "{HERITIER} règne. {VILLE} vous considère désormais comme un allié."),
  "ville_tombe": F("{VILLE} est tombée aux mains de {VOISIN}.", "{VILLE} appartient désormais à {VOISIN}. Ses bannières ont changé de couleur."),
 },
}

T["la_revolte"] = {
 "titre": "La révolte",
 "intro": "La récolte a pourri sur pied à {VILLAGE}. On a faim, et on commence à le dire tout haut.",
 "etapes": [
  E(1, "La récolte est perdue à {VILLAGE}.",
    "Les champs de {VILLAGE} ont souffert de la pluie.",
    Q("La récolte est perdue. Sans grain, les gens vont se soulever. Apportez-en.",
      "Merci. Ça calmera les esprits.", "Alors je ne réponds plus de rien.",
      "Le grain est distribué. La colère retombe.", "Le grain n'est pas venu. {MENEUR} parle à la foule.",
      "Livrer du grain à {VILLAGE}.")),
  E(2, "{MENEUR} soulève {VILLAGE} contre {SEIGNEUR}.",
    "À {VILLAGE}, {MENEUR} harangue la foule chaque soir.",
    [Q("Nous réclamons du pain et moins d'impôts. Si on nous écoute, on posera les fourches.",
       "Parlons, alors.", "Alors ce sera les fourches.",
       "Un accord est trouvé. Les fourches retournent aux granges.", "Les négociations ont échoué.",
       "Négocier avec {MENEUR}."),
     Q("{SEIGNEUR} veut l'ordre rétabli. Matez la révolte.",
       "Faites vite et faites bien.", "D'autres le feront.",
       "La révolte est écrasée.", "Les révoltés tiennent toujours le village.",
       "Mater la révolte de {VILLAGE}.")],
    choix=[{"option": "Négocier", "texte": "Écoutons ce qu'ils ont à dire."},
           {"option": "Mater la révolte", "texte": "L'ordre d'abord."}],
    sautee="Le grain est arrivé à temps : {MENEUR} n'a plus de raison de soulever le village.",
    rumeur_30j="On dit que {MENEUR} rassemble des hommes armés à {VILLAGE}."),
  E(3, "{VILLAGE} se déclare libre.",
    "À {VILLAGE}, on parle d'indépendance.",
    Q("Nous sommes libres, mais seuls. Offrez-nous votre protection et nous serons vos amis.",
      "Merci. Nous ne l'oublierons pas.", "Alors nous resterons seuls.",
      "{VILLAGE} vous compte parmi ses amis.", "{VILLAGE} se méfie de vous.",
      "Offrir votre protection à {VILLAGE}."),
    sautee="La révolte est finie : il n'y a pas de sécession."),
 ],
 "fins": {
  "village_libre": F("{VILLAGE} est libre.", "{VILLAGE} ne répond plus à personne. Ses habitants se souviennent de qui les a aidés."),
  "revolte_ecrasee": F("La révolte de {VILLAGE} est écrasée.", "L'ordre est revenu à {VILLAGE}, mais beaucoup sont partis ou morts. Le village vous regarde de travers."),
  "accord": F("Un accord est trouvé à {VILLAGE}.", "{VILLAGE} reste fidèle. Les impôts sont bas pendant trois mois, et le village vous en est reconnaissant."),
 },
}

T["le_siege"] = {
 "titre": "Le siège",
 "intro": "Des éclaireurs de {ASSAILLANT} ont été vus près de {VILLE}.",
 "etapes": [
  E(1, "Des éclaireurs de {ASSAILLANT} ont pillé une ferme isolée de {VILLE}.",
    "Les fermiers de {VILLE} ont vu des cavaliers inconnus.",
    Q("Ils mesurent nos murs. Qu'aucun d'eux ne rentre faire son rapport.",
      "Bonne chasse.", "Alors ils sauront tout de nous.",
      "Les éclaireurs ne rentreront pas.", "Les éclaireurs sont repartis avec ce qu'ils voulaient savoir.",
      "Chasser les éclaireurs de {ASSAILLANT}.")),
  E(2, "{ASSAILLANT} met le siège devant {VILLE}. Les routes sont coupées.",
    "Une armée de {ASSAILLANT} marche vers {VILLE}.",
    [Q("Les greniers se vident. Un convoi de vivres pourrait nous sauver, s'il passe les lignes.",
       "Passez par le nord, c'est là qu'ils sont le moins nombreux.", "Alors nous aurons faim.",
       "Le convoi est entré. On tiendra.", "Le convoi a été pris.",
       "Faire entrer un convoi de vivres dans {VILLE}."),
     Q("Il faut frapper leur camp avant que la ville ne cède.",
       "Les portes s'ouvriront pour votre sortie.", "Alors nous attendrons.",
       "Le siège est brisé !", "Ils tiennent toujours le camp.",
       "Briser le siège de {VILLE}.")],
    choix=[{"option": "Ravitailler", "texte": "D'abord nourrir la ville."},
           {"option": "Briser le siège", "texte": "Frapper leur camp."}],
    rumeur_30j="Les marchands quittent {VILLE} : on dit qu'un siège se prépare."),
  E(3, "La famine frappe {VILLE}.",
    "À {VILLE}, le pain coûte une fortune.",
    Q("Chaque sac de grain sauve une famille. Apportez ce que vous pouvez.",
      "Merci.", "Alors les plus faibles partiront.",
      "Le grain est distribué.", "Le grain n'est pas venu.",
      "Livrer du grain à {VILLE}."),
    sautee="Le siège est levé : la famine est évitée."),
  E(4, "{CAPITAINE} prépare la trahison.",
    "On murmure que la garde de {VILLE} veut rendre la ville.",
    Q("Quelqu'un parle de rendre la ville. Trouvez qui, avant qu'il n'ouvre les portes.",
      "Ne faites confiance à personne.", "Alors que les dieux nous gardent.",
      "{CAPITAINE} est arrêté.", "{CAPITAINE} a ouvert les portes.",
      "Révéler le complot de {CAPITAINE}."),
    sautee="La garde reste loyale."),
 ],
 "fins": {
  "ville_se_rend": F("{VILLE} se rend à {ASSAILLANT}.", "{VILLE} a ouvert ses portes. Ceux qui l'ont assiégée la gouvernent désormais."),
  "siege_leve": F("Le siège de {VILLE} est levé.", "{ASSAILLANT} a reculé. {VILLE} vous considère comme un allié, et ses routes sont rouvertes."),
 },
}

T["le_mariage_trahi"] = {
 "titre": "Le mariage trahi",
 "intro": "{VILLE_A} et {VILLE_B} vont sceller leur alliance par un mariage.",
 "etapes": [
  E(1, "Fête à {VILLE_A} : {MARIEE} part épouser l'héritier de {VILLE_B}.",
    "On prépare un grand mariage à {VILLE_A}.",
    Q("Menez {MARIEE} jusqu'à son époux. Que rien ne gâche ce jour.",
      "Elle part demain.", "Elle partira avec la garde.",
      "Le mariage est célébré. Les deux villes sont unies.", "Le cortège a été attaqué.",
      "Escorter {MARIEE} jusqu'à {VILLE_B}.")),
  E(2, "Le chef de {VILLE_B} est mort. On accuse {VILLE_A}.",
    "À {VILLE_B}, le chef est tombé malade après le banquet.",
    Q("Ce n'est pas nous. Quelqu'un veut cette guerre. Trouvez qui, avant que les épées ne sortent.",
      "Le temps presse.", "Alors la guerre viendra.",
      "C'était {TRAITRE}. Les preuves sont accablantes.", "Personne n'a été démasqué.",
      "Trouver qui a tué le chef de {VILLE_B}.")),
  E(3, "{VILLE_B} déclare la guerre à {VILLE_A}.",
    "Les deux armées se rassemblent.",
    Q("Il reste quelques jours. Convainquez le chef de {VILLE_B} de notre innocence.",
      "Bonne chance.", "Alors ce sera la bataille.",
      "Les armées rentrent chez elles.", "La bataille a eu lieu.",
      "Convaincre {VILLE_B} avant la bataille."),
    sautee="Le traître est démasqué : il n'y a pas de guerre.",
    rumeur_30j="Les marchands évitent la route entre {VILLE_A} et {VILLE_B}."),
 ],
 "fins": {
  "guerre_fratricide": F("{VILLE_A} et {VILLE_B} se sont fait la guerre.", "La guerre a coûté cher. Le perdant a perdu près d'un tiers de ses habitants, et personne n'a oublié."),
  "alliance_sauvee": F("L'alliance entre {VILLE_A} et {VILLE_B} est sauvée.", "{TRAITRE} a payé. Les deux villes sont alliées et la route qui les relie est plus fréquentée que jamais."),
 },
}

# Finale (Validé par Alexandre le 14 déc.) : tirage à chances égales entre les 3 invasions ; temps fort au jour 1 200,
# force 1,25 × P(1200) ; P gelé ensuite. Ces textes remplacent ceux de l'étape « fort » et des fins quand l'histoire est la finale.
def FIN_(annonce, intro, r30, r7, journal, veille, fins, apres):
    return {"_regle": "Textes de la version finale (Validé : finale à chances égales, jour 1 200, 1,25 × P(1200)). "
                      "annonce = rumeur 90 jours avant le temps fort ; intro, rumeurs et journal remplacent ceux de l'étape « fort » ; "
                      "veille = ligne du rapport de l'aube la veille ; fins = remplacent celles de l'histoire ; apres = ligne du journal le lendemain de la fin.",
            "annonce": annonce, "intro": intro, "rumeur_30j": r30, "rumeur_7j": r7, "journal": journal,
            "veille": veille, "fins": fins, "apres": apres}

FINALE_HORDE = FIN_(
 "Les marchands du nord ne viennent plus. On parle d'une guerre entre les clans de {CLANS}, plus grande que toutes les autres.",
 "Tous les clans de {CLANS} ont plié le genou devant {CHEF}. Jamais on n'a vu une horde pareille, et elle regarde vers {CIBLE}.",
 "La horde de {CHEF} s'est mise en marche. Elle couvre les collines d'un bout à l'autre. Elle sera devant {CIBLE} dans un mois.",
 "Plus que sept jours. La nuit, on voit les feux de la horde depuis les murs de {CIBLE}.",
 "La horde de {CHEF} est devant {CIBLE}. C'est l'heure de la dernière bataille.",
 "Demain, la horde attaque. Personne ne dort à {CIBLE}.",
 {"cible_rasee": F("{CIBLE} est tombée devant la horde.",
                   "Les clans de {CLANS} campent dans les ruines de {CIBLE}. Le pays a changé de maître, mais tant qu'un héros vit, rien n'est fini."),
  "horde_brisee": F("La horde est brisée. {CHEF} est tombé.",
                    "Les clans de {CLANS} rentrent chez eux, chacun pour soi. On chantera longtemps la bataille de {CIBLE}, et votre nom avec elle.")},
 "Le monde ne connaîtra plus de menace aussi grande. Ce qui reste à faire, c'est à vous de le choisir.")

FINALE_DRAGON = FIN_(
 "Les bergers des montagnes disent que la terre tremble la nuit, et qu'une chaleur monte des vieilles cavernes.",
 "{DRAGON} s'est réveillé, plus vieux et plus terrible que dans les légendes. Les kobolds chantent son nom au pied de {MONTAGNE}.",
 "On a vu {DRAGON} voler au-dessus de {VILLAGE}. Dans un mois, dit-on, il réclamera tout ce qui brille dans la région.",
 "Le ciel est rouge au-dessus de {MONTAGNE}. {DRAGON} prendra son envol dans sept jours.",
 "{DRAGON} fond sur la région. Les toits brûlent, et le ciel lui appartient.",
 "Demain, {DRAGON} vole. Les gens cachent leur or et leurs enfants.",
 {"le_tribut": F("{DRAGON} règne sur la région.",
                 "Chaque mois, l'or des villes monte vers {MONTAGNE}. Les rois paient et se taisent. Un jour, peut-être, quelqu'un osera monter là-haut."),
  "dragon_mort": F("{DRAGON} est mort.",
                   "Le plus grand dragon de l'âge est tombé. Son trésor est à vous, et son crâne ornera la grande salle de votre ville.")},
 "Le monde ne connaîtra plus de menace aussi grande. Ce qui reste à faire, c'est à vous de le choisir.")

FINALE_NECRO = FIN_(
 "Les prêtres disent que les morts dorment mal. Dans les cimetières, la terre bouge la nuit.",
 "{NECROMANCIEN} a percé le dernier secret de la mort. Toutes les tombes autour de {CRYPTE} sont vides.",
 "La lune de sang sera pleine dans un mois. Ce soir-là, dit-on, {NECROMANCIEN} lèvera tous les morts de la région.",
 "La lune est presque rouge. Dans sept jours, les morts marcheront.",
 "La lune de sang est pleine. L'armée de {NECROMANCIEN} sort de {CRYPTE} et marche sur les vivants.",
 "Demain, la lune de sang. On allume des feux à toutes les portes.",
 {"royaume_des_morts": F("Les morts ont vaincu. {VILLAGE} est à eux.",
                         "{NECROMANCIEN} règne sur un royaume de tombes. Ses morts rôdent sans fin, et chaque nuit le royaume grandit un peu."),
  "source_detruite": F("{NECROMANCIEN} est détruit. Les morts retombent en poussière.",
                       "Les cloches sonnent dans toute la région. Les morts dorment enfin, et l'Église grave votre nom sur ses murs.")},
 "Le monde ne connaîtra plus de menace aussi grande. Ce qui reste à faire, c'est à vous de le choisir.")

T["la_horde"] = {
 "titre": "La horde",
 "intro": "Les clans de {CLANS} se battent entre eux. Un chef nommé {CHEF} gagne tous ses duels.",
 "finale": FINALE_HORDE,
 "etapes": [
  E(1, "{CHEF} unit les clans de {CLANS} par la force.",
    "Les tambours de {CLANS} résonnent dans les collines.",
    Q("Il n'est encore qu'un chef parmi d'autres. Tuez-le maintenant, et la horde ne naîtra jamais.",
      "Son camp est à l'est. Il n'a que sa garde.", "Alors nous le reverrons, avec dix mille guerriers.",
      "{CHEF} est mort. Les clans se déchirent à nouveau.", "{CHEF} a quitté son camp. Il est trop tard.",
      "Tuer {CHEF} dans son camp.")),
  E(2, "Les éclaireurs de {CLANS} pillent les villages autour de {CIBLE}.",
    "Des fermes brûlent à l'horizon de {CIBLE}.",
    Q("Ils testent nos défenses. Montrez-leur qu'on ne passe pas.",
      "Ils frapperont dans une semaine.", "Alors le village tombera.",
      "Le raid est repoussé.", "Le village a brûlé.",
      "Repousser le raid près de {CIBLE}."),
    sautee="{CHEF} est mort : les raids cessent."),
  E(3, "La horde de {CHEF} marche sur {CIBLE}.",
    "La horde sera là dans une semaine. On la voit depuis les tours.",
    [Q("Seuls, nous ne tiendrons pas. Allez trouver les villes voisines et ramenez leurs soldats.",
       "Allez vite.", "Alors nous serons seuls.",
       "Les voisins envoient leurs troupes.", "Les voisins restent derrière leurs murs.",
       "Unir les villes voisines contre la horde."),
     Q("Ils seront là dans un mois. Préparez la défense de {CIBLE}.",
       "Aux murs.", "Que les dieux nous gardent.",
       "La horde est brisée devant nos murs.", "Les murs ont cédé.",
       "Défendre {CIBLE} contre la horde.")],
    choix=[{"option": "Unir les voisins", "texte": "Plus nous serons nombreux, plus nous tiendrons."},
           {"option": "Tenir les murs", "texte": "Nous ne comptons que sur nous."}],
    rumeur_30j="On dit que {CHEF} a rassemblé tous les clans. La horde va marcher sur {CIBLE}.",
    sautee="{CHEF} est mort : la horde ne marche pas."),
  E(4, "Les réfugiés affluent vers la ville la plus proche.",
    "Des familles entières fuient vers les villes.",
    Q("Ils ont tout perdu. Il faut des toits avant l'hiver.",
      "Merci.", "Alors ils dormiront dehors.",
      "Les réfugiés ont un toit.", "La famine guette les réfugiés.",
      "Loger les réfugiés.")),
 ],
 "fins": {
  "cible_rasee": F("{CIBLE} a été rasée par la horde.", "Il ne reste de {CIBLE} que des ruines et un camp de réfugiés. Si c'était votre capitale, elle a été pillée, mais elle se relèvera."),
  "horde_brisee": F("La horde est brisée.", "{CLANS} a perdu sa force. Ses camps se dispersent, et les villes voisines chantent votre nom."),
 },
}

T["le_reveil_du_dragon"] = {
 "titre": "Le réveil du dragon",
 "intro": "Des kobolds pillent {VILLAGE}. Ils ne volent que l'or.",
 "finale": FINALE_DRAGON,
 "etapes": [
  E(1, "Des kobolds pillent {VILLAGE}.",
    "À {VILLAGE}, on se plaint de petits voleurs à écailles.",
    Q("Ces petites bêtes ne volent pas pour elles. Suivez-les et trouvez leur maître.",
      "Ils partent vers les montagnes.", "Alors ils reviendront.",
      "Ils viennent de {MONTAGNE}. Quelque chose de grand y dort.", "Leur piste s'est perdue.",
      "Suivre les kobolds jusqu'à leur repaire.")),
  E(2, "{DRAGON} est sorti de {MONTAGNE}. Il exige un tribut.",
    "La montagne fume. Les kobolds chantent.",
    Q("Payer, fuir ou combattre. Il attend notre réponse avant la prochaine lune.",
      "Que les dieux soient avec vous.", "Alors nous paierons.",
      "{DRAGON} est mort !", "{DRAGON} a brûlé une partie du village.",
      "Répondre à {DRAGON}."),
    choix=[{"option": "Payer", "texte": "Le village paie le tribut."},
           {"option": "Évacuer", "texte": "Le village fuit ; une partie des habitants ne revient pas."},
           {"option": "Combattre", "texte": "Nous ne paierons pas."}],
    rumeur_30j="La montagne de {MONTAGNE} tremble. Les vieux parlent d'un dragon endormi."),
  E(3, "Les villes offrent une prime pour la tête de {DRAGON}.",
    "Les villes voisines réunissent une prime.",
    Q("Tuez-le, et le trésor du repaire est à vous en plus de la prime.",
      "Bonne chance. Vous en aurez besoin.", "Alors il continuera à prendre notre or.",
      "{DRAGON} est mort. La prime est à vous.", "{DRAGON} règne toujours.",
      "Tuer {DRAGON}."),
    sautee="{DRAGON} est déjà mort."),
  E(4, "Les réfugiés des villages brûlés arrivent.",
    "Des familles fuient les flammes.",
    Q("Ils ont fui les flammes. Logez-les.",
      "Merci.", "Alors ils dormiront dehors.",
      "Les réfugiés ont un toit.", "Les réfugiés ont froid et faim.",
      "Loger les réfugiés.")),
 ],
 "fins": {
  "le_tribut": F("{DRAGON} règne sur la région.", "Chaque mois, une part de l'or des villes proches monte vers {MONTAGNE}, votre capitale comprise si elle est assez près."),
  "dragon_mort": F("{DRAGON} est mort.", "Le trésor de {MONTAGNE} est libre et les kobolds n'ont plus de maître. Les villes voisines vous doivent beaucoup."),
 },
}

T["la_montee_du_necromancien"] = {
 "titre": "La montée du nécromancien",
 "intro": "Des tombes ont été ouvertes près de {VILLAGE}. Les corps ont disparu.",
 "finale": FINALE_NECRO,
 "etapes": [
  E(1, "Des tombes ont été pillées près de {VILLAGE}.",
    "On a trouvé des tombes ouvertes au cimetière de {VILLAGE}.",
    Q("Quelqu'un vole nos morts. Trouvez où on les emmène.",
      "Commencez par le cimetière.", "Alors nos morts ne reposeront pas.",
      "La piste mène à {CRYPTE}.", "La piste s'est perdue.",
      "Trouver où vont les corps.")),
  E(2, "Une malédiction frappe {VILLAGE}. Les morts marchent la nuit.",
    "À {VILLAGE}, les champs se fanent et les gens tombent malades.",
    Q("Ils viennent à la nuit tombée. Tenez trois nuits, le temps que le prêtre bénisse les portes.",
      "Le soleil se couche bientôt.", "Alors nous fuirons.",
      "Le village a tenu trois nuits.", "Les morts sont entrés.",
      "Protéger {VILLAGE} trois nuits.")),
  E(3, "La lune de sang approche. L'armée de {NECROMANCIEN} se lève.",
    "La lune rougit chaque soir un peu plus.",
    Q("Frappez la crypte avant la pleine lune, ou affrontez-les quand ils seront deux fois plus forts.",
      "Vous avez quatorze jours.", "Alors nous attendrons la lune.",
      "{NECROMANCIEN} est mort. La crypte se tait.", "L'armée des morts est sortie.",
      "Frapper {CRYPTE} avant la pleine lune."),
    rumeur_30j="On dit qu'un nécromancien prépare quelque chose pour la prochaine lune de sang."),
  E(4, "{EGLISE} lance une croisade sur {CRYPTE}.",
    "{EGLISE} rassemble ses fidèles.",
    Q("L'Église marche sur la crypte. Joignez-vous à elle.",
      "La Lumière vous accompagne.", "Nous irons sans vous.",
      "La croisade a vaincu.", "La croisade a échoué.",
      "Rejoindre la croisade."),
    sautee="{NECROMANCIEN} est mort : il n'y a pas de croisade."),
 ],
 "fins": {
  "royaume_des_morts": F("{VILLAGE} est tombé aux mains des morts.", "{VILLAGE} n'est plus qu'un repaire de morts-vivants. Ils en sortent sans cesse."),
  "source_detruite": F("{NECROMANCIEN} est vaincu.", "Plus aucun mort-vivant ne sort de {CRYPTE}. L'Église vous remercie."),
 },
}

T["la_malediction_de_la_lune"] = {
 "titre": "La malédiction de la lune",
 "intro": "Une lune rouge s'est levée sur {VILLAGE}. Les chiens hurlent toute la nuit.",
 "etapes": [
  E(1, "Une lune de sang se lève sur {VILLAGE}.", "La lune sera rouge cette semaine sur {VILLAGE}."),
  E(2, "Un habitant de {VILLAGE} a disparu. On a trouvé des traces de loup énormes.",
    "À {VILLAGE}, les gens ferment leurs volets la nuit.",
    Q("Il vit parmi nous. Trouvez-le avant la prochaine pleine lune.",
      "Méfiez-vous de tout le monde.", "Alors il frappera encore.",
      "C'était {SUSPECT}. La meute est morte.", "Il a frappé encore.",
      "Démasquer le loup-garou de {VILLAGE}."),
    rumeur_30j="On dit qu'un loup-garou rôde autour de {VILLAGE}."),
  E(3, "La méfiance ronge {VILLAGE}.",
    "À {VILLAGE}, les voisins s'accusent.",
    Q("On s'accuse entre voisins. Il faut un nom.",
      "Faites vite.", "Alors ils finiront par se battre.",
      "C'était {SUSPECT}.", "Le village se déchire.",
      "Démasquer {SUSPECT}."),
    sautee="Le loup est mort : le village respire."),
 ],
 "fins": {
  "la_meute": F("{VILLAGE} est devenu un repaire de lycanthropes.", "{VILLAGE} appartient à la meute. Un héros mordu là-bas peut attraper la malédiction."),
  "loup_demasque": F("Le loup-garou de {VILLAGE} est démasqué.", "{VILLAGE} est sauvé. Le temple peut soigner {SUSPECT}, si vous le voulez."),
 },
}

T["le_fleau"] = {
 "titre": "Le fléau",
 "intro": "Les rats ont mangé les réserves de {VILLE}. Puis les premiers malades sont apparus.",
 "etapes": [
  E(1, "Les greniers de {VILLE} sont vides.",
    "À {VILLE}, le grain manque.",
    Q("Les rats ont tout mangé. Il faut du grain.",
      "Merci.", "Alors on aura faim.",
      "Les greniers sont pleins.", "La faim affaiblit la ville.",
      "Livrer du grain à {VILLE}.")),
  E(2, "Une épidémie frappe {VILLE}.",
    "On tousse beaucoup à {VILLE}.",
    Q("Je connais un remède, mais les herbes poussent loin, à {SITE}, et pas seules.",
      "Faites vite. Chaque jour, on enterre.", "Alors je soignerai ce que je peux.",
      "Le remède marche !", "Les herbes ne sont pas venues.",
      "Rapporter les herbes du remède à {GUERISSEUR}."),
    rumeur_30j="Une étrange fièvre touche les quartiers pauvres de {VILLE}."),
  E(3, "{PROPHETE} annonce la fin des temps.",
    "Un prêcheur de malheur arrive à {VILLE}.",
    Q("Il effraie la foule. Faites-le taire, ou écoutez-le.",
      "Merci.", "Alors il continuera.",
      "Le prêcheur s'est tu.", "La foule le suit.",
      "Répondre à {PROPHETE}."),
    choix=[{"option": "Le faire taire", "texte": "Ses paroles font plus de mal que la fièvre."},
           {"option": "L'écouter", "texte": "Peut-être a-t-il raison."}]),
  E(4, "L'émeute gronde à {VILLE}.",
    "La foule s'assemble devant le temple de {VILLE}.",
    Q("La foule veut un coupable. Calmez-la avant qu'elle ne brûle le temple.",
      "Allez-y.", "Alors le temple brûlera.",
      "La foule s'est dispersée.", "Le temple a brûlé.",
      "Calmer la foule de {VILLE}."),
    sautee="Le remède a calmé tout le monde : pas d'émeute."),
 ],
 "fins": {
  "ville_brisee": F("Le fléau a brisé {VILLE}.", "{VILLE} a perdu près de la moitié de ses habitants et a changé de chef."),
  "le_remede": F("Le remède a vaincu le fléau.", "La maladie s'arrête. {VILLE} et l'Église vous remercient."),
 },
}

T["l_artefact_convoite"] = {
 "titre": "L'artefact convoité",
 "intro": "On dit que {OBJET} a été retrouvé près de {LIEU}.",
 "etapes": [
  E(1, "{OBJET} est quelque part dans {LIEU}.",
    "Un vieux grimoire parle de {OBJET}, caché à {LIEU}.",
    Q("On dit qu'un trésor dort à {LIEU}. Ramenez-le avant les autres.",
      "Ne le dites à personne.", "Quelqu'un d'autre le prendra.",
      "Vous l'avez. Gardez-le bien.", "Il a disparu.",
      "Récupérer {OBJET} à {LIEU}.")),
  E(2, "Des aventuriers rivaux courent après {OBJET}.",
    "Une compagnie d'aventuriers part pour {LIEU}.",
    [Q("Ils ont deux jours d'avance. Devancez-les.",
       "Vite.", "Alors ils l'auront.",
       "Vous êtes arrivés les premiers.", "Ils l'ont pris.",
       "Devancer les rivaux."),
     Q("Ils proposent un partage : vous gardez l'objet, ils prennent l'or.",
       "Marché conclu.", "Alors ce sera la course.",
       "Le partage est fait.", "Ils ont trahi le marché.",
       "Faire équipe avec les rivaux.")],
    choix=[{"option": "Les devancer", "texte": "L'objet sera à nous seuls."},
           {"option": "Les rejoindre", "texte": "Mieux vaut partager que se battre."}],
    sautee="Les rivaux arrivent trop tard et exigent l'objet."),
  E(3, "{FACTION_A} et {FACTION_B} se battent pour {OBJET}.",
    "Deux émissaires vous cherchent.",
    Q("Deux émissaires attendent votre réponse. À qui ira {OBJET} ?",
      "Votre choix est fait.", "Alors ils se battront.",
      "Votre choix est connu de tous.", "Ils se battent.",
      "Décider du sort de {OBJET}."),
    choix=[{"option": "Le garder", "texte": "Il reste avec moi."},
           {"option": "Le donner à {FACTION_A}", "texte": "{FACTION_A} en fera bon usage."},
           {"option": "Le donner à {FACTION_B}", "texte": "{FACTION_B} en fera bon usage."}],
    rumeur_30j="{FACTION_A} et {FACTION_B} se menacent à cause d'un objet ancien."),
 ],
 "fins": {
  "a_une_faction": F("Une faction a mis la main sur {OBJET}.", "{OBJET} a changé de mains, et la faction qui le tient est plus forte."),
  "au_joueur": F("{OBJET} est à vous.", "Vous gardez {OBJET}. {FACTION_A} et {FACTION_B} ne vous le pardonnent pas."),
  "donne": F("Vous avez donné {OBJET} à {CHOISIE}.", "{CHOISIE} vous remercie. {AUTRE} vous en veut."),
 },
}

T["la_tour_du_mage"] = {
 "titre": "La tour du mage",
 "intro": "Une tour est apparue en une nuit à {LIEU}.",
 "etapes": [
  E(1, "Une tour est apparue à {LIEU}.",
    "Les bergers disent qu'une tour a poussé en une nuit.",
    Q("Allez voir qui s'est installé là. Poliment.",
      "Soyez prudent.", "Alors nous attendrons de voir.",
      "Le mage s'appelle {MAGE}. Il est étrange, mais poli.", "Personne n'a ouvert la porte.",
      "Rencontrer {MAGE}.")),
  E(2, "La magie devient folle autour de {LIEU}.",
    "Les sorts tournent mal près de {LIEU}.",
    Q("Les sorts tournent mal. Découvrez ce que prépare {MAGE}.",
      "Merci.", "Alors nous verrons bien.",
      "{MAGE} prépare un rituel pour ouvrir une faille.", "Le mage garde son secret.",
      "Découvrir ce que prépare {MAGE}.")),
  E(3, "Une faille s'est ouverte à {LIEU}. Des {CREATURES} en sortent.",
    "Le ciel au-dessus de {LIEU} se déchire.",
    [Q("Il a ouvert quelque chose qu'il ne contrôle pas. Arrêtez-le.",
       "Vite.", "Alors la faille s'élargira.",
       "{MAGE} est vaincu. La faille se referme.", "La faille est toujours ouverte.",
       "Arrêter {MAGE}."),
     Q("Il dit pouvoir la refermer, si on le protège pendant le rituel.",
       "Tenez trois tours.", "Alors il échouera.",
       "La faille est refermée. {MAGE} vous remercie.", "Le rituel a échoué.",
       "Protéger {MAGE} pendant le rituel.")],
    choix=[{"option": "Arrêter le mage", "texte": "C'est lui le danger."},
           {"option": "Aider le mage", "texte": "Lui seul peut refermer la faille."}],
    rumeur_30j="Les mages de la région ressentent une énergie étrange vers {LIEU}."),
 ],
 "fins": {
  "catastrophe": F("La faille de {LIEU} reste ouverte.", "Des {CREATURES} sortent sans cesse de la faille."),
  "apprenti": F("{MAGE} vous prend comme apprenti.", "La faille est refermée. {MAGE} enseigne des sorts à qui vient le voir."),
  "mage_vaincu": F("{MAGE} est mort, la faille est refermée.", "La tour est vide. L'Académie regrette son mage, mais la région est sauve."),
 },
}

T["le_prophete"] = {
 "titre": "Le prophète",
 "intro": "Un prêcheur nommé {PROPHETE} attire les foules à {VILLAGE}.",
 "etapes": [
  E(1, "{PROPHETE} prêche à {VILLAGE}.",
    "On vient de loin pour entendre {PROPHETE}.",
    Q("Tout le monde parle de lui. Allez l'entendre.",
      "Revenez me dire ce que vous en pensez.", "Tant pis.",
      "Ses paroles sont belles. Trop belles ?", "Vous n'avez rien appris.",
      "Écouter {PROPHETE}.")),
  E(2, "{VILLAGE} quitte sa faction pour suivre {PROPHETE}.",
    "À {VILLAGE}, on ne paie plus l'impôt.",
    Q("Ses miracles sont-ils vrais ? Trouvez qui le paie.",
      "Merci.", "Alors nous ne saurons jamais.",
      "La vérité est connue.", "Le secret reste entier.",
      "Découvrir qui sert {PROPHETE}.")),
  E(3, "{EGLISE} marche sur {VILLAGE}.",
    "L'Église rassemble des croisés contre l'hérétique.",
    [Q("Ils viennent brûler l'hérétique et ceux qui l'écoutent. Protégez les fidèles.",
       "Merci.", "Alors ils brûleront.",
       "La croisade a reculé.", "{VILLAGE} a brûlé.",
       "Protéger les fidèles de {VILLAGE}."),
     Q("L'Église demande votre épée contre l'hérétique.",
       "La Lumière vous guide.", "Nous irons sans vous.",
       "L'hérétique est vaincu.", "La croisade a échoué.",
       "Aider la croisade.")],
    choix=[{"option": "Protéger les fidèles", "texte": "On ne brûle pas des gens pour leurs prières."},
           {"option": "Aider la croisade", "texte": "L'hérésie doit cesser."}],
    rumeur_30j="L'Église prêche contre {PROPHETE}."),
 ],
 "fins": {
  "faux_prophete": F("{PROPHETE} servait {CULTE}.", "{CULTE} a gagné {VILLAGE}. Le prophète n'était qu'un masque."),
  "vrai_prophete": F("{PROPHETE} était sincère.", "Une petite religion est née à {VILLAGE}. Elle vous est amicale."),
  "culte_demasque": F("{PROPHETE} est démasqué.", "Le prophète est chassé. {VILLAGE} revient à sa faction."),
 },
}

T["les_aventuriers_rivaux"] = {
 "titre": "Les aventuriers rivaux",
 "intro": "Une compagnie d'aventuriers menée par {CHEF} arrive en ville. Elle cherche la gloire.",
 "etapes": [
  E(1, "{CHEF} part vider {DONJON}.",
    "On dit que {CHEF} vise {DONJON}.",
    Q("{CHEF} a dix jours de route. Le trésor sera à qui arrive le premier.",
      "Bonne chance.", "Alors il aura tout.",
      "Vous l'avez devancé.", "{CHEF} a vidé {DONJON}.",
      "Nettoyer {DONJON} avant {CHEF}.")),
  E(2, "Course à la prime sur un {MONSTRE}.",
    "Une prime est offerte pour un {MONSTRE}.",
    Q("{CHEF} est déjà en route. La prime ira au premier.",
      "Courez.", "Alors elle sera pour lui.",
      "Vous avez gagné la prime.", "{CHEF} a gagné.",
      "Tuer le {MONSTRE} avant {CHEF}."),
    rumeur_30j="Un {MONSTRE} terrorise la région. {CHEF} en parle à l'auberge."),
  E(3, "Un tournoi est donné à la capitale.",
    "Un tournoi se prépare.",
    Q("Montrez qui est le meilleur.",
      "Que le meilleur gagne.", "Alors {CHEF} gagnera.",
      "Vous avez battu {CHEF}.", "{CHEF} a gagné.",
      "Battre {CHEF} au tournoi.")),
 ],
 "fins": {
  "rival_celebre": F("{CHEF} est le héros de la région.", "{CHEF} prend les meilleures primes. Les récompenses en or des quêtes baissent."),
  "rival_battu": F("Vous avez battu {CHEF}.", "{CHEF} reconnaît sa défaite et propose de vous rejoindre."),
 },
}

# --- écriture et vérification -------------------------------------------------------------
def verifier(id_, t):
    erreurs = []
    fiche = json.load(open(os.path.join(ICI, "histoires", id_ + ".json")))
    roles = set(fiche["roles"]) | {"heros"}
    if [e["n"] for e in fiche["etapes"]] != [e["n"] for e in t["etapes"]]:
        erreurs.append(f"{id_} : étapes différentes de la fiche")
    if set(f["id"] for f in fiche["fins"]) != set(t["fins"]):
        erreurs.append(f"{id_} : fins différentes de la fiche")
    if fiche["occupe"].get("finale"):
        fn = t.get("finale") or {}
        if set(fn.get("fins") or {}) != set(t["fins"]):
            erreurs.append(f"{id_} : fins de la finale différentes de la fiche")
        for k in ("annonce", "intro", "rumeur_30j", "rumeur_7j", "journal", "veille", "apres"):
            if not fn.get(k): erreurs.append(f"{id_} : finale sans « {k} »")
    elif "finale" in t:
        erreurs.append(f"{id_} : textes de finale sur une histoire qui n'est pas finale")
    for et_f, et_t in zip(fiche["etapes"], t["etapes"]):
        q_f = et_f.get("quete")
        q_t = et_t.get("quete")
        if bool(q_f) != bool(q_t):
            erreurs.append(f"{id_} étape {et_f['n']} : quête manquante ou en trop")
        if q_f and "|" in q_f["type"] and not isinstance(q_t, list):
            erreurs.append(f"{id_} étape {et_f['n']} : deux quêtes exclusives attendues")
        if et_f.get("si") and not et_t.get("si_sautee"):
            erreurs.append(f"{id_} étape {et_f['n']} : texte « si_sautee » manquant")
    texte = json.dumps(t, ensure_ascii=False)
    for m in set(re.findall(r"\{([A-Za-z_]+)\}", texte)):
        if m not in roles:
            erreurs.append(f"{id_} : marqueur {{{m}}} inconnu")
    if "—" in texte:
        erreurs.append(f"{id_} : tiret cadratin")
    return erreurs

if __name__ == "__main__":
    os.makedirs(SORTIE, exist_ok=True)
    tout = []
    for id_, t in T.items():
        tout += verifier(id_, t)
        json.dump(dict(t, id=id_, _regle="Textes jouables, Proposé (fil [04]). Marqueurs = rôles de histoires/" + id_ + ".json, plus {heros}."),
                  open(os.path.join(SORTIE, id_ + ".json"), "w"), ensure_ascii=False, indent=1)
    print(f"{len(T)} histoires écrites dans {SORTIE}")
    print("\n".join(tout) if tout else "vérification : aucune erreur")
