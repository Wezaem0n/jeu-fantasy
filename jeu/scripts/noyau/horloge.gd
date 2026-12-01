class_name Horloge
extends RefCounted
## Le temps de la carte : 4 actions par jour, puis crépuscule, nuit, aube, et fin de mois.
##
## Ordre des mises à jour (fil [01], tâche 1.1) :
##   1. action      : l'ordre se joue (déplacement, rencontre, combat, butin) ;
##   2. crépuscule  : après l'action 4 (rations, actions non jouées = repos) ;
##   3. nuit        : test de rencontre de nuit ;
##   4. aube        : début du jour suivant (recharges, ville, quêtes, sauvegarde du jour) ;
##   5. fin de mois : à l'aube des jours 31, 61… (reproduction, raids, histoires).
## Chaque système s'abonne au signal qui le concerne ; l'horloge ne connaît personne.

signal action_terminee(jour: int, action: int)
signal crepuscule(jour: int, actions_non_jouees: int)
signal nuit(jour: int)
signal aube(jour: int)
signal fin_de_mois(mois: int)

const ACTIONS_PAR_JOUR: int = 4
const JOURS_PAR_MOIS: int = 30

## Jour en cours, à partir de 1.
var jour: int = 1
## Actions déjà jouées aujourd'hui (0 à 3 ; 4 n'existe que pendant la nuit).
var actions_jouees: int = 0


func actions_restantes() -> int:
	return ACTIONS_PAR_JOUR - actions_jouees


## Numéro de l'action qui va se jouer (1 à 4).
func action_en_cours() -> int:
	return actions_jouees + 1


## Mois en cours, à partir de 1 (jours 1 à 30 = mois 1).
func mois() -> int:
	return (jour - 1) / JOURS_PAR_MOIS + 1


## Termine « nombre » actions. Après la 4e, la nuit passe toute seule.
## L'ordre qui appelle a déjà vérifié qu'il restait assez d'actions.
func terminer_actions(nombre: int = 1) -> void:
	assert(nombre >= 1 and nombre <= actions_restantes(), "Pas assez d'actions dans la journée.")
	for i in nombre:
		actions_jouees += 1
		action_terminee.emit(jour, actions_jouees)
	if actions_jouees >= ACTIONS_PAR_JOUR:
		_passer_la_nuit(0)


## Finit la journée tout de suite : les actions non jouées deviennent du repos (règle de [01]).
func finir_journee() -> void:
	var non_jouees := actions_restantes()
	actions_jouees = ACTIONS_PAR_JOUR
	_passer_la_nuit(non_jouees)


func _passer_la_nuit(actions_non_jouees: int) -> void:
	crepuscule.emit(jour, actions_non_jouees)
	nuit.emit(jour)
	jour += 1
	actions_jouees = 0
	aube.emit(jour)
	if (jour - 1) % JOURS_PAR_MOIS == 0:
		fin_de_mois.emit((jour - 1) / JOURS_PAR_MOIS)


func vers_dict() -> Dictionary:
	return {"jour": jour, "actions_jouees": actions_jouees}


func charger_dict(donnees: Dictionary) -> void:
	jour = int(donnees.get("jour", 1))
	actions_jouees = int(donnees.get("actions_jouees", 0))
