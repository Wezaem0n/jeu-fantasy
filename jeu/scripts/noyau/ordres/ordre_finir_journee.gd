class_name OrdreFinirJournee
extends Ordre
## Finir la journée tout de suite : les actions non jouées deviennent du repos ([01]).


func type() -> StringName:
	return &"finir_journee"


func appliquer(partie: Partie) -> void:
	partie.horloge.finir_journee()
