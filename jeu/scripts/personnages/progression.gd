class_name Progression
extends RefCounted
## Les niveaux des héros et des compagnons (Règles du jeu, La progression des héros).
##
## - Table d'XP sur 100 niveaux, facteur 2,6 (Validé le 1er décembre) : lue dans
##   donnees/reglages/table_xp.json, produite par le script table13.py de [03].
## - Rang = ⌈niveau / 5⌉, palier = ⌈niveau / 10⌉ ; le rang n est le niveau D&D n (Proposé).
## - PV : le niveau 1 donne tout le niveau D&D 1 (dé de vie au maximum + Constitution).
##   Chaque rang suivant tire son dé de vie une fois (Validé : un tirage par niveau
##   D&D), + Constitution, au moins 1, et chacun de ses 5 niveaux en donne 1/5 :
##   au bout du rang, les PV valent exactement ceux du niveau D&D (Proposé).
##   Le tirage vient de la seed (domaine « progression », personnage, rang) : il ne
##   dépend ni du moment ni de l'ordre des montées.
## Dons de palier : DonsPalier. Pas encore : points d'étape, rattrapage ×3, XP dégressive.

const CHEMIN_TABLE := "res://donnees/reglages/table_xp.json"
const NIVEAU_MAX := 100
const DOMAINE := "progression"

static var _xp_cumulee: Array = []


static func _table() -> Array:
	if _xp_cumulee.is_empty():
		var texte := FileAccess.get_file_as_string(CHEMIN_TABLE)
		var donnees: Variant = JSON.parse_string(texte)
		if donnees is Dictionary:
			for valeur: Variant in (donnees as Dictionary).get("xp_cumulee", []):
				_xp_cumulee.append(int(valeur))
		if _xp_cumulee.size() != NIVEAU_MAX + 1:
			push_error("Table d'XP illisible : %s" % CHEMIN_TABLE)
	return _xp_cumulee


## XP totale pour atteindre le niveau (0 au niveau 1).
static func xp_pour_niveau(niveau: int) -> int:
	return int(_table()[clampi(niveau, 1, NIVEAU_MAX)])


## Le niveau que donne une XP totale.
static func niveau_pour_xp(xp: int) -> int:
	var table := _table()
	var niveau := 1
	while niveau < NIVEAU_MAX and xp >= int(table[niveau + 1]):
		niveau += 1
	return niveau


static func rang(niveau: int) -> int:
	return ceili(niveau / 5.0)


static func palier(niveau: int) -> int:
	return ceili(niveau / 10.0)


## Les PV gagnés par tout le rang (2 et plus) : un tirage du dé de vie + Constitution.
static func pv_du_rang(p: Personnage, numero_rang: int, seed_partie: int, catalogue: Catalogue) -> int:
	var classe := catalogue.fiche(p.classe) if catalogue.a(p.classe) else null
	var faces := int(classe.valeur("pv_depart", 6)) if classe else 6
	var cle := p.cle_hasard if not p.cle_hasard.is_empty() else p.identifiant
	var flux := Hasard.flux(seed_partie, DOMAINE, [cle, numero_rang])
	return maxi(1, flux.de(faces) + p.modificateur("constitution"))


## PV max au niveau donné, à partir des PV du niveau 1.
static func pv_max_au_niveau(p: Personnage, pv_niveau_1: int, niveau: int, seed_partie: int, catalogue: Catalogue) -> int:
	var total := pv_niveau_1
	var dernier_rang := rang(niveau)
	for r in range(2, dernier_rang + 1):
		var gain := pv_du_rang(p, r, seed_partie, catalogue)
		var niveaux_faits := 5 if r < dernier_rang else niveau - 5 * (r - 1)
		total += gain * niveaux_faits / 5
	# Don de palier Endurci : +1 PV max par rang atteint (fil [03], Provisoire).
	if p.a_le_don("endurci"):
		total += dernier_rang
	return total


## Fait monter p d'autant de niveaux que son XP le permet. Renvoie les niveaux gagnés.
## Les PV gagnés s'ajoutent aux PV actuels (sauf pour un héros à 0 PV).
static func appliquer(p: Personnage, seed_partie: int, catalogue: Catalogue) -> Array[int]:
	var gagnes: Array[int] = []
	var cible := niveau_pour_xp(p.xp)
	if cible <= p.niveau or p.mort:
		return gagnes
	var pv_niveau_1 := p.pv_max - (pv_max_au_niveau(p, 0, p.niveau, seed_partie, catalogue))
	while p.niveau < cible:
		p.niveau += 1
		gagnes.append(p.niveau)
	var nouveau_max := pv_max_au_niveau(p, pv_niveau_1, p.niveau, seed_partie, catalogue)
	if p.pv > 0:
		p.pv += nouveau_max - p.pv_max
	p.pv_max = nouveau_max
	return gagnes


## L'XP d'un niveau fractionnaire (40,5 = mi-chemin entre les niveaux 40 et 41).
static func xp_pour_niveau_fractionnaire(niveau: float) -> int:
	var entier := clampi(floori(niveau), 1, NIVEAU_MAX)
	if entier >= NIVEAU_MAX:
		return xp_pour_niveau(NIVEAU_MAX)
	var fraction := niveau - entier
	return xp_pour_niveau(entier) + floori(fraction * (xp_pour_niveau(entier + 1) - xp_pour_niveau(entier)))


## Le niveau fractionnaire d'une XP (l'inverse du précédent).
static func niveau_fractionnaire(xp: int) -> float:
	var niveau := niveau_pour_xp(xp)
	if niveau >= NIVEAU_MAX:
		return float(NIVEAU_MAX)
	var bas := xp_pour_niveau(niveau)
	return niveau + float(xp - bas) / float(xp_pour_niveau(niveau + 1) - bas)


## Remet niveau et PV max d'accord avec l'XP, à la hausse comme à la baisse
## (résurrection : niveau × 0,975). Les PV actuels ne dépassent pas le nouveau max.
static func recalculer(p: Personnage, seed_partie: int, catalogue: Catalogue) -> void:
	var pv_niveau_1 := p.pv_max - pv_max_au_niveau(p, 0, p.niveau, seed_partie, catalogue)
	p.niveau = niveau_pour_xp(p.xp)
	p.pv_max = pv_max_au_niveau(p, pv_niveau_1, p.niveau, seed_partie, catalogue)
	p.pv = mini(p.pv, p.pv_max)
