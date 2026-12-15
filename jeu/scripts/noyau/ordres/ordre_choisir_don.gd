class_name OrdreChoisirDon
extends Ordre
## Choisir le don d'un palier atteint (niveaux 10, 20… 100 ; fil [03], Proposé (provisoire)) :
## +1 à une caractéristique permise par le don, et son effet (DonsPalier). Gratuit.
## Le changer plus tard sera un service payant de la ville (20 po × palier²), pas encore là.

var personnage: String = ""
var don: String = ""
var caracteristique: String = ""
## Le second choix de certains dons (compétence, sauvegarde, type de dégâts, faction).
var option: String = ""


func _init(id_personnage: String = "", id_don: String = "", carac: String = "", choix: String = "") -> void:
	personnage = id_personnage
	don = id_don
	caracteristique = carac
	option = choix


func type() -> StringName:
	return &"choisir_don"


func parametres() -> Dictionary:
	return {"personnage": personnage, "don": don, "caracteristique": caracteristique, "option": option}


func charger_parametres(donnees: Dictionary) -> void:
	personnage = str(donnees.get("personnage", ""))
	don = str(donnees.get("don", ""))
	caracteristique = str(donnees.get("caracteristique", ""))
	option = str(donnees.get("option", ""))


func verifier(partie: Partie) -> String:
	var p := partie.membre(personnage)
	if p == null:
		return "Personnage inconnu : %s." % personnage
	return DonsPalier.raison_choisir(p, don, caracteristique, option, partie.catalogue)


func appliquer(partie: Partie) -> void:
	DonsPalier.choisir(partie.membre(personnage), don, caracteristique, option, partie.hasard.seed_partie, partie.catalogue)
	partie.bus.annoncer(&"don_choisi", parametres())
