class_name FluxHasard
extends RefCounted
## Une suite de tirages reproductible (dés, pourcentages, choix au hasard).
##
## On ne crée jamais un flux à la main : on le demande à Hasard.flux(seed, domaine, contexte).
## Son état tient dans un petit dictionnaire (etat()) que la sauvegarde garde :
## après un rechargement, les tirages suivants sont exactement les mêmes.
##
## Toutes les fonctions n'utilisent que des entiers (sauf reel()), pour donner
## le même résultat sur toutes les machines.

## Graine de départ du flux (tirée de la seed de la partie, du domaine et du contexte).
var graine: int = 0
## Nombre de tirages déjà faits : utile pour vérifier et pour déboguer.
var tirages: int = 0

var _generateur := RandomNumberGenerator.new()


func _init(graine_depart: int = 0) -> void:
	graine = graine_depart
	_generateur.seed = graine_depart


## Un dé : de(20) donne un nombre de 1 à 20.
func de(faces: int) -> int:
	return entier(1, faces)


## Plusieurs dés plus un bonus, comme dans une fiche : des(2, 6, 3) = 2d6 + 3.
func des(nombre: int, faces: int, bonus: int = 0) -> int:
	var total := bonus
	for i in nombre:
		total += de(faces)
	return total


## 4d6 en gardant les 3 meilleurs (création du héros, règle Validée).
func caracteristique_4d6() -> int:
	var jets: Array[int] = [de(6), de(6), de(6), de(6)]
	jets.sort()
	return jets[1] + jets[2] + jets[3]


## Vrai avec « chance » % de réussite. Tire un d100 : réussi si le dé ≤ chance.
## La formule de réussite du jeu (bornée de 1 à 99 %) donne la chance.
func reussite(chance_pourcent: int) -> bool:
	return de(100) <= chance_pourcent


## Un entier entre minimum et maximum, les deux inclus.
func entier(minimum: int, maximum: int) -> int:
	tirages += 1
	if maximum <= minimum:
		# On consomme quand même un tirage, pour que la suite ne dépende pas du cas.
		_generateur.randi()
		return minimum
	return _generateur.randi_range(minimum, maximum)


## Un nombre entre 0 (inclus) et 1 (exclu), tiré d'un entier pour rester identique partout.
func reel() -> float:
	tirages += 1
	return float(_generateur.randi()) / 4294967296.0


## Un élément au hasard d'une liste (null si elle est vide).
func choisir(liste: Array) -> Variant:
	if liste.is_empty():
		return null
	return liste[entier(0, liste.size() - 1)]


## L'index tiré selon des poids entiers : [70, 30] donne 0 sept fois sur dix.
## Renvoie -1 si la somme des poids est nulle.
func choisir_pondere(poids: Array) -> int:
	var total := 0
	for p in poids:
		total += maxi(0, int(p))
	if total <= 0:
		return -1
	var seuil := entier(1, total)
	var cumul := 0
	for i in poids.size():
		cumul += maxi(0, int(poids[i]))
		if seuil <= cumul:
			return i
	return poids.size() - 1


## Mélange une liste sur place (Fisher-Yates), sans passer par shuffle() du moteur.
func melanger(liste: Array) -> void:
	for i in range(liste.size() - 1, 0, -1):
		var j := entier(0, i)
		var temporaire: Variant = liste[i]
		liste[i] = liste[j]
		liste[j] = temporaire


## Ce que la sauvegarde garde. Les entiers sont écrits en texte, car le JSON
## arrondit les grands nombres.
func etat() -> Dictionary:
	return {
		"graine": str(graine),
		"tirages": tirages,
		"etat": str(_generateur.state),
	}


## Recrée un flux exactement là où il en était.
static func depuis_etat(donnees: Dictionary) -> FluxHasard:
	var flux := FluxHasard.new(str(donnees.get("graine", "0")).to_int())
	flux.tirages = int(donnees.get("tirages", 0))
	flux._generateur.state = str(donnees.get("etat", "0")).to_int()
	return flux
