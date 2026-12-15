class_name OrdreRessusciter
extends Ordre
## Faire ressusciter le héros principal mort dans un grand temple (décision d'Alexandre du
## 14 décembre, Validé : les grands temples des religions existantes se trouvent en
## explorant, un culte fondé par le joueur ressuscite dans le grand temple qu'il bâtit ;
## pas de résurrection au petit temple), tant que le nouveau héros n'est pas arrivé (10 jours au plus, Rappel à la vie) :
## prix 500 + 5 × N² po sur le trésor, perte de 5 % du temps investi (niveau × 0,975
## en gardant la fraction). Il revient à 1 PV (D&D). 1 action d'un compagnon présent,
## aucune s'il ne reste personne. Il faut au moins un grand temple connu
## (Partie.grands_temples) ; la religion du héros et le trajet jusqu'au temple ne sont pas
## encore comptés (à venir avec les religions et la carte des lieux).


func type() -> StringName:
	return &"ressusciter"


func possible_sans_heros() -> bool:
	return true


## Drapeau options.groupe.resurrection ([03] 8b) : A et C 500 + 5 × N², B 500 po.
static func prix_po(niveau: int, reglages: Reglages) -> int:
	return OptionsV1.prix_resurrection_po(reglages, niveau)


func _mort(partie: Partie) -> Personnage:
	for p in partie.morts:
		if p.identifiant == str(partie.heritier_attendu.get("mort", "")):
			return p
	return null


func verifier(partie: Partie) -> String:
	if partie.heritier_attendu.is_empty() or partie.heritier_a_creer():
		return "Il n'est plus temps de ressusciter le héros."
	var mort := _mort(partie)
	if mort == null:
		return "Aucun héros mort à ressusciter."
	if partie.grands_temples.is_empty():
		return "Aucun grand temple connu : il faut en trouver un en explorant (le petit temple ne ressuscite pas)."
	if OptionsV1.quete_de_resurrection(partie.reglages, mort.niveau):
		# Option C : la quête du temple n'existe pas encore (à venir avec les quêtes de [04]).
		return "Le temple demande d'abord une quête pour un héros de ce niveau."
	var prix := prix_po(mort.niveau, partie.reglages)
	if partie.tresor_pc < prix * 100:
		return "Il faut %d po au temple (trésor : %d po)." % [prix, partie.tresor_pc / 100]
	if not partie.groupe.is_empty() and partie.horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	return ""


func appliquer(partie: Partie) -> void:
	var mort := _mort(partie)
	partie.tresor_pc -= prix_po(mort.niveau, partie.reglages) * 100
	var facteur := float(partie.reglages.valeur("succession.resurrection_facteur_niveau", 0.975))
	mort.xp = Progression.xp_pour_niveau_fractionnaire(Progression.niveau_fractionnaire(mort.xp) * facteur)
	Progression.recalculer(mort, partie.hasard.seed_partie, partie.catalogue)
	var avec_compagnon := not partie.groupe.is_empty()
	partie.ressusciter(mort)
	if avec_compagnon:
		partie.horloge.terminer_actions(1)
