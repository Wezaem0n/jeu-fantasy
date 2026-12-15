class_name CalibrageCombats
extends RefCounted
## Rejoue les combats de test de [02] (test/donnees/combats_test_v1.json) avec le moteur du
## jeu et compare aux chiffres de sim_combat.py, tolérances comprises.
## Plan vide de 30 × 30 cases, départ à 12 cases, plein jour, comme la référence.
## Héros : tableau standard (15, 14, 13, 12, 10, 8) placé comme les héros de sim_combat.py
## (caractéristique principale, puis Constitution et Dextérité ou Force), humain, paquetage J1,
## niveau de jeu du cas ; le Magicien a lancé Armure du mage avant le combat (CA 14 de la référence).

const FICHIER := "res://test/donnees/combats_test_v1.json"
const TABLEAU_STANDARD: Array = [15, 14, 13, 12, 10, 8]
const CLASSES := {
	"Guerrier": "classes-guerrier", "Magicien": "classes-magicien", "Clerc": "classes-clerc",
	"Roublard": "classes-roublard", "Rôdeur": "classes-rodeur", "Occultiste": "classes-occultiste-warlock",
}
## Ordre des caractéristiques, de la plus haute valeur à la plus basse.
const ORDRES := {
	"Guerrier": ["force", "constitution", "dexterite", "sagesse", "intelligence", "charisme"],
	"Magicien": ["intelligence", "constitution", "dexterite", "sagesse", "charisme", "force"],
	"Clerc": ["sagesse", "constitution", "force", "dexterite", "charisme", "intelligence"],
	"Roublard": ["dexterite", "constitution", "sagesse", "intelligence", "force", "charisme"],
	"Rôdeur": ["dexterite", "constitution", "sagesse", "force", "intelligence", "charisme"],
	"Occultiste": ["charisme", "constitution", "dexterite", "sagesse", "intelligence", "force"],
}


## Le placement du tableau standard selon ORDRES (placement[i] = position de la valeur de
## la i-ème caractéristique dans le tableau).
static func placement(classe: String) -> Array:
	var ordre: Array = ORDRES.get(classe, Personnage.CARACTERISTIQUES)
	var resultat: Array = []
	for nom_carac in Personnage.CARACTERISTIQUES:
		resultat.append(ordre.find(nom_carac))
	return resultat


static func cas() -> Array:
	var texte := FileAccess.get_file_as_string(FICHIER)
	var donnees: Variant = JSON.parse_string(texte)
	return (donnees as Dictionary).get("combats", []) if donnees is Dictionary else []


## L'identifiant de fiche d'un ennemi du cas (les notes entre parenthèses sont retirées ;
## « (jeune… » désigne la variante jeune, donnees/correctifs/monstres_v1.json).
static func fiche_ennemi(ennemi: Dictionary) -> String:
	var texte := str(ennemi.get("fiche", ""))
	return texte.split(" ")[0] + ("-jeune" if texte.contains("(jeune") else "")


