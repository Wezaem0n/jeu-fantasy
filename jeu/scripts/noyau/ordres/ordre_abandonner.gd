class_name OrdreAbandonner
extends Ordre
## Abandonner la partie, depuis la pause et après confirmation : c'est une défaite
## avec la cause « abandon » (6.4, Proposé).


func type() -> StringName:
	return &"abandonner"


func possible_sans_heros() -> bool:
	return true


func possible_pendant_la_succession() -> bool:
	return true


func appliquer(partie: Partie) -> void:
	partie.terminer(&"abandon", "Le joueur a abandonné la partie.")
