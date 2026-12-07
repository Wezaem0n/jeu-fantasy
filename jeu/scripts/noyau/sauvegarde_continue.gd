class_name SauvegardeContinue
extends RefCounted
## La sauvegarde continue (Règles du jeu, Proposé) : la partie est réécrite après
## chaque ordre joué (action de carte, rencontre, repos…) et à la fin de la partie.
## L'écran de combat et le menu appelleront sauvegarder_maintenant() à chaque round,
## en entrant ou sortant d'un plan, et en quittant.
##
## Le mode de sauvegarde (D1) n'est pas tranché : en attendant, c'est le
## comportement par défaut, réglable par « sauvegarde.continue » dans les réglages.

var chemin: String = ""
var active: bool = true
## Nombre d'écritures réussies (pour l'écran et les tests).
var ecritures: int = 0
var derniere_erreur: Error = OK
## Référence faible : le bus de la partie tient cet objet, il ne doit pas la retenir.
var _partie: WeakRef


## Branche la sauvegarde continue sur une partie. Sans chemin : celui de la seed.
static func brancher(partie: Partie, chemin_fichier: String = "") -> SauvegardeContinue:
	var continue_ := SauvegardeContinue.new()
	continue_._partie = weakref(partie)
	continue_.chemin = chemin_fichier if not chemin_fichier.is_empty() else Sauvegarde.chemin_pour(partie)
	continue_.active = bool(partie.reglages.valeur("sauvegarde.continue", true))
	partie.bus.ecouter(&"ordre_joue", continue_._sur_evenement)
	partie.bus.ecouter(&"fin_de_partie", continue_._sur_evenement)
	return continue_


func sauvegarder_maintenant() -> Error:
	var partie: Partie = _partie.get_ref() if _partie else null
	if partie == null:
		return ERR_UNAVAILABLE
	derniere_erreur = Sauvegarde.ecrire(partie, chemin)
	if derniere_erreur == OK:
		ecritures += 1
	else:
		push_error("Sauvegarde continue impossible (%s) : %s" % [error_string(derniere_erreur), chemin])
	return derniere_erreur


func _sur_evenement(_donnees: Dictionary) -> void:
	if active:
		sauvegarder_maintenant()
