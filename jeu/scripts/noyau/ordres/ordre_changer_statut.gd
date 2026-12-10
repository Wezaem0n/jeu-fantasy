class_name OrdreChangerStatut
extends Ordre
## Passer un compagnon à la solde ou à la part ([03], 10 décembre, Provisoire) : 1 action,
## en ville, au plus une fois par mois et par compagnon.
## - Part → solde : toujours accepté, en payant la différence de prime au niveau actuel.
## - Solde → part : sans frais si sa préférence est la part ; sinon seulement à une affinité
##   d'au moins +5 avec le héros principal. La prime déjà payée n'est pas rendue.

var personnage: String = ""
var statut: StringName = &"solde"


func _init(id_personnage: String = "", nouveau_statut: StringName = &"solde") -> void:
	personnage = id_personnage
	statut = nouveau_statut


func type() -> StringName:
	return &"changer_statut"


func parametres() -> Dictionary:
	return {"personnage": personnage, "statut": String(statut)}


func charger_parametres(donnees: Dictionary) -> void:
	personnage = str(donnees.get("personnage", ""))
	statut = StringName(str(donnees.get("statut", "solde")))


## La différence de prime à payer pour passer de la part à la solde (pc).
static func difference_de_prime_pc(p: Personnage) -> int:
	return (Auberge.prime_po(p.niveau) - Auberge.prime_part_po(p.niveau)) * 100


func verifier(partie: Partie) -> String:
	var p := partie.membre(personnage)
	if p == null or p.role != &"compagnon":
		return "Seul un compagnon a un statut."
	if not [&"solde", &"part"].has(statut):
		return "Statut inconnu : %s." % statut
	if p.statut == statut:
		return "%s est déjà %s." % [p.nom, "à la part" if statut == &"part" else "à la solde"]
	if not partie.en_ville():
		return "On change de statut en ville."
	if partie.horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	if p.mois_changement_statut == partie.horloge.mois():
		return "%s a déjà changé de statut ce mois-ci." % p.nom
	if statut == &"solde" and partie.tresor_pc < difference_de_prime_pc(p):
		return "Il faut %s pour la différence de prime." % Marchand.en_pieces(difference_de_prime_pc(p))
	if statut == &"part" and p.preference != &"part" and p.affinite < int(partie.reglages.valeur("auberge.affinite_pour_la_part", 5)):
		return "%s préfère la solde : il faudrait une affinité de +%d." % [p.nom, int(partie.reglages.valeur("auberge.affinite_pour_la_part", 5))]
	return ""


func appliquer(partie: Partie) -> void:
	var p := partie.membre(personnage)
	if statut == &"solde":
		partie.tresor_pc -= difference_de_prime_pc(p)
	p.statut = statut
	p.mois_changement_statut = partie.horloge.mois()
	partie.bus.annoncer(&"statut_change", {"personnage": personnage, "statut": String(statut)})
	partie.horloge.terminer_actions(1)
