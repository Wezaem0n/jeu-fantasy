class_name AideCombat
extends RefCounted
## Ce que l'écran de combat explique au joueur : ce que fait une attaque, un sort ou une
## capacité, pourquoi une attaque est plus ou moins sûre, et comment s'est finie la bataille.
## Elle lit les fiches et le combat ; elle ne change rien et ne décide d'aucune règle.
##
## Une explication : {titre, cout, texte, details: [String]}.

const DEGATS := {"tranchant": "tranchants", "perforant": "perforants", "contondant": "contondants", "feu": "de feu",
	"froid": "de froid", "foudre": "de foudre", "tonnerre": "de tonnerre", "acide": "d'acide", "poison": "de poison",
	"necrotique": "nécrotiques", "radiant": "radiants", "force": "de force", "psychique": "psychiques"}
## Les bottes d'arme (SRD 5.2), telles que Combat les joue.
const BOTTES := {
	"renversement": "Renversement : un ennemi touché peut tomber à terre. Au contact, on le touche alors plus facilement.",
	"vexation": "Vexation : si tu touches, ta prochaine attaque contre lui a l'avantage.",
	"sape": "Sape : l'ennemi touché rate plus facilement sa prochaine attaque.",
	"ralentissement": "Ralentissement : l'ennemi touché perd 2 cases de déplacement.",
	"poussee": "Poussée : l'ennemi touché recule de 2 cases.",
	"enchainement": "Enchaînement : si tu touches, un second ennemi collé au premier prend aussi un coup.",
	"eraflure": "Éraflure : même raté, le coup fait quelques dégâts.",
}
const CARACTERISTIQUES := {"force": "Force", "dexterite": "Dextérité", "constitution": "Constitution",
	"intelligence": "Intelligence", "sagesse": "Sagesse", "charisme": "Charisme"}
const COUTS := {"action": "Coûte : 1 action", "action_bonus": "Coûte : 1 action bonus", "gratuit": "Gratuit", "reaction": "Réaction"}


static func degats_en_mots(type_degats: String) -> String:
	return "dégâts " + str(DEGATS.get(type_degats, type_degats)) if not type_degats.is_empty() else "dégâts"


static func _cases(n: int) -> String:
	return "%d case%s" % [n, "s" if n > 1 else ""]


static func attaque(c: Combattant, ligne: Dictionary) -> Dictionary:
	var des: Vector3i = ligne.get("des", Vector3i.ZERO)
	var portee := int(ligne.get("portee", 1))
	var details: Array[String] = []
	details.append("%d à %d %s." % [maxi(0, des.x + des.z), maxi(0, des.x * des.y + des.z), degats_en_mots(str(ligne.get("type", "")))])
	if ligne.has("sauvegarde"):
		var jet: Dictionary = ligne["sauvegarde"]
		details.append("L'ennemi l'évite s'il réussit un jet de %s." % CARACTERISTIQUES.get(str(jet.get("stat", "")), "sauvegarde"))
	else:
		details.append("Pour toucher : un dé à 20 faces %+d doit atteindre la défense de l'ennemi." % (int(ligne.get("bonus", 0)) + c.total_modificateurs("attaque")))
	if BOTTES.has(str(ligne.get("botte", ""))):
		details.append(BOTTES[str(ligne["botte"])])
	if portee > 1:
		details.append("Évite de tirer avec un ennemi à côté de toi : tu rates plus souvent.")
	if c.attaques_par_action > 1:
		details.append("Une action donne %d attaques." % c.attaques_par_action)
	return {"titre": str(ligne.get("nom", "Attaque")), "cout": COUTS["action"], "details": details,
		"texte": "Attaque à distance, jusqu'à %s." % _cases(portee) if portee > 1 else "Coup au contact : l'ennemi doit être sur une case voisine."}


static func sort(fiche: FicheData, mana: int) -> Dictionary:
	var details: Array[String] = []
	var des: Dictionary = fiche.valeur("des", {}) if fiche.valeur("des", {}) is Dictionary else {}
	var nombre := int(des.get("nombre", 0))
	var bonus := int(des.get("bonus", 0))
	var type_degats := str(fiche.valeur("degats_type", ""))
	if nombre > 0 and not type_degats.is_empty():
		details.append("%d à %d %s." % [nombre + bonus, nombre * int(des.get("faces", 0)) + bonus, degats_en_mots(type_degats)])
	var portee := int(fiche.valeur("portee", 0))
	details.append("Portée : %s." % _cases(portee) if portee > 0 else "Se lance sur toi ou autour de toi.")
	match str(fiche.valeur("resolution", "")):
		"attaque":
			details.append("Il faut toucher : le sort peut rater.")
		"sauvegarde":
			details.append("L'ennemi peut résister avec un jet de %s%s." % [CARACTERISTIQUES.get(str(fiche.valeur("sauvegarde_stat", "")), "sauvegarde"),
				" (il prend alors la moitié)" if bool(fiche.valeur("moitie_si_reussite", false)) else ""])
		"automatique":
			if nombre > 0 and not type_degats.is_empty():
				details.append("Il touche toujours.")
	if bool(fiche.valeur("concentration", false)):
		details.append("Concentration : un coup reçu peut l'interrompre, et tu n'en gardes qu'un à la fois.")
	var type_action := str(fiche.valeur("type_action", "action"))
	return {"titre": fiche.nom, "cout": "%s%s" % [COUTS.get(type_action, COUTS["action"]), ", %d mana" % mana if mana > 0 else ", sans mana"],
		"texte": str(fiche.valeur("description", "")), "details": details}


