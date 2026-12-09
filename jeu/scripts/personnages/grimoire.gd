class_name Grimoire
extends RefCounted
## Grimoire et sorts préparés ([03], D&D 2024 ; Provisoire) : le Magicien a un grimoire
## (paquetage « sorts ») et en prépare une partie à chaque repos long ; seuls les sorts
## préparés se lancent. Nombre de sorts préparés selon le rang (niveau D&D) : section
## « preparation » du paquetage. Une classe sans préparation lance tout son paquetage.
## Les tours de magie (sorts_d_attaque) restent toujours disponibles.


static func _paquetage(p: Personnage, reglages: Reglages) -> Dictionary:
	return reglages.valeur("paquetage_j1.%s" % p.classe, {})


## Les sorts du grimoire (ids).
static func grimoire(p: Personnage, reglages: Reglages) -> Array[String]:
	var liste: Array[String] = []
	for id: Variant in _paquetage(p, reglages).get("sorts", []):
		liste.append(str(id))
	return liste


static func prepare_ses_sorts(p: Personnage, reglages: Reglages) -> bool:
	return _paquetage(p, reglages).has("preparation")


## Combien de sorts le personnage prépare (0 si sa classe ne prépare pas).
static func nombre_prepares(p: Personnage, reglages: Reglages) -> int:
	if not prepare_ses_sorts(p, reglages):
		return 0
	var table: Array = (_paquetage(p, reglages)["preparation"] as Dictionary).get("par_rang", [4])
	var rang := RegleReussite.niveau_dnd(p.niveau)
	return int(table[clampi(rang - 1, 0, table.size() - 1)])


## Les sorts que le personnage peut lancer : ses sorts préparés (ou la préparation par
## défaut tant qu'il n'a rien choisi), sinon tout le grimoire.
static func lancables(p: Personnage, reglages: Reglages) -> Array[String]:
	var livre := grimoire(p, reglages)
	if not prepare_ses_sorts(p, reglages):
		return livre
	var choix: Array = p.sorts_prepares if not p.sorts_prepares.is_empty() \
		else (_paquetage(p, reglages)["preparation"] as Dictionary).get("par_defaut", [])
	var liste: Array[String] = []
	for id: Variant in choix:
		if livre.has(str(id)) and not liste.has(str(id)) and liste.size() < nombre_prepares(p, reglages):
			liste.append(str(id))
	return liste


## Pourquoi cette préparation est refusée, ou "".
static func raison_preparation(p: Personnage, ids: Array, reglages: Reglages) -> String:
	if not prepare_ses_sorts(p, reglages):
		return "%s ne prépare pas ses sorts." % p.nom
	var livre := grimoire(p, reglages)
	var vus := {}
	for id: Variant in ids:
		if not livre.has(str(id)):
			return "%s n'est pas dans le grimoire." % id
		if vus.has(str(id)):
			return "%s est choisi deux fois." % id
		vus[str(id)] = true
	if ids.size() > nombre_prepares(p, reglages):
		return "Au plus %d sorts préparés." % nombre_prepares(p, reglages)
	return ""
