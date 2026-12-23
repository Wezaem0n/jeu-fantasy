class_name OrdreChoisirReligion
extends Ordre
## Le groupe choisit sa religion (Religions) : une religion découverte, ou le culte du
## joueur, qu'il nomme. Au premier Petit temple bâti de sa ville, sans action (Validé) ;
## dans un grand temple, avec ou sans ville, 1 action (Proposé). Le choix vaut pour tout le groupe et
## ne se reprend pas (Proposé). Il retire Héritage et Esprit libre aussitôt.

var religion: String = ""
var nom_du_culte: String = ""


func _init(id_religion: String = "", nom: String = "") -> void:
	religion = id_religion
	nom_du_culte = nom


func type() -> StringName:
	return &"choisir_religion"


func parametres() -> Dictionary:
	return {"religion": religion, "nom_du_culte": nom_du_culte}


func charger_parametres(donnees: Dictionary) -> void:
	religion = str(donnees.get("religion", ""))
	nom_du_culte = str(donnees.get("nom_du_culte", ""))


func _actions(partie: Partie) -> int:
	return 0 if Religions.au_petit_temple(partie) else int(partie.reglages.valeur("religion.actions_au_grand_temple", 1))


func verifier(partie: Partie) -> String:
	var raison := Religions.raison_de_choisir(partie)
	if not raison.is_empty():
		return raison
	if not Religions.choix_possibles(partie).has(religion):
		return "Cette religion n'est pas encore découverte : il faut voir un de ses grands temples."
	if religion == Religions.CULTE and nom_du_culte.strip_edges().is_empty():
		return "Donne un nom à ton culte."
	if partie.horloge.actions_restantes() < _actions(partie):
		return "Plus d'action aujourd'hui."
	return ""


func appliquer(partie: Partie) -> void:
	partie.religion = religion
	if religion == Religions.CULTE:
		partie.nom_du_culte = nom_du_culte.strip_edges()
	partie.heritage_a_choisir = {}
	if _actions(partie) > 0:
		partie.horloge.terminer_actions(_actions(partie))
	partie.bus.annoncer(&"religion_choisie", {"religion": religion, "nom": Religions.nom(partie, religion)})
