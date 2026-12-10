class_name OrdreVendre
extends Ordre
## Vendre au marchand de la ville (fil [05], 5.8) : il rachète selon l'état de l'objet
## (5 à 75 %, Validé ; matériaux 50 %, Proposé), dans la limite de sa bourse, et l'objet
## entre dans son stock. Aucune action (Proposé) ; le héros principal doit être en ville.
## Un matériau sort des réserves de la ville, le reste du coffre de la ville (R11).

var objet: String = ""
var etat: String = "neuf"
var nombre: int = 1


func _init(id_objet: String = "", etat_objet: String = "neuf", combien: int = 1) -> void:
	objet = id_objet
	etat = etat_objet
	nombre = combien


func type() -> StringName:
	return &"vendre"


func parametres() -> Dictionary:
	return {"objet": objet, "etat": etat, "nombre": nombre}


func charger_parametres(donnees: Dictionary) -> void:
	objet = str(donnees.get("objet", ""))
	etat = str(donnees.get("etat", "neuf"))
	nombre = int(donnees.get("nombre", 1))


func verifier(partie: Partie) -> String:
	var raison := partie.peut_commercer()
	if not raison.is_empty():
		return raison
	if nombre < 1:
		return "Nombre invalide."
	if not Marchand.ETATS.has(etat):
		return "État inconnu : %s." % etat
	if Marchand.ligne_du_catalogue(objet, partie.reglages).is_empty():
		return "Le marchand n'achète pas cet objet."
	var possede := int(partie.ville.stocks.get(objet, 0)) if Marchand.est_ressource_de_ville(objet, partie.reglages) \
		else partie.dans_le_coffre(objet, etat)
	if possede < nombre:
		return "Vous n'en avez pas assez."
	var gain := partie.marchand.prix_de_rachat_pc(objet, etat, partie.reglages) * nombre
	if gain > partie.marchand.bourse_pc:
		return "Le marchand n'a plus que %s." % Marchand.en_pieces(partie.marchand.bourse_pc)
	return ""


func appliquer(partie: Partie) -> void:
	var gain := partie.marchand.acheter_au_joueur(objet, etat, nombre, partie.reglages)
	partie.tresor_pc += gain
	if Marchand.est_ressource_de_ville(objet, partie.reglages):
		partie.ville.stocks[objet] = int(partie.ville.stocks.get(objet, 0)) - nombre
	else:
		partie.changer_le_coffre(objet, etat, -nombre)
	partie.bus.annoncer(&"vente", {"objet": objet, "etat": etat, "nombre": nombre, "gain_pc": gain})
