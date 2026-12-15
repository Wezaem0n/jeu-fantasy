class_name OrdreChangerImpots
extends Ordre
## Changer le taux d'impôts (Gouverner, 1 action) : bas 5 pc, moyen 1 pa (Validé), haut 2 pa
## par habitant sans travail et par jour ; la prospérité suit (×1,25, ×1, ×0,5, Proposé (provisoire)).

const TAUX: Array[StringName] = [&"bas", &"moyen", &"haut"]

var taux: StringName = &"moyen"


func _init(nouveau_taux: StringName = &"moyen") -> void:
	taux = nouveau_taux


func type() -> StringName:
	return &"changer_impots"


func parametres() -> Dictionary:
	return {"taux": String(taux)}


func charger_parametres(donnees: Dictionary) -> void:
	taux = StringName(str(donnees.get("taux", "moyen")))


func verifier(partie: Partie) -> String:
	var raison := partie.peut_gouverner()
	if not raison.is_empty():
		return raison
	if not TAUX.has(taux):
		return "Taux inconnu : %s." % taux
	if partie.ville.taux_impots == taux:
		return "C'est déjà le taux en vigueur."
	return ""


func appliquer(partie: Partie) -> void:
	partie.ville.taux_impots = taux
	partie.bus.annoncer(&"impots_changes", {"taux": String(taux)})
	partie.horloge.terminer_actions(1)
