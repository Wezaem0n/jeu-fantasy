class_name Marchand
extends RefCounted
## Le marchand de passage de J1 (fil [05], 5.8 ; étape 8 de l'ordre de codage).
## Chaque aube de semaine (jours 1, 8, 15…) : nouvelle variation de prix (−10 à +10 %),
## bourse remise à 500 po, nouveau stock tiré dans l'équipement de base. Il vend au prix
## local et rachète selon l'état de l'objet, dans la limite de sa bourse ; ce qu'on lui
## vend entre dans son stock. Les chiffres sont dans regles.json, section « marchand ».

const DOMAINE: String = "marchand"
const ETATS: Array[String] = ["neuf", "bon", "use", "abime", "casse"]

var semaine: int = 0
var variation: float = 0.0
var bourse_pc: int = 0
## Le stock : [{objet, etat, nombre}].
var stock: Array[Dictionary] = []


static func semaine_du_jour(jour: int, reglages: Reglages) -> int:
	return (jour - 1) / int(reglages.valeur("marchand.jours_par_semaine", 7)) + 1


## Le début d'une semaine : variation, bourse et stock (flux « marchand », [ville, semaine]).
## « habitants » : la taille de la ville, pour le stock de matériaux.
func nouvelle_semaine(seed_partie: int, ville: StringName, numero: int, reglages: Reglages, habitants: int = 0) -> void:
	semaine = numero
	var flux := Hasard.flux(seed_partie, DOMAINE, [String(ville), numero])
	var amplitude := float(reglages.valeur("marchand.variation_max", 0.1))
	variation = snappedf(lerpf(-amplitude, amplitude, flux.reel()), 0.001)
	bourse_pc = int(reglages.valeur("marchand.bourse_po", 500)) * 100
	stock.clear()
	for ligne: Dictionary in reglages.valeur("marchand.stock", []):
		var quantite := str(ligne.get("quantite", "1"))
		var nombre := 0
		match quantite:
			"1d4":
				nombre = flux.des(1, 4)
			"1d10x10":
				nombre = flux.des(1, 10) * 10
			"1d10xville":
				# Matériaux (fil [05], Proposé) : 1d10 × max(10, habitants ÷ 2).
				nombre = flux.des(1, 10) * maxi(10, habitants / 2)
			_:
				nombre = int(quantite)
		stock.append({"objet": str(ligne["objet"]), "etat": "neuf", "nombre": nombre})


static func ligne_du_catalogue(objet: String, reglages: Reglages) -> Dictionary:
	for ligne: Dictionary in reglages.valeur("marchand.stock", []):
		if str(ligne["objet"]) == objet:
			return ligne
	return {}


## Le prix local d'un objet neuf, en pc : prix D&D × (1 + variation) × type de lieu.
func prix_local_pc(objet: String, reglages: Reglages) -> int:
	var ligne := ligne_du_catalogue(objet, reglages)
	if ligne.is_empty():
		return 0
	var lieu: Dictionary = reglages.valeur("marchand.lieu", {})
	var facteur := float(lieu.get(str(ligne.get("type", "fabrique")), 1.0))
	return maxi(1, roundi(float(ligne["prix_po"]) * 100.0 * (1.0 + variation) * facteur))


## « 12 po 3 pa 5 pc » : un montant en pièces pour les messages.
static func en_pieces(pc: int) -> String:
	var morceaux: Array[String] = []
	if pc >= 100:
		morceaux.append("%d po" % (pc / 100))
	if pc % 100 >= 10:
		morceaux.append("%d pa" % (pc % 100 / 10))
	if pc % 10 > 0 or morceaux.is_empty():
		morceaux.append("%d pc" % (pc % 10))
	return " ".join(morceaux)


static func part_de_rachat(etat: String, reglages: Reglages) -> float:
	return float(reglages.valeur("marchand.rachat_selon_l_etat", {}).get(etat, 0.0))


## Ce que le marchand paie pour un objet dans cet état (pc, par objet). Une ligne qui a
## sa propre part de rachat (matériaux : 50 %) ne regarde pas l'état.
func prix_de_rachat_pc(objet: String, etat: String, reglages: Reglages) -> int:
	var ligne := ligne_du_catalogue(objet, reglages)
	var part := float(ligne["rachat"]) if ligne.has("rachat") else part_de_rachat(etat, reglages)
	return roundi(prix_local_pc(objet, reglages) * part)


## Vrai pour un matériau : il entre dans les réserves de la ville, pas dans le sac.
static func est_ressource_de_ville(objet: String, reglages: Reglages) -> bool:
	return bool(ligne_du_catalogue(objet, reglages).get("ressource_de_ville", false))


## Ce que le joueur paie pour un objet du stock (pc, par objet) : prix du neuf, réduit
## selon l'état pour un objet racheté (fil [05], Proposé : × état ÷ 75 %, au plus le prix du neuf).
func prix_de_vente_pc(objet: String, etat: String, reglages: Reglages) -> int:
	var part := part_de_rachat(etat, reglages) / maxf(0.01, part_de_rachat("neuf", reglages))
	return maxi(1, roundi(prix_local_pc(objet, reglages) * minf(1.0, part)))


func en_stock(objet: String, etat: String) -> int:
	for ligne in stock:
		if ligne["objet"] == objet and ligne["etat"] == etat:
			return int(ligne["nombre"])
	return 0


func _ajouter_au_stock(objet: String, etat: String, nombre: int) -> void:
	for ligne in stock:
		if ligne["objet"] == objet and ligne["etat"] == etat:
			ligne["nombre"] = int(ligne["nombre"]) + nombre
			if ligne["nombre"] <= 0:
				stock.erase(ligne)
			return
	if nombre > 0:
		stock.append({"objet": objet, "etat": etat, "nombre": nombre})


## Le joueur achète : le stock baisse, la bourse monte. Renvoie le prix total (pc).
func vendre_au_joueur(objet: String, etat: String, nombre: int, reglages: Reglages) -> int:
	var total := prix_de_vente_pc(objet, etat, reglages) * nombre
	_ajouter_au_stock(objet, etat, -nombre)
	bourse_pc += total
	return total


## Le joueur vend : la bourse baisse, l'objet entre dans le stock. Renvoie le gain (pc).
func acheter_au_joueur(objet: String, etat: String, nombre: int, reglages: Reglages) -> int:
	var total := prix_de_rachat_pc(objet, etat, reglages) * nombre
	bourse_pc -= total
	_ajouter_au_stock(objet, etat, nombre)
	return total


func vers_dict() -> Dictionary:
	return {"semaine": semaine, "variation": variation, "bourse_pc": bourse_pc, "stock": stock.duplicate(true)}


static func depuis_dict(donnees: Dictionary) -> Marchand:
	var marchand := Marchand.new()
	marchand.semaine = int(donnees.get("semaine", 0))
	marchand.variation = float(donnees.get("variation", 0.0))
	marchand.bourse_pc = int(donnees.get("bourse_pc", 0))
	for ligne: Dictionary in donnees.get("stock", []):
		marchand.stock.append({"objet": str(ligne["objet"]), "etat": str(ligne["etat"]), "nombre": int(ligne["nombre"])})
	return marchand
