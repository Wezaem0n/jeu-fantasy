class_name Ordre
extends RefCounted
## Une action du joueur (marcher, se reposer, attaquer, ordonner un chantier…).
##
## Les écrans ne changent jamais l'état de la partie eux-mêmes : ils créent un ordre
## et le donnent à Partie.executer(). La partie le vérifie, l'applique et le note
## dans son journal. Rejouer le journal avec la même seed redonne la même partie.
##
## Pour ajouter un ordre : une classe qui hérite d'Ordre (son _init doit pouvoir
## se passer d'arguments), puis une ligne dans
## Ordres.types() (scripts/noyau/ordres/ordres.gd).


## Nom court et unique de l'ordre, écrit dans le journal (ex. &"se_reposer").
func type() -> StringName:
	return &""


## Ce qu'il faut pour rejouer l'ordre : des nombres, des textes, des ids.
func parametres() -> Dictionary:
	return {}


## L'inverse de parametres() : remet l'ordre tel qu'il a été noté dans le journal.
func charger_parametres(_parametres: Dictionary) -> void:
	pass


## "" si l'ordre est possible, sinon la raison, montrée au joueur.
func verifier(_partie: Partie) -> String:
	return ""


## Vrai si l'ordre reste possible quand aucun héros n'est vivant (partie d'essai sans
## lancement ; une vraie partie est perdue dès que tous les héros sont morts).
func possible_sans_heros() -> bool:
	return false


## Vrai si l'ordre reste possible pendant que le joueur choisit le compagnon qui prend la tête.
func possible_pendant_la_succession() -> bool:
	return false


## Applique l'ordre. N'est appelé qu'après une vérification réussie.
func appliquer(_partie: Partie) -> void:
	pass


func vers_dict() -> Dictionary:
	return {"type": String(type()), "parametres": parametres()}
