class_name OrdreFinirJournee
extends Ordre
## Finir la journée tout de suite : les actions non jouées deviennent du repos ([01]).


func type() -> StringName:
	return &"finir_journee"


func possible_sans_heros() -> bool:
	return true


func appliquer(partie: Partie) -> void:
	partie.horloge.finir_journee()
