class_name Repos
extends RefCounted
## Les effets d'un repos sur un personnage (Règles du jeu, Validé ; écart E1 de [01]).
##
## - Repos court : dépenser des dés de vie (automatiquement jusqu'à 75 % des PV max, ou
##   un nombre choisi) ; les charges « repos court » reviennent ; magie de pacte.
## - Repos moyen : en plus, la moitié du mana et la moitié des charges « repos long ».
## - Repos long : tous les PV, tout le mana, toutes les charges, la moitié des dés de vie.
##
## Un personnage a un dé de vie par rang (niveau D&D), du type de sa classe (pv_depart),
## plus 1 avec le don Corps de légende. Les charges des capacités sont gardées sur le
## personnage (charges_utilisees) d'un combat à l'autre (écart E2).

const DOMAINE := "repos"
## Recharges gardées entre les combats ; « par_combat », « illimitee » et « » repartent
## à chaque combat.
const RECHARGES_GARDEES: Array[String] = ["repos_court", "repos_long"]


static func des_de_vie_max(p: Personnage) -> int:
	return Progression.rang(p.niveau) + (1 if p.a_le_don("corps-de-legende") else 0)


static func des_de_vie_restants(p: Personnage) -> int:
	return maxi(0, des_de_vie_max(p) - p.des_de_vie_depenses)


static func faces_du_de_de_vie(p: Personnage, catalogue: Catalogue) -> int:
	var classe := catalogue.fiche(p.classe) if catalogue != null and catalogue.a(p.classe) else null
	return int(classe.valeur("pv_depart", 6)) if classe else 6


## Le seuil du repos court automatique : on dépense des dés tant que pv < seuil × pv max.
static func seuil_auto(reglages: Reglages) -> float:
	return float(reglages.valeur("repos.seuil_des_de_vie_auto", 0.75)) if reglages else 0.75


## Dépense des dés de vie : « nombre » dés (−1 = automatique jusqu'au seuil). Chaque dé
## rend 1dN + Constitution (1 au moins). Renvoie les PV rendus.
static func depenser_des_de_vie(p: Personnage, flux: FluxHasard, catalogue: Catalogue, reglages: Reglages, nombre: int = -1) -> Dictionary:
	var resultat := {"des": 0, "pv": 0}
	if p.mort:
		return resultat
	var faces := faces_du_de_de_vie(p, catalogue)
	var cible := ceili(p.pv_max * seuil_auto(reglages))
	while des_de_vie_restants(p) > 0 and p.pv < p.pv_max:
		if nombre >= 0 and resultat["des"] >= nombre:
			break
		if nombre < 0 and p.pv >= cible:
			break
		var soin := maxi(1, flux.de(faces) + p.modificateur("constitution"))
		var avant := p.pv
		p.pv = mini(p.pv_max, p.pv + soin)
		p.des_de_vie_depenses += 1
		resultat["des"] += 1
		resultat["pv"] += p.pv - avant
	if p.pv > 0:
		p.reprise_dans = 0
	return resultat


## Le type de recharge d'une capacité : « repos_court », « repos_long », un dictionnaire
## {repos_court: n, repos_long: "toutes"} (recettes de [02]) ou autre chose.
static func recharge_de(fiche: FicheData) -> Variant:
	return fiche.valeur("recharge", "") if fiche else ""


static func charges_gardees(fiche: FicheData) -> bool:
	var recharge: Variant = recharge_de(fiche)
	return recharge is Dictionary or str(recharge) in RECHARGES_GARDEES


## Combien de charges utilisées ce repos rend (max = utilisations de la capacité).
static func charges_rendues(fiche: FicheData, duree: StringName, utilisees: int, maximum: int) -> int:
	var recharge: Variant = recharge_de(fiche)
	var moitie := ceili(maximum / 2.0)
	var rendues := 0
	if duree == &"long":
		rendues = utilisees
	elif recharge is Dictionary:
		var par_court: Variant = (recharge as Dictionary).get("repos_court", 0)
		var court := utilisees if str(par_court) == "toutes" else int(par_court)
		rendues = court if duree == &"court" else maxi(court, moitie)
	elif str(recharge) == "repos_court":
		rendues = utilisees
	elif str(recharge) == "repos_long" and duree == &"moyen":
		rendues = moitie
	return clampi(rendues, 0, utilisees)


## Applique un repos à un personnage vivant. des_choisis : nombre de dés de vie à
## dépenser (−1 = automatique). Renvoie les effets pour le journal :
## {pv, des, des_rendus, charges: [ids rendus], mana}.
static func appliquer(p: Personnage, duree: StringName, flux: FluxHasard, catalogue: Catalogue, reglages: Reglages, des_choisis: int = -1) -> Dictionary:
	var effets := {"pv": 0, "des": 0, "des_rendus": 0, "charges": [], "mana": 0}
	if p.mort:
		return effets
	var mana_avant := p.mana_depense
	Mana.recuperer(p, duree, catalogue, reglages)
	effets["mana"] = mana_avant - p.mana_depense
	var niveau_dnd := RegleReussite.niveau_dnd(p.niveau)
	for id: String in p.charges_utilisees.keys():
		var fiche := catalogue.fiche(StringName(id)) if catalogue.a(StringName(id)) else null
		var utilisees := int(p.charges_utilisees[id])
		var maximum := Combattant.utilisations_de(fiche, niveau_dnd, p) if fiche else utilisees
		var rendues := charges_rendues(fiche, duree, utilisees, maximum) if fiche else utilisees
		if rendues > 0:
			(effets["charges"] as Array).append(id)
		if utilisees - rendues <= 0:
			p.charges_utilisees.erase(id)
		else:
			p.charges_utilisees[id] = utilisees - rendues
	if duree == &"long":
		effets["pv"] = p.pv_max - p.pv
		p.pv = p.pv_max
		p.reprise_dans = 0
		effets["des_rendus"] = _rendre_des(p, maxi(1, des_de_vie_max(p) / 2))
		# Épuisement (D&D 2024) : −1 niveau, seulement si le héros a mangé au dernier crépuscule.
		if p.epuisement > 0 and p.jours_sans_manger == 0:
			var retire := mini(p.epuisement, int(reglages.valeur("epuisement.repos_long_retire", 1)) if reglages else 1)
			p.epuisement -= retire
			effets["epuisement"] = -retire
	else:
		var depenses := depenser_des_de_vie(p, flux, catalogue, reglages, des_choisis)
		effets["pv"] = depenses["pv"]
		effets["des"] = depenses["des"]
		# Endurance mythique (don de palier 90) : le repos moyen rend aussi la moitié des dés.
		if duree == &"moyen" and p.a_le_don("endurance-mythique"):
			effets["des_rendus"] = _rendre_des(p, maxi(1, des_de_vie_max(p) / 2))
	return effets


static func _rendre_des(p: Personnage, nombre: int) -> int:
	var rendus := mini(nombre, p.des_de_vie_depenses)
	p.des_de_vie_depenses -= rendus
	return rendus


## La durée du repos que donnent les actions non jouées au crépuscule (écart E3 :
## 1 = court, 2 ou 3 = moyen, Validé ; 4 = long, Proposé par [01]).
static func duree_des_actions_libres(non_jouees: int) -> StringName:
	if non_jouees >= 4:
		return &"long"
	if non_jouees >= 2:
		return &"moyen"
	if non_jouees == 1:
		return &"court"
	return &""
