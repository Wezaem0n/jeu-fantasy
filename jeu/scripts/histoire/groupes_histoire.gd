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
	var vivants := heros_vivants(partie)
	return part * DifficulteRencontre.seuils_du_groupe(niveau_moyen(vivants), maxi(1, vivants.size()))[2]


## Le budget d'XP de toute la finale ([02], Proposé) : budget 2024 des héros vivants × la part
## prévue pour leur nombre × force élevée à « exposant_de_la_force », pour que chaque quête
## gagnée ou perdue pèse nettement sur les chances.
static func budget_de_la_finale(partie: Partie, force: float) -> float:
	var vivants := heros_vivants(partie)
	var nombre := maxi(1, vivants.size())
	# Une histoire peut avoir sa propre part et son propre exposant ([02], 24 déc. : dragon et
	# nécromancien, finale au repaire dans le noir), sinon la clé commune.
	var parts: Array = _reglage_de_la_finale(partie, "part_du_budget", [1.0])
	var poids := pow(force, float(_reglage_de_la_finale(partie, "exposant_de_la_force", 1.0)))
	return poids * float(parts[mini(nombre, parts.size()) - 1]) \
		* DifficulteRencontre.budget_2024(niveau_moyen(vivants), nombre)


static func _reglage_de_la_finale(partie: Partie, cle: String, defaut: Variant) -> Variant:
	if partie.histoire:
		return partie.histoire.reglage(partie, "finale." + cle, defaut)
	return partie.reglages.valeur("histoire.finale." + cle, defaut)


## La part du budget de chaque vague, selon le nombre de héros vivants (un héros seul n'en a
## qu'une : il n'a pas de repos entre deux vagues).
static func vagues_de_la_finale(partie: Partie) -> Array:
	var par_nombre: Array = partie.reglages.valeur("histoire.finale.vagues", [[1.0]])
	return par_nombre[mini(maxi(1, heros_vivants(partie).size()), par_nombre.size()) - 1]


static func heros_vivants(partie: Partie) -> Array:
	return partie.groupe.filter(func(p: Personnage) -> bool: return not p.mort)


static func niveau_moyen(heros: Array) -> float:
	var niveau := 0.0
	for p: Personnage in heros:
		niveau += p.niveau
	return niveau / maxi(1, heros.size())


## {id du monstre: nombre}. « chefs » non vide : un chef de cette liste mène le groupe.
## « brute » : la cible est un budget 2024, sans multiplicateur de nombre.
## « liste » et « prefere » : les monstres d'une autre histoire (vide : « histoire.monstres »).
static func composer(flux: FluxHasard, partie: Partie, cible: float, chefs: Array = [], brute: bool = false,
		liste: Array = [], prefere_ici: String = "") -> Dictionary:
	var monstres: Array = liste if not liste.is_empty() else partie.reglages.valeur("histoire.monstres", ["monstres-orc"])
	var prefere := prefere_ici if not prefere_ici.is_empty() else str(partie.reglages.valeur("histoire.monstre_prefere", "monstres-orc"))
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
				var xp := float(xp_brute(membres, partie.catalogue)) if brute else xp_ajustee(membres, heros, partie.catalogue)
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
