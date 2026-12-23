class_name OrdrePayerTribut
extends Ordre
## Payer le tribut d'un raid annoncé (raids_v1 de [05], Proposé) : 2 po par point, ou 5 %
## du trésor si c'est plus ; le raid repart. Sans action ; depuis la ville, ou à 12 cases ou
## moins (un messager).


func type() -> StringName:
	return &"payer_tribut"


func verifier(partie: Partie) -> String:
	return Raids.raison_tribut(partie)


func appliquer(partie: Partie) -> void:
	Raids.payer_tribut(partie)