## Les héros du cas, frais (PV pleins, ressources pleines).
## fin_de_rang : niveau de jeu = 5 × niveau D&D (tous les PV du rang versés) au lieu du
## niveau de jeu du cas (entrée du rang).
static func heros_du_cas(un_cas: Dictionary, catalogue: Catalogue, fin_de_rang: bool = false) -> Array[Personnage]:
	var partie := Partie.new(7, catalogue)
	var groupe: Array[Personnage] = []
	for membre: Dictionary in un_cas.get("groupe", []):
		var classe := str(CLASSES.get(str(membre.get("classe", "")), ""))
		var choix := {"nom": str(membre.get("classe", "")), "espece": "especes-humain", "classe": classe, "serie": 0,
			"placement": placement(str(membre.get("classe", "")))}
		var p := CreationHeros.creer_depuis_series(choix, [TABLEAU_STANDARD], catalogue)
		p.identifiant = partie._nouvel_identifiant()
		partie.equiper_au_depart(p)
		# « armure lourde » dans le paquetage écrit (Clerc de [02], CA 18) : cotte de mailles.
		if str(membre.get("paquetage", "")).to_lower().contains("armure lourde") and catalogue.a(&"equipement-armures-lourdes"):
			p.equipe["armure"] = Inventaire.nouvel_unique(partie.nouvel_uid(), "equipement-armures-lourdes")
		var niveau := int(membre.get("niveau_de_jeu", 1))
		if fin_de_rang:
			niveau = 5 * int(membre.get("niveau_dnd", 1))
		if niveau > 1:
			p.xp = Progression.xp_pour_niveau(niveau)
			Progression.appliquer(p, partie.hasard.seed_partie, catalogue)
		p.armure_de_mage = classe == "classes-magicien"
		# PV fixes de D&D 2024 au niveau D&D du cas, comme la sim de [02] (15 déc.) :
		# dé max + Con au niveau 1, puis moyenne + 1 + Con par niveau.
		var fiche_classe := catalogue.fiche(StringName(classe)) if catalogue.a(StringName(classe)) else null
		if fiche_classe:
			var con := p.modificateur("constitution")
			p.pv_max = int(fiche_classe.valeur("pv_depart", 6)) + con \
				+ (int(membre.get("niveau_dnd", 1)) - 1) * (int(fiche_classe.valeur("pv_par_niveau", 4)) + con)
			p.pv = p.pv_max
		groupe.append(p)
	return groupe


## Chaque héros ne garde que les sorts nommés dans le paquetage écrit du cas ([02], 15 décembre :
## Clerc « Mot de guérison seul », Rôdeur « Marque du chasseur » sans Soins). Les tours de
## magie (attaques de sort) ne sont pas touchés.
static func sorts_du_paquetage_ecrit(un_cas: Dictionary, catalogue: Catalogue, reglages: Reglages) -> Reglages:
	var donnees: Dictionary = reglages._donnees.duplicate(true)
	var change := false
	for membre: Dictionary in un_cas.get("groupe", []):
		var texte := str(membre.get("paquetage", "")).to_lower()
		var classe := str(CLASSES.get(str(membre.get("classe", "")), ""))
		if texte.is_empty() or not (donnees["paquetage_j1"] as Dictionary).has(classe):
			continue
		var paquetage: Dictionary = donnees["paquetage_j1"][classe]
		var nomme := func(id: Variant) -> bool:
			var fiche := catalogue.fiche(StringName(str(id))) if catalogue.a(StringName(str(id))) else null
			return fiche != null and texte.contains(fiche.nom.to_lower())
		if paquetage.get("sorts") is Array:
			paquetage["sorts"] = (paquetage["sorts"] as Array).filter(nomme)
			change = true
		var par_niveau: Dictionary = paquetage.get("grimoire_par_niveau_de_sort", {})
		for niveau: Variant in par_niveau.keys():
			if par_niveau[niveau] is Array:
				par_niveau[niveau] = (par_niveau[niveau] as Array).filter(nomme)
	return Reglages.depuis_dict(donnees) if change else reglages


