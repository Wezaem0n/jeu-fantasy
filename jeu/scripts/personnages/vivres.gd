class_name Vivres
extends RefCounted
## Les rations et l'épuisement (écarts E4 et E5 de [01], ecarts_moyens_spec.md).
##
## Au crépuscule, hors de la ville, chaque héros vivant mange 1 ration (la sienne d'abord,
## puis celles des autres). Sans ration : Constitution DD 10 ou 1 niveau d'épuisement ;
## après plus de 3 + mod. Con jours de suite sans manger, +1 automatique chaque jour (D&D
## 2024). En ville, l'auberge nourrit le groupe (Proposé (provisoire), en attendant le stock de la
## ville de [05]).
##
## Épuisement (D&D 2024) : 0 à 6 ; −2 par niveau aux jets d20, −1 case de vitesse par
## niveau ; mort au niveau 6. Un repos long retire 1 niveau si le héros a mangé au dernier
## crépuscule.

const RATION := "equipement-ration_1_jour"
const DOMAINE := "faim"


static func _reglage(reglages: Reglages, cle: String, defaut: Variant) -> Variant:
	return reglages.valeur("epuisement.%s" % cle, defaut) if reglages else defaut


## Les rations portées par le groupe (toutes piles et tous états).
static func rations(groupe: Array[Personnage]) -> int:
	var total := 0
	for p in groupe:
		for o: Dictionary in p.sac:
			if not Inventaire.est_unique(o) and o["objet"] == RATION:
				total += int(o["nombre"])
	return total


## Les jours de vivres : rations ÷ héros vivants (arrondi en dessous).
static func jours_de_vivres(groupe: Array[Personnage]) -> int:
	var vivants := groupe.filter(func(p: Personnage) -> bool: return not p.mort).size()
	return rations(groupe) / vivants if vivants > 0 else 0


## Retire 1 ration pour p : dans son sac d'abord, puis dans celui des autres. Vrai s'il en
## a trouvé une.
static func prendre_une_ration(p: Personnage, groupe: Array[Personnage]) -> bool:
	var porteurs: Array[Personnage] = [p]
	for autre in groupe:
		if autre != p:
			porteurs.append(autre)
	for porteur in porteurs:
		for o: Dictionary in porteur.sac:
			if not Inventaire.est_unique(o) and o["objet"] == RATION and int(o["nombre"]) > 0:
				Inventaire.changer(porteur.sac, RATION, str(o["etat"]), -1)
				return true
	return false


## Le malus aux jets d20 de l'épuisement.
static func malus_d20(p: Personnage, reglages: Reglages) -> int:
	return p.epuisement * int(_reglage(reglages, "malus_d20_par_niveau", 2))


static func malus_vitesse(p: Personnage, reglages: Reglages) -> int:
	return p.epuisement * int(_reglage(reglages, "malus_vitesse_cases_par_niveau", 1))


static func niveau_mortel(reglages: Reglages) -> int:
	return int(_reglage(reglages, "niveau_mortel", 6))


## Le jet de Constitution d'un héros (épuisement compris) contre un DD.
static func sauvegarde_de_constitution(p: Personnage, flux: FluxHasard, dd: int, reglages: Reglages) -> bool:
	return flux.de(20) + p.modificateur("constitution") - malus_d20(p, reglages) >= dd


## Les jours sans manger au-delà desquels la faim épuise sans jet : 3 + mod. Con (1 au moins).
static func jours_de_jeune_toleres(p: Personnage, reglages: Reglages) -> int:
	return maxi(1, int(_reglage(reglages, "jours_de_jeune_base", 3)) + p.modificateur("constitution"))
