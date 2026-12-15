class_name OrdreAcheter
extends Ordre
## Acheter au marchand de la ville (fil [05], 5.8). Commercer ne coûte aucune action
## (Proposé) ; le héros principal doit être en ville. Payé sur le trésor (Proposé (provisoire) :
## en J1 la bourse du groupe et le trésor de la ville ne font qu'un). Un matériau (bois,
## pierre, fer) entre dans les réserves de la ville, dans la limite de leur place ;
## le reste va dans le coffre de la ville (R11).

var objet: String = ""
var etat: String = "neuf"
var nombre: int = 1


func _init(id_objet: String = "", etat_objet: String = "neuf", combien: int = 1) -> void:
	objet = id_objet
	etat = etat_objet
	nombre = combien


func type() -> StringName:
	return &"acheter"


func parametres() -> Dictionary:
	return {"objet": objet, "etat": etat, "nombre": nombre}


func charger_parametres(donnees: Dictionary) -> void:
	objet = str(donnees.get("objet", ""))
	etat = str(donnees.get("etat", "neuf"))
	nombre = int(donnees.get("nombre", 1))


func prix_pc(partie: Partie) -> int:
	return partie.marchand.prix_de_vente_pc(objet, etat, partie.reglages) * nombre


func verifier(partie: Partie) -> String:
	var raison := partie.peut_commercer()
	if not raison.is_empty():
		return raison
	if nombre < 1:
		return "Nombre invalide."
	if partie.marchand.en_stock(objet, etat) < nombre:
		return "Le marchand n'en a pas assez."
	if Marchand.est_ressource_de_ville(objet, partie.reglages):
		var place := partie.ville.plafond_stock(objet, partie.reglages) - int(partie.ville.stocks.get(objet, 0))
		if place < nombre:
			return "Plus de place dans les réserves (%d %s au plus)." % [maxi(0, place), objet]
	var prix := prix_pc(partie)
	if partie.tresor_pc < prix:
		return "Il faut %s (trésor : %s)." % [Marchand.en_pieces(prix), Marchand.en_pieces(partie.tresor_pc)]
	return ""


func appliquer(partie: Partie) -> void:
	var prix := partie.marchand.vendre_au_joueur(objet, etat, nombre, partie.reglages)
	partie.tresor_pc -= prix
	if Marchand.est_ressource_de_ville(objet, partie.reglages):
		partie.ville.stocks[objet] = int(partie.ville.stocks.get(objet, 0)) + nombre
	else:
		partie.changer_le_coffre(objet, etat, nombre)
	partie.bus.annoncer(&"achat", {"objet": objet, "etat": etat, "nombre": nombre, "prix_pc": prix})
