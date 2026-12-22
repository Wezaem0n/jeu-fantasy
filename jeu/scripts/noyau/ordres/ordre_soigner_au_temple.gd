class_name OrdreSoignerAuTemple
extends Ordre
## Payer un sort de soin au temple d'un village PNJ ou d'une ville de faction non hostile
## (Alexandre, 15 déc., Validé : les soins se paient ; prix du Petit temple, Validés le 22 déc. :
## niveau 1 10 po, niveau 2 50 po). Proposé (provisoire) (fil [06]) : Soins (2d8 + 3 PV à un
## héros) ou Prière de guérison (2d8 + 3 PV à chaque héros) ; aucune action.

var sort: String = "soins"
## Le héros soigné par Soins ("" = le plus blessé).
var personnage: String = ""


func _init(sort_du_temple: String = "soins", identifiant: String = "") -> void:
	sort = sort_du_temple
	personnage = identifiant


func type() -> StringName:
	return &"soigner_au_temple"


func parametres() -> Dictionary:
	return {"sort": sort, "personnage": personnage}


func charger_parametres(donnees: Dictionary) -> void:
	sort = str(donnees.get("sort", "soins"))
	personnage = str(donnees.get("personnage", ""))


func _cibles(partie: Partie) -> Array[Personnage]:
	var cibles: Array[Personnage] = []
	var blesses := partie.groupe.filter(func(p: Personnage) -> bool: return not p.mort and p.pv < p.pv_max)
	if bool((ServicesDesLieux.sorts_du_temple(partie.reglages).get(sort, {}) as Dictionary).get("groupe", false)):
		cibles.assign(blesses)
		return cibles
	if personnage.is_empty():
		blesses.sort_custom(func(a: Personnage, b: Personnage) -> bool: return a.pv_max - a.pv > b.pv_max - b.pv)
		if not blesses.is_empty():
			cibles.append(blesses[0])
		return cibles
	for p: Personnage in blesses:
		if p.identifiant == personnage:
			cibles.append(p)
	return cibles


func verifier(partie: Partie) -> String:
	if not ServicesDesLieux.a_un_temple(ServicesDesLieux.lieu_ici(partie)):
		return "Pas de temple ici."
	var fiche: Dictionary = ServicesDesLieux.sorts_du_temple(partie.reglages).get(sort, {})
	if fiche.is_empty():
		return "Le temple ne lance pas ce sort : %s." % sort
	if _cibles(partie).is_empty():
		return "Personne à soigner."
	var prix := int(fiche.get("prix_po", 0)) * 100
	if partie.tresor_pc < prix:
		return "Il faut %d po au temple (trésor : %d po)." % [prix / 100, partie.tresor_pc / 100]
	return ""


func appliquer(partie: Partie) -> void:
	var fiche: Dictionary = ServicesDesLieux.sorts_du_temple(partie.reglages)[sort]
	# Le trésor d'avant le paiement distingue deux sorts payés le même jour.
	var flux := Hasard.flux(partie.hasard.seed_partie, "temple", [partie.horloge.jour, partie.tresor_pc, sort])
	partie.tresor_pc -= int(fiche["prix_po"]) * 100
	var soignes := {}
	for p in _cibles(partie):
		var gain := mini(p.pv_max - p.pv, flux.des(int(fiche["des"]), int(fiche["faces"]), int(fiche["bonus"])))
		p.pv += gain
		soignes[p.identifiant] = gain
	partie.bus.annoncer(&"soins_au_temple", {"sort": sort, "prix_po": int(fiche["prix_po"]), "soignes": soignes})