## « commune » : la phrase de l'écran pour une action commune, sinon la fiche parle.
static func capacite(fiche: FicheData, cout: String, commune: String = "") -> Dictionary:
	var texte := commune if not commune.is_empty() else str(fiche.valeur("description", fiche.valeur("effet", ""))) if fiche else ""
	return {"titre": fiche.nom if fiche else "", "cout": COUTS.get(cout, ""), "texte": texte, "details": [] as Array[String]}


## Ce qui aide ou gêne cette attaque, en mots courts : {pour: [String], contre: [String]}.
## Les mêmes causes que Combat._avantage(), pour celles que le joueur peut changer.
static func raisons(combat: Combat, a: Combattant, cible: Combattant, ligne: Dictionary) -> Dictionary:
	var pour: Array[String] = []
	var contre: Array[String] = []
	var de_pres := Combattant.est_au_contact(ligne) or combat.distance_entre(a, cible) <= 1
	if cible.a_etat(&"etats-a-terre"):
		(pour if de_pres else contre).append("il est à terre")
	if cible.a_modificateur("vexe_par", a.id):
		pour.append("tu l'as déjà touché")
	if cible.modificateurs.any(func(m: Dictionary) -> bool: return m.get("chiffre") == "aide_contre" and m.get("camp") == a.camp and m.get("proprietaire") != a.id):
		pour.append("un allié t'aide")
	if a.a_modificateur("avantage_prochaine_attaque"):
		pour.append("tu as pris le temps de viser")
	if not combat.voit(cible, a):
		pour.append("il ne te voit pas")
	if not combat.voit(a, cible):
		contre.append("tu ne le vois pas bien")
	if not Combattant.est_au_contact(ligne) and not combat.ennemis_debout_au_contact(a).is_empty():
		contre.append("un ennemi te colle")
	if cible.a_modificateur("desavantage_contre"):
		contre.append("il esquive")
	if a.a_modificateur("desavantage_prochaine_attaque"):
		contre.append("il t'a déséquilibré")
	if a.a_etat(&"etats-a-terre"):
		contre.append("tu es à terre")
	if a.a_etat(&"etats-empoisonne"):
		contre.append("tu es empoisonné")
	if combat.abri_depuis(a.case, a.taille, a, cible) > 0:
		contre.append("il est à l'abri")
	return {"pour": pour, "contre": contre}


## Un refus du combat, dit au joueur avec ce qu'il peut faire.
static func refus(raison: String) -> String:
	return {
		"Plus d'action ce tour.": "Tu as déjà joué ton action. Déplace-toi, ou finis ton tour.",
		"Cible hors de portée ou hors de vue.": "Trop loin ou caché : approche-toi, ou change d'attaque.",
		"Case hors de portée de déplacement.": "Trop loin : tu peux aller sur les cases du contour blanc.",
		"Il faut viser un ennemi.": "Choisis un ennemi (anneau rouge).",
	}.get(raison, raison)


## La fin du combat, héros par héros : {titre, lignes: [[texte, grave?]]}. « après_une_mort » :
## la phrase de ModelePartie sur ce qu'on peut faire pour un mort.
static func fin(combat: Combat, titre: String, apres_une_mort: String) -> Dictionary:
	var lignes: Array = []
	var bilan := combat.bilan()
	var defaite := str(bilan["issue"]) == "defaite"
	var heros := combat.combattants.filter(func(c: Combattant) -> bool: return c.camp == Combattant.JOUEUR and c.est_personnage)
	var morts := heros.filter(func(c: Combattant) -> bool: return c.mort)
	var a_terre := heros.filter(func(c: Combattant) -> bool: return not c.mort and c.pv <= 0)
	for c: Combattant in morts:
		lignes.append(["%s est mort. %s." % [c.nom, c.cause_de_mort], true])
	if not morts.is_empty():
		lignes.append([apres_une_mort, false])
	for c: Combattant in a_terre:
		lignes.append(["%s est tombé à 0 PV, mais a survécu de justesse : ses jets contre la mort ont réussi." % c.nom if defaite
			else "%s est tombé à 0 PV. Ses compagnons l'ont stabilisé à temps." % c.nom, true])
	if not a_terre.is_empty():
		lignes.append([("La défaite se paie : 0 PV, et 1 niveau d'épuisement. " if defaite else "") + "Repose-toi avant de te battre à nouveau.", false])
	if defaite and morts.size() < heros.size():
		titre = "Vaincu, mais vivant"
	elif defaite:
		titre = "Tous tes héros sont morts"
	if lignes.is_empty() and str(bilan["issue"]) in ["victoire", "monstres_fuient"]:
		lignes.append(["Personne n'est tombé.", false])
	return {"titre": titre, "lignes": lignes}
