class_name ProfilsIA
extends RefCounted
## Profils d'IA des monstres de [02] (donnees/reglages/profils_ia_v1.json ; profils et finesse
## Proposés, engagement, achever, protège et pouvoirs Proposé (provisoire)s) : profil, rôle, cibles
## préférées, héros à terre (« ignore » ou « achever ») et moral, monstre par monstre.

const CHEMIN := "res://donnees/reglages/profils_ia_v1.json"

static var _par_id: Dictionary = {}
static var _charge := false


## Le profil du monstre, ou {} s'il n'en a pas.
static func de(id_fiche: StringName) -> Dictionary:
	if not _charge:
		_charge = true
		var donnees: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHEMIN))
		if donnees is Dictionary:
			for profil: Dictionary in (donnees as Dictionary).get("monstres", []):
				_par_id[StringName(str(profil.get("id", "")))] = profil
	if _par_id.has(id_fiche):
		return _par_id[id_fiche]
	# Variante (« monstres-dragon-vert-jeune ») : le profil du monstre de base.
	var texte := String(id_fiche)
	if texte.count("-") >= 2:
		return _par_id.get(StringName(texte.substr(0, texte.rfind("-"))), {})
	return {}


## Le profil d'un combattant : le sien, sinon celui de sa famille (bandit, dragonnet…).
static func du_combattant(c: Combattant) -> Dictionary:
	var profil := de(c.fiche_id)
	return profil if not profil.is_empty() or c.fiche_mere == &"" else de(c.fiche_mere)


## Pose le profil sur le combattant (monstre).
static func appliquer(c: Combattant) -> void:
	var profil := du_combattant(c)
	if profil.is_empty():
		return
	c.profil = str(profil.get("profil", c.profil))
	c.role = str(profil.get("role", c.role))
	c.a_terre = str(profil.get("a_terre", c.a_terre))
	c.cibles_preferees = (profil.get("cibles", []) as Array).duplicate()
	var moral: Dictionary = profil.get("moral", {})
	c.moral_immunise = bool(moral.get("immunise", false))
	c.repli_sous_25 = bool(moral.get("repli_individuel_sous_25pc", false))
	var avantage := 0
	for cle in ["base", "bonus_agressivite"]:
		match str(moral.get(cle, "")):
			"avantage":
				avantage += 1
			"desavantage", "desavantage_fuit_tot":
				avantage -= 1
	c.avantage_moral = clampi(avantage, -1, 1)