## Joue le cas `tirages` fois. Retourne les mêmes clés que « attendu », plus « issues ».
static func jouer(un_cas: Dictionary, catalogue: Catalogue, reglages: Reglages, tirages: int = -1,
		fin_de_rang: bool = false) -> Dictionary:
	if tirages < 0:
		tirages = int(un_cas.get("tirages", 1000))
	var composition: Array = []
	for ennemi: Dictionary in un_cas.get("ennemis", []):
		var id := fiche_ennemi(ennemi)
		if not catalogue.a(StringName(id)):
			return {"erreur": "fiche absente : %s" % id}
		composition.append({"fiche": id, "nombre": int(ennemi.get("nombre", 1))})
	if str((un_cas.get("regles", {}) as Dictionary).get("mort", "")) == "rare":
		var donnees: Dictionary = reglages._donnees.duplicate(true)
		(donnees["combat"] as Dictionary)["letalite"] = "mort_rare"
		reglages = Reglages.depuis_dict(donnees)
	reglages = sorts_du_paquetage_ecrit(un_cas, catalogue, reglages)
	var victoires := 0
	var defaites := 0
	var avec_mort := 0
	var rounds := 0
	var part_pv := 0.0
	var issues := {}
	for essai in tirages:
		var groupe := heros_du_cas(un_cas, catalogue, fin_de_rang)
		var combat := Combat.preparer(GrilleCarree.new(30, 30), groupe, composition,
			Hasard.flux(int(un_cas.get("graine_sim", 1)), "calibrage", [str(un_cas.get("id", "")), essai]),
			catalogue, reglages, 12)
		var issue := combat.jouer_jusqu_a_la_fin()
		issues[issue] = int(issues.get(issue, 0)) + 1
		rounds += combat.round
		var heros := combat.heros()
		if heros.any(func(c: Combattant) -> bool: return c.mort):
			avec_mort += 1
		if issue in Combat.ISSUES_VICTOIRE:
			victoires += 1
			var pv := 0
			var pv_max := 0
			for h in heros:
				pv += maxi(0, h.pv) if not h.mort else 0
				pv_max += h.pv_max
			part_pv += float(pv) / maxf(1.0, pv_max)
		elif issue in ["defaite", "heros_fuient"]:
			defaites += 1
	return {
		"victoire": float(victoires) / tirages,
		"defaite": float(defaites) / tirages,
		"nul": float(tirages - victoires - defaites) / tirages,
		"rencontres_avec_mort_pour_1000": 1000.0 * avec_mort / tirages,
		"pv_restants_si_victoire": part_pv / victoires if victoires > 0 else 0.0,
		"rounds_moyens": float(rounds) / tirages,
		"issues": issues,
		"tirages": tirages,
	}


## Vrai si la part de victoires est dans la tolérance du cas (élargie pour un petit
## nombre de tirages : 2 écarts-types d'un tirage binomial en plus).
static func victoire_dans_la_tolerance(un_cas: Dictionary, resultat: Dictionary) -> bool:
	var attendu := float((un_cas.get("attendu", {}) as Dictionary).get("victoire", 0.0))
	var tolerance := float((un_cas.get("tolerance", {}) as Dictionary).get("victoire", 0.04))
	var n := int(resultat.get("tirages", 1000))
	if n < 1000:
		tolerance += 2.0 * sqrt(attendu * (1.0 - attendu) / n)
	return absf(float(resultat.get("victoire", 0.0)) - attendu) <= tolerance


## « ok », « en attente » (le cas attend des sorts ou capacités pas encore codés, champ
## en_attente_de de [02]) ou « hors tolérance ».
static func statut(un_cas: Dictionary, resultat: Dictionary) -> String:
	if victoire_dans_la_tolerance(un_cas, resultat):
		return "ok"
	if un_cas.get("en_attente_de") != null and not str(un_cas.get("en_attente_de")).is_empty():
		return "en attente (%s)" % un_cas["en_attente_de"]
	return "**hors tolérance**"


## Une ligne de rapport Markdown pour le cas.
static func ligne(un_cas: Dictionary, resultat: Dictionary) -> String:
	var attendu: Dictionary = un_cas.get("attendu", {})
	if resultat.has("erreur"):
		return "| %s | %s | %s | — | — | — | — | %s |" % [un_cas.get("id"), un_cas.get("titre"), attendu.get("victoire"), resultat["erreur"]]
	return "| %s | %s | %.3f | %.3f | %s | %.2f / %.2f | %.1f / %.1f | %.2f / %.2f |" % [
		un_cas.get("id"), un_cas.get("titre"), float(attendu.get("victoire", 0)), float(resultat["victoire"]),
		statut(un_cas, resultat),
		float(attendu.get("rounds_moyens", 0)), float(resultat["rounds_moyens"]),
		float(attendu.get("rencontres_avec_mort_pour_1000", 0)), float(resultat["rencontres_avec_mort_pour_1000"]),
		float(attendu.get("pv_restants_si_victoire", 0)), float(resultat["pv_restants_si_victoire"])]
