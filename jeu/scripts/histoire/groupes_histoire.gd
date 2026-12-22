class_name GroupesHistoire
extends RefCounted
## Compose les groupes de monstres d'une histoire à la mesure des héros (Proposé, fil [04],
## à caler avec [02]) : on cherche dans la liste « histoire.monstres » la rencontre dont l'XP
## ajustée est la plus proche de la cible. La cible est une part du seuil « difficile » du
## groupe du joueur (DifficulteRencontre).

## Les compositions à moins de cet écart de la meilleure se valent : la seed choisit.
const TOLERANCE: float = 0.15


## L'XP ajustée visée pour les héros vivants : part × seuil difficile.
static func xp_cible(partie: Partie, part: float) -> float:
	var vivants := partie.groupe.filter(func(p: Personnage) -> bool: return not p.mort)
	var niveau := 0.0
	for p: Personnage in vivants:
		niveau += p.niveau
	niveau /= maxi(1, vivants.size())
	return part * DifficulteRencontre.seuils_du_groupe(niveau, maxi(1, vivants.size()))[2]


## {id du monstre: nombre}. « chefs » non vide : un chef de cette liste mène le groupe.
static func composer(flux: FluxHasard, partie: Partie, cible: float, chefs: Array = []) -> Dictionary:
	var monstres: Array = partie.reglages.valeur("histoire.monstres", ["monstres-orc"])
	var prefere := str(partie.reglages.valeur("histoire.monstre_prefere", "monstres-orc"))
	var maximum := int(partie.reglages.valeur("histoire.taille_max_groupe", 8))
	var heros := maxi(1, partie.taille_du_groupe())
	var possibles: Array[Dictionary] = []
	# Sans chef imposé, un monstre peut en mener d'autres d'une seule espèce.
	var meneurs: Array = chefs if not chefs.is_empty() else [""] + monstres
	for meneur: String in meneurs:
		for espece: String in monstres:
			if espece == meneur:
				continue
			for n in range(0 if not chefs.is_empty() else 1, maximum + (1 if meneur.is_empty() else 0)):
				var membres := {}
				if not meneur.is_empty():
					membres[StringName(meneur)] = 1
				if n > 0:
					membres[StringName(espece)] = n
				var xp := xp_ajustee(membres, heros, partie.catalogue)
				possibles.append({"membres": membres, "ecart": absf(xp - cible) / maxf(1.0, cible)})
	var meilleur := INF
	for p in possibles:
		meilleur = minf(meilleur, p["ecart"])
	var retenus := possibles.filter(func(p: Dictionary) -> bool: return p["ecart"] <= meilleur + TOLERANCE)
	var avec_prefere := retenus.filter(func(p: Dictionary) -> bool: return (p["membres"] as Dictionary).has(StringName(prefere)))
	return flux.choisir(avec_prefere if not avec_prefere.is_empty() else retenus)["membres"]


## XP des fiches × multiplicateur de nombre.
static func xp_ajustee(membres: Dictionary, heros: int, catalogue: Catalogue) -> float:
	var nombre := 0
	for id: StringName in membres:
		nombre += int(membres[id])
	return xp_brute(membres, catalogue) * DifficulteRencontre.multiplicateur(nombre, heros)


static func xp_brute(membres: Dictionary, catalogue: Catalogue) -> int:
	var total := 0
	for id: StringName in membres:
		var fiche := catalogue.fiche(id)
		total += int(fiche.valeur("xp_donnee", 0)) * int(membres[id]) if fiche else 0
	return total
