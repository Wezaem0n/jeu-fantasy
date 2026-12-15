class_name ConseilAnneau
extends RefCounted
## Le niveau conseillé pour entrer dans un anneau (conseil_anneau.md de [01] et [02],
## Proposé, révisé le 15 décembre avec les monstres 2024) : 10p − 9 à 2 héros ou plus
## (premier niveau du rang D&D 2p − 1), 10p + 1 en solo. Le risque de défaite par combat
## se lit par anneau (au-delà de 4 : ligne 4) et par taille, à l'écart de rang.
## L'anneau 1 n'a pas de conseil. Le conseil n'interdit rien.


static func _r(reglages: Reglages, cle: String, defaut: Variant) -> Variant:
	return reglages.valeur("conseil_anneau.%s" % cle, defaut)


static func _ligne(table: Dictionary, taille: int) -> Variant:
	return table.get(str(clampi(taille, 1, 4)), table.get("4"))


## Le niveau conseillé pour l'anneau p à « taille » héros (0 pour l'anneau 1).
static func niveau_conseille(anneau: int, taille: int, reglages: Reglages) -> int:
	if anneau <= 1:
		return 0
	return 10 * anneau + int(_ligne(_r(reglages, "decalage", {"1": -4, "4": -9}), taille))


## Le risque de défaite par combat (0 à 1) pour un groupe de ce niveau et de cette taille.
static func risque(anneau: int, taille: int, niveau: int, reglages: Reglages) -> float:
	if anneau <= 1:
		return 0.0
	var table: Dictionary = _r(reglages, "risque_defaite", {})
	# Table par anneau puis par taille (15 décembre) ; l'ancienne était par taille seule.
	var par_anneau: Variant = table.get(str(clampi(anneau, 1, 4)), table.get("4"))
	var valeurs: Variant = _ligne(par_anneau, taille) if par_anneau is Dictionary else _ligne(table, taille)
	if valeurs == null or valeurs.size() < 3:
		return 0.0
	var ecart := RegleReussite.niveau_dnd(niveau) - (2 * anneau - 1)
	if ecart <= -1:
		return float(valeurs[0])
	if ecart == 0:
		return float(valeurs[1])
	return float(valeurs[2]) * pow(float(_r(reglages, "decroissance_au_dela", 0.5)), ecart - 1)


## Le mot affiché pour un risque (jamais de pourcentage seul).
static func mot(valeur: float, reglages: Reglages) -> String:
	for paire: Array in _r(reglages, "mots", [[0.10, "faible"], [0.25, "réel"], [0.50, "élevé"], [1.01, "très élevé"]]):
		if valeur < float(paire[0]):
			return str(paire[1])
	return "très élevé"


## « vert » (conseil atteint), « orange » (3 niveaux ou moins de retard) ou « rouge ».
static func couleur(anneau: int, taille: int, niveau: int, reglages: Reglages) -> String:
	var conseil := niveau_conseille(anneau, taille, reglages)
	if niveau >= conseil:
		return "vert"
	return "orange" if conseil - niveau <= 3 else "rouge"


## Vrai si un compagnon de plus ferait passer le risque sous 25 %.
static func un_compagnon_aiderait(anneau: int, taille: int, niveau: int, reglages: Reglages) -> bool:
	return risque(anneau, taille, niveau, reglages) >= 0.25 and risque(anneau, taille + 1, niveau, reglages) < 0.25


## Le texte du panneau avant d'entrer dans l'anneau (Ordre Marcher).
static func texte_du_panneau(anneau: int, taille: int, niveau: int, reglages: Reglages) -> String:
	return "Les monstres y sont prévus pour 4 héros de niveau %d. À %d héros de niveau %d, le risque de défaite par combat est %s. Une défaite ne tue presque jamais, mais elle coûte environ un jour et le butin. Conseillé : niveau %d%s." % [
		10 * anneau - 5, taille, niveau, mot(risque(anneau, taille, niveau, reglages), reglages),
		niveau_conseille(anneau, taille, reglages), ", ou un compagnon de plus" if un_compagnon_aiderait(anneau, taille, niveau, reglages) else ""]
