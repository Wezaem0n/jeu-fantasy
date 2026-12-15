class_name Mana
extends RefCounted
## Le mana des lanceurs de sorts (Règles du jeu, Validé pour les coûts et les repos ;
## réserve par niveau de [03], Proposé (provisoire)). Un personnage garde le mana dépensé depuis son
## dernier repos long ; sa réserve vient de son niveau et du type d'incantation de sa classe.


## « complete », « demi », « pacte » ou « aucune » (champ incantation.type de la classe).
static func type_d_incantation(p: Personnage, catalogue: Catalogue) -> String:
	if catalogue == null or not catalogue.a(p.classe):
		return "aucune"
	return str((catalogue.fiche(p.classe).valeur("incantation", {}) as Dictionary).get("type", "aucune"))


static func _table(type_incantation: String) -> String:
	# Proposé (provisoire) : la magie de pacte suit la table des lanceurs complets.
	return "complete" if type_incantation in ["complete", "pacte"] else "demi" if type_incantation == "demi" else ""


static func reserve(p: Personnage, catalogue: Catalogue, reglages: Reglages) -> int:
	var table := _table(type_d_incantation(p, catalogue))
	if table.is_empty():
		return 0
	var valeurs: Array = reglages.valeur("mana.%s.mana" % table, [])
	return int(valeurs[clampi(p.niveau, 1, valeurs.size()) - 1]) if not valeurs.is_empty() else 0


static func sort_max(p: Personnage, catalogue: Catalogue, reglages: Reglages) -> int:
	var table := _table(type_d_incantation(p, catalogue))
	if table.is_empty():
		return 0
	var valeurs: Array = reglages.valeur("mana.%s.sort_max" % table, [])
	var maximum := int(valeurs[clampi(p.niveau, 1, valeurs.size()) - 1]) if not valeurs.is_empty() else 0
	# Pas de sorts de niveau 6 à 9 en V1 (Alexandre, 10 décembre : « plafonner la V1 plus bas »).
	return mini(maximum, int(reglages.valeur("mana.sort_max_v1", 5)))


static func disponible(p: Personnage, catalogue: Catalogue, reglages: Reglages) -> int:
	return maxi(0, reserve(p, catalogue, reglages) - p.mana_depense)


## Le coût d'un sort de ce niveau (0 = gratuit, 1 = 2, 2 = 3, 3 = 5 … 9 = 13).
static func cout(niveau_sort: int, reglages: Reglages) -> int:
	var couts: Array = reglages.valeur("mana.cout_par_niveau", [0, 2, 3, 5, 6, 7, 9, 10, 11, 13])
	return int(couts[clampi(niveau_sort, 0, couts.size() - 1)])


## Après un repos : long = tout, moyen = la moitié de la réserve, court = magie de pacte seulement.
static func recuperer(p: Personnage, duree_repos: StringName, catalogue: Catalogue, reglages: Reglages) -> void:
	match duree_repos:
		&"long":
			p.mana_depense = 0
		&"moyen":
			p.mana_depense = maxi(0, p.mana_depense - ceili(reserve(p, catalogue, reglages) / 2.0))
		&"court":
			if type_d_incantation(p, catalogue) == "pacte":
				p.mana_depense = 0
