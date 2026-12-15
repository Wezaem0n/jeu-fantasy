class_name OrdreRessusciter
extends Ordre
## Faire ressusciter un héros mort (principal ou compagnon) dans un grand temple (décision
## d'Alexandre du 14 décembre, Validé : les grands temples des religions existantes se
## trouvent en explorant, un culte fondé par le joueur ressuscite dans le grand temple
## qu'il bâtit ; pas de résurrection au petit temple). Jamais automatique (15 déc.).
## Tarif (Alexandre, 15 déc., Validé) : dans les 10 jours après la mort, Rappel à la vie
## à 500 + 5 × N² po ; après, résurrection du grand temple à 2 000 + 10 × N² po, sans
## limite de temps. Perte de 5 % du temps investi (niveau × 0,975 en gardant la
## fraction). Il revient à 1 PV (D&D). 1 action d'un héros vivant. Il faut au moins un
## grand temple connu (Partie.grands_temples) ; la religion du héros et le trajet jusqu'au
## temple ne sont pas encore comptés (à venir avec les religions et la carte des lieux).

var personnage: String = ""
## Vrai (par défaut) : le ressuscité devient héros principal ; faux : il revient en compagnon
## (Provisoire : [03] propose que le joueur choisisse, le ressuscité par défaut).
var prend_la_tete: bool = true


func _init(id_mort: String = "", a_la_tete: bool = true) -> void:
	personnage = id_mort
	prend_la_tete = a_la_tete


func type() -> StringName:
	return &"ressusciter"


func parametres() -> Dictionary:
	return {"personnage": personnage, "prend_la_tete": prend_la_tete}


func charger_parametres(donnees: Dictionary) -> void:
	personnage = str(donnees.get("personnage", ""))
	prend_la_tete = bool(donnees.get("prend_la_tete", true))


## Rappel à la vie (dans le délai) : drapeau options.groupe.resurrection ([03] 8b, A).
static func prix_po(niveau: int, reglages: Reglages) -> int:
	return OptionsV1.prix_resurrection_po(reglages, niveau)


## Résurrection du grand temple, après le délai : 2 000 + 10 × N² po.
static func prix_grand_temple_po(niveau: int, reglages: Reglages) -> int:
	return int(reglages.valeur("resurrection.grand_temple_base_po", 2000)) \
		+ int(reglages.valeur("resurrection.grand_temple_par_niveau_carre_po", 10)) * niveau * niveau


## Le prix pour ce mort aujourd'hui : Rappel à la vie dans le délai, sinon grand temple.
static func prix_du_jour(mort: Personnage, jour: int, reglages: Reglages) -> int:
	if jour - mort.jour_de_mort <= int(reglages.valeur("resurrection.delai_rappel_a_la_vie_jours", 10)):
		return prix_po(mort.niveau, reglages)
	return prix_grand_temple_po(mort.niveau, reglages)


## Le mort visé : celui qui est nommé, sinon le dernier mort.
func _mort(partie: Partie) -> Personnage:
	if personnage.is_empty():
		return partie.morts.back() if not partie.morts.is_empty() else null
	for p in partie.morts:
		if p.identifiant == personnage:
			return p
	return null


func verifier(partie: Partie) -> String:
	var mort := _mort(partie)
	if mort == null:
		return "Aucun héros mort à ressusciter."
	if partie.grands_temples.is_empty():
		return "Aucun grand temple connu : il faut en trouver un en explorant (le petit temple ne ressuscite pas)."
	if OptionsV1.quete_de_resurrection(partie.reglages, mort.niveau):
		# Option C : la quête du temple n'existe pas encore (à venir avec les quêtes de [04]).
		return "Le temple demande d'abord une quête pour un héros de ce niveau."
	var prix := prix_du_jour(mort, partie.horloge.jour, partie.reglages)
	if partie.tresor_pc < prix * 100:
		return "Il faut %d po au temple (trésor : %d po)." % [prix, partie.tresor_pc / 100]
	if partie.horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	return ""


func appliquer(partie: Partie) -> void:
	var mort := _mort(partie)
	partie.tresor_pc -= prix_du_jour(mort, partie.horloge.jour, partie.reglages) * 100
	var facteur := float(partie.reglages.valeur("resurrection.facteur_niveau", 0.975))
	mort.xp = Progression.xp_pour_niveau_fractionnaire(Progression.niveau_fractionnaire(mort.xp) * facteur)
	Progression.recalculer(mort, partie.hasard.seed_partie, partie.catalogue)
	partie.ressusciter(mort, prend_la_tete)
	partie.horloge.terminer_actions(1)
