class_name ServicesDesLieux
extends RefCounted
## Les services payants des villages PNJ et des villes de faction non hostiles (Alexandre,
## 15 déc., Validé : le repos à l'auberge et les soins se paient ; prix de [05] Validés le 22 déc.,
## regles.json « services_des_lieux »).
## - Auberge : 0,5 po par héros vivant et par nuit ; cette nuit-là, pas de rencontre.
## - Temple : Soins (niveau 1, 10 po) ou Prière de guérison (niveau 2, 50 po).


## Le lieu non hostile où se tient le groupe, ou {} (la ville du joueur n'en est pas un).
static func lieu_ici(partie: Partie) -> Dictionary:
	var carte := partie.monde()
	if carte == null or carte.etablissements == null:
		return {}
	for lieu: Dictionary in carte.etablissements.lieux:
		if lieu["case"] == partie.position and not bool(lieu.get("hostile", false)):
			return lieu
	return {}


static func a_une_auberge(lieu: Dictionary) -> bool:
	return not lieu.is_empty() and bool(lieu.get("auberge", false))


static func a_un_temple(lieu: Dictionary) -> bool:
	return not lieu.is_empty() and bool(lieu.get("temple", false))


static func heros_vivants(partie: Partie) -> int:
	return partie.groupe.filter(func(p: Personnage) -> bool: return not p.mort).size()


## Le prix d'une nuit à l'auberge pour le groupe, en pc.
static func prix_nuit_pc(partie: Partie) -> int:
	return heros_vivants(partie) * int(partie.reglages.valeur("services_des_lieux.auberge_pc_par_heros", 50))


## Les sorts du temple : id -> {niveau, prix_po, des, faces, bonus, groupe}.
static func sorts_du_temple(reglages: Reglages) -> Dictionary:
	return reglages.valeur("services_des_lieux.temple", {})
