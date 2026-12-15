class_name OrdreRecruterCompagnon
extends Ordre
## Recruter un PNJ aventurier : à l'auberge de la ville (Partie.candidats_auberge), ou dans
## le lieu de la carte où se tient le groupe (« ailleurs » : PoolPnj, Validé le 15 déc.).
## 1 action, la prime payée sur le trésor, au plus 3 compagnons (Validé).
## Proposé (provisoire) : à l'auberge, le héros principal est censé être en ville.

## Rang du candidat dans la liste du lieu (0 = le premier).
var candidat: int = 0
## Vrai : un PNJ du lieu de la carte où est le groupe, pas de l'auberge de la ville.
var ailleurs: bool = false


func _init(rang_candidat: int = 0, dans_un_lieu: bool = false) -> void:
	candidat = rang_candidat
	ailleurs = dans_un_lieu


func type() -> StringName:
	return &"recruter_compagnon"


func parametres() -> Dictionary:
	return {"candidat": candidat, "ailleurs": ailleurs}


func charger_parametres(donnees: Dictionary) -> void:
	candidat = int(donnees.get("candidat", 0))
	ailleurs = bool(donnees.get("ailleurs", false))


## La liste où choisir : l'auberge de la ville, ou les PNJ du lieu où est le groupe.
func _liste(partie: Partie) -> Array[Dictionary]:
	if ailleurs:
		return PoolPnj.presents(partie.pnj_pool, partie.monde(), partie.position)
	return partie.candidats_auberge


func verifier(partie: Partie) -> String:
	if partie.heros_principal() == null:
		return "Il faut un héros principal pour recruter."
	var liste := _liste(partie)
	if candidat < 0 or candidat >= liste.size():
		return "Cet aventurier n'est pas ici." if ailleurs else "Ce candidat n'est pas à l'auberge."
	if partie.horloge.actions_restantes() < 1:
		return "Plus d'action aujourd'hui."
	if partie.groupe.filter(func(p: Personnage) -> bool: return p.role == &"compagnon").size() >= Partie.MAX_COMPAGNONS:
		return "Le groupe a déjà %d compagnons." % Partie.MAX_COMPAGNONS
	var prime := int(liste[candidat]["prime_po"]) * 100
	if partie.tresor_pc < prime:
		return "Il faut %d po pour la prime (trésor : %d po)." % [prime / 100, partie.tresor_pc / 100]
	return ""


func appliquer(partie: Partie) -> void:
	var fiche: Dictionary = _liste(partie)[candidat]
	if ailleurs:
		partie.pnj_pool.erase(fiche)
	else:
		partie.candidats_auberge.erase(fiche)
	partie.tresor_pc -= int(fiche["prime_po"]) * 100
	var compagnon := Personnage.depuis_dict(fiche["personnage"])
	partie.ajouter_compagnon(compagnon)
	partie.horloge.terminer_actions(1)
