class_name Hasard
extends RefCounted
## Tout le hasard du jeu passe par ici (tâche 6.1 du plan directeur).
##
## Principe : la seed de la partie fixe tout. Chaque tirage dépend de trois choses :
##   1. la seed de la partie ;
##   2. le « domaine » qui tire (combat, butin, carte…) ;
##   3. le « contexte » (quelle rencontre, quelle case, quel jour…).
## Ainsi, un tirage de butin en plus ne décale jamais les dés d'un combat,
## et le plan d'une case est le même qu'on le visite en premier ou en dernier.
##
## Deux façons de tirer :
##   - Hasard.valeur(...) : un tirage sans mémoire, pour générer le monde.
##     Les mêmes arguments donnent toujours la même valeur.
##   - Hasard.flux(...) : une suite de tirages (un FluxHasard), pour le jeu
##     (combat, butin…). Son état se sauvegarde, donc recharger redonne les mêmes dés.
##
## Interdit ailleurs dans le code de jeu : randi(), randf(), randomize()…
## (un test le vérifie). Seuls les effets visuels sans conséquence peuvent
## utiliser le hasard du moteur, dans scripts/cosmetique/.

## À augmenter si la façon de dériver les graines change : les sauvegardes
## d'une autre version ne redonneraient plus le même monde.
const VERSION: int = 1

## Une seed de partie tient sur 40 bits : elle s'écrit en 8 caractères.
const BITS_SEED: int = 40
const MAX_SEED: int = (1 << BITS_SEED) - 1

const _MASQUE_32: int = 0xFFFFFFFF
## Alphabet de Crockford : pas de I, L, O, U, pour éviter les confusions.
const _ALPHABET: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"


## Graine propre à un domaine et un contexte, tirée de la seed de la partie.
## Exemple : Hasard.graine_derivee(seed, "combat", [id_rencontre]).
static func graine_derivee(seed_partie: int, domaine: String, contexte: Array = []) -> int:
	var cle := empreinte(_cle_texte(domaine, contexte))
	var bas := seed_partie & _MASQUE_32
	var haut := (seed_partie >> 32) & _MASQUE_32
	var a := melanger_32(bas ^ cle)
	var b := melanger_32(haut ^ melanger_32(cle ^ 0x9E3779B9))
	# 62 bits : toujours positif.
	return ((b & 0x3FFFFFFF) << 32) | a


## Une suite de tirages pour ce domaine et ce contexte.
static func flux(seed_partie: int, domaine: String, contexte: Array = []) -> FluxHasard:
	return FluxHasard.new(graine_derivee(seed_partie, domaine, contexte))


## Un tirage sans mémoire entre 0 (inclus) et 1 (exclu), pour la génération.
## Exemple : Hasard.valeur(seed, "carte.detail", [colonne, ligne]).
static func valeur(seed_partie: int, domaine: String, contexte: Array = []) -> float:
	var g := graine_derivee(seed_partie, domaine, contexte)
	var m := melanger_32((g & _MASQUE_32) ^ melanger_32((g >> 32) & _MASQUE_32))
	return float(m) / 4294967296.0


## Une seed de partie au hasard, pour « Nouvelle partie » sans seed choisie.
## C'est le seul endroit où le hasard du moteur est permis : il ne sert qu'à
## choisir la seed, qui est ensuite affichée et sauvegardée.
static func seed_aleatoire() -> int:
	var generateur := RandomNumberGenerator.new()
	generateur.randomize()
	return ((generateur.randi() & 0xFF) << 32 | generateur.randi()) & MAX_SEED


## La seed sous forme de code à partager, par exemple « 7K3Q-M9XA ».
static func seed_vers_code(seed_partie: int) -> String:
	var valeur_seed := seed_partie & MAX_SEED
	var code := ""
	for i in BITS_SEED / 5:
		code = _ALPHABET[valeur_seed & 31] + code
		valeur_seed >>= 5
	return code.substr(0, 4) + "-" + code.substr(4)


## Lit ce que le joueur a tapé : un code de seed, un nombre, ou n'importe quel mot
## (« dragon » donne toujours la même seed).
static func texte_vers_seed(texte: String) -> int:
	var propre := texte.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if propre.is_empty():
		return 0
	if propre.length() == BITS_SEED / 5 and _est_code(propre):
		var resultat := 0
		for caractere in propre:
			resultat = (resultat << 5) | _ALPHABET.find(_normaliser(caractere))
		return resultat
	if propre.is_valid_int():
		return propre.to_int() & MAX_SEED
	# Un mot : deux empreintes de 32 bits pour remplir 40 bits.
	var mot := texte.strip_edges().to_lower()
	return ((empreinte("seed-haut:" + mot) & 0xFF) << 32 | empreinte("seed-bas:" + mot)) & MAX_SEED


## Empreinte FNV-1a sur 32 bits, identique sur toutes les machines et versions.
static func empreinte(texte: String) -> int:
	var h := 0x811C9DC5
	for octet in texte.to_utf8_buffer():
		h = _multiplier_32(h ^ octet, 0x01000193)
	return h


## Mélange final de MurmurHash3 : chaque bit d'entrée change la moitié des bits de sortie.
static func melanger_32(x: int) -> int:
	var h := x & _MASQUE_32
	h ^= h >> 16
	h = _multiplier_32(h, 0x85EBCA6B)
	h ^= h >> 13
	h = _multiplier_32(h, 0xC2B2AE35)
	h ^= h >> 16
	return h


## Produit modulo 2^32, découpé pour ne jamais dépasser les entiers 64 bits.
static func _multiplier_32(a: int, b: int) -> int:
	a &= _MASQUE_32
	var bas := a * (b & 0xFFFF)
	var haut := (a * ((b >> 16) & 0xFFFF)) & 0xFFFF
	return (bas + (haut << 16)) & _MASQUE_32


static func _cle_texte(domaine: String, contexte: Array) -> String:
	var morceaux := PackedStringArray([domaine])
	for element in contexte:
		morceaux.append(_element_texte(element))
	return "|".join(morceaux)


## Les contextes sont écrits en texte stable (pas de str() sur un flottant).
static func _element_texte(element: Variant) -> String:
	match typeof(element):
		TYPE_INT, TYPE_STRING, TYPE_STRING_NAME, TYPE_BOOL:
			return str(element)
		TYPE_VECTOR2I:
			return "%d,%d" % [element.x, element.y]
		TYPE_VECTOR3I:
			return "%d,%d,%d" % [element.x, element.y, element.z]
		_:
			push_error("Hasard : contexte non stable (%s), utilise un entier, un texte ou un Vector2i." % type_string(typeof(element)))
			return var_to_str(element)


static func _normaliser(caractere: String) -> String:
	match caractere:
		"O":
			return "0"
		"I", "L":
			return "1"
	return caractere


static func _est_code(texte: String) -> bool:
	for caractere in texte:
		if _ALPHABET.find(_normaliser(caractere)) < 0:
			return false
	return true
