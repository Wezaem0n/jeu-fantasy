class_name SauvegardeContinue
extends RefCounted
## La sauvegarde continue (Règles du jeu, Proposé) : la partie est réécrite après
## chaque ordre joué (action de carte, rencontre, repos…) et à la fin de la partie.
## L'écran de combat et le menu appelleront sauvegarder_maintenant() à chaque round,
## en entrant ou sortant d'un plan, et en quittant.
##
## D1 (Alexandre, 1er décembre) : c'est le mode Héroïque, par défaut. En mode Récit
## (choisi au lancement), on garde en plus une copie de la partie à chaque aube,
## pour les 3 derniers jours (« sauvegarde.recit_aubes_gardees »).
## « sauvegarde.continue » coupe seulement l'écriture automatique (réglage technique).

var chemin: String = ""
var active: bool = true
## Nombre d'écritures réussies (pour l'écran et les tests).
var ecritures: int = 0
var derniere_erreur: Error = OK
## Jour dont l'aube vient de passer et n'est pas encore gardée (mode Récit).
var _aube_a_garder: int = 0
## Référence faible : la partie tient cet objet (Partie.sauvegarde_continue), il ne doit pas la retenir.
var _partie: WeakRef


## Branche la sauvegarde continue sur une partie. Sans chemin : celui de la seed.
static func brancher(partie: Partie, chemin_fichier: String = "") -> SauvegardeContinue:
	var continue_ := SauvegardeContinue.new()
	continue_._partie = weakref(partie)
	partie.sauvegarde_continue = continue_
	continue_.chemin = chemin_fichier if not chemin_fichier.is_empty() else Sauvegarde.chemin_pour(partie)
	continue_.active = bool(partie.reglages.valeur("sauvegarde.continue", true))
	partie.bus.ecouter(&"ordre_joue", continue_._sur_evenement)
	partie.bus.ecouter(&"fin_de_partie", continue_._sur_evenement)
	partie.bus.ecouter(&"aube", continue_._sur_aube)
	# Une partie qui commence en Récit garde tout de suite l'aube du jour 1.
	if partie.mode_sauvegarde() == &"recit" and partie.horloge.actions_jouees == 0 \
			and not Sauvegarde.aubes_disponibles(continue_.chemin).has(partie.horloge.jour):
		continue_._garder_aube(partie)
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
	# L'aube passe au milieu d'un ordre (fin de journée, repos long) : on la garde
	# une fois l'ordre fini, quand la partie est entière.
	var partie: Partie = _partie.get_ref() if _partie else null
	if _aube_a_garder > 0 and partie and partie.mode_sauvegarde() == &"recit":
		_garder_aube(partie)
	_aube_a_garder = 0


func _sur_aube(donnees: Dictionary) -> void:
	_aube_a_garder = int(donnees.get("jour", 0))


func _garder_aube(partie: Partie) -> void:
	var gardees := int(partie.reglages.valeur("sauvegarde.recit_aubes_gardees", 3))
	var erreur := Sauvegarde.garder_aube(partie, chemin, gardees)
	if erreur != OK:
		derniere_erreur = erreur
		push_error("Copie de l'aube impossible (%s) : %s" % [error_string(erreur), chemin])
