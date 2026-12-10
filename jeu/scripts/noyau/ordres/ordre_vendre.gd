class_name OrdreVendre
extends Ordre
## Vendre au marchand de la ville (fil [05], 5.8) : il rachète selon l'état de l'objet
## (5 à 75 %, Validé ; matériaux 50 %, Proposé), dans la limite de sa bourse, et l'objet
## entre dans son stock. Aucune action (Proposé) ; le héros principal doit être en ville.
## Un matériau sort des réserves de la ville, le reste du coffre de la ville (R11).

var objet: String = ""
var etat: String = "neuf"
var nombre: int = 1
## Un objet unique du coffre (trésor, fil [05]) : gemmes et objets d'art à pleine valeur,
## objets magiques à 50 % de leur prix seulement là où il y a une tour de mage ou une
## académie de magie, dans la limite de la bourse du marchand.
var uid: String = ""

const BATIMENTS_MAGIQUES: Array[String] = ["batiments-tour-de-mage", "batiments-academie-de-magie"]


func _init(id_objet: String = "", etat_objet: String = "neuf", combien: int = 1) -> void:
	objet = id_objet
	etat = etat_objet
	nombre = combien


func type() -> StringName:
	return &"vendre"


func parametres() -> Dictionary:
	return {"objet": objet, "etat": etat, "nombre": nombre}.merged({"uid": uid} if not uid.is_empty() else {})


func charger_parametres(donnees: Dictionary) -> void:
	objet = str(donnees.get("objet", ""))
	etat = str(donnees.get("etat", "neuf"))
	nombre = int(donnees.get("nombre", 1))
	uid = str(donnees.get("uid", ""))


static func unique(id_unique: String) -> OrdreVendre:
	var ordre := OrdreVendre.new()
	ordre.uid = id_unique
	return ordre


## Ce que rapporte l'objet unique (pc), ou -1 s'il ne se vend pas ici.
static func prix_unique(partie: Partie, o: Dictionary) -> int:
	if str(o.get("objet", "")) == Tresor.GEMMES:
		return int(o.get("valeur_pc", 0))
	if o.has("valeur_pc") and partie.ville and partie.ville.batiments.any(
			func(b: Dictionary) -> bool: return BATIMENTS_MAGIQUES.has(str(b.get("id", "")))):
		return int(o["valeur_pc"]) / 2
	return -1


func verifier(partie: Partie) -> String:
	var raison := partie.peut_commercer()
	if not raison.is_empty():
		return raison
	if not uid.is_empty():
		var i := Inventaire.indice_unique(partie.coffre, uid)
		if i < 0:
			return "Cet objet n'est pas dans le coffre."
		var prix := prix_unique(partie, partie.coffre[i])
		if prix < 0:
			return "Il faut une tour de mage ou une académie de magie pour vendre un objet magique."
		if str(partie.coffre[i]["objet"]) != Tresor.GEMMES and prix > partie.marchand.bourse_pc:
			return "Le marchand n'a plus que %s." % Marchand.en_pieces(partie.marchand.bourse_pc)
		return ""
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
	if not uid.is_empty():
		var o: Dictionary = partie.coffre[Inventaire.indice_unique(partie.coffre, uid)]
		var prix := prix_unique(partie, o)
		partie.coffre.erase(o)
		if str(o["objet"]) != Tresor.GEMMES:
			partie.marchand.bourse_pc -= prix
		# 10 % du prix à chaque compagnon à la part qui était là quand l'objet fut trouvé.
		var gain := prix
		for id: Variant in o.get("parts", []):
			var p := partie.membre(str(id))
			if p and p.statut == &"part":
				var part := prix * int(partie.reglages.valeur("auberge.part_pourcent", 10)) / 100
				p.part_touchee_pc += part
				gain -= part
		prix = gain
		partie.tresor_pc += prix
		partie.bus.annoncer(&"vente", {"uid": uid, "objet": o["objet"], "gain_pc": prix})
		return
	var gain := partie.marchand.acheter_au_joueur(objet, etat, nombre, partie.reglages)
	partie.tresor_pc += gain
	if Marchand.est_ressource_de_ville(objet, partie.reglages):
		partie.ville.stocks[objet] = int(partie.ville.stocks.get(objet, 0)) - nombre
	else:
		partie.changer_le_coffre(objet, etat, -nombre)
	partie.bus.annoncer(&"vente", {"objet": objet, "etat": etat, "nombre": nombre, "gain_pc": gain})
