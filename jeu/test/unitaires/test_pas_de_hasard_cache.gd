extends GutTest
## Vérifie qu'aucun script de jeu n'utilise le hasard du moteur (randi, randf…).
## Tout tirage doit passer par Hasard, sinon la seed ne fixe plus la partie
## et recharger pourrait changer les dés.

## Dossiers où le hasard du moteur reste permis : effets visuels sans conséquence.
const DOSSIERS_PERMIS := ["res://scripts/cosmetique/"]
## Fichiers du hasard lui-même.
const FICHIERS_DU_HASARD := ["res://scripts/noyau/hasard.gd", "res://scripts/noyau/flux_hasard.gd"]
## Fichiers en attente de correction, avec la tâche qui s'en charge.
const EXCEPTIONS_TEMPORAIRES := {
	"res://scripts/prototype_carte.gd": "tâche 6.8 : la nouvelle carte doit passer par Hasard",
}

var _interdits := RegEx.create_from_string(
	"(?<![\\w.])(randi|randf|randi_range|randf_range|randfn|randomize|seed)\\s*\\(|\\.randomize\\s*\\(|\\.shuffle\\s*\\(|\\.pick_random\\s*\\(|RandomNumberGenerator"
)


func test_aucun_tirage_hors_de_hasard() -> void:
	var fautes: PackedStringArray = []
	for chemin in _scripts_dans("res://scripts/"):
		if chemin in FICHIERS_DU_HASARD or EXCEPTIONS_TEMPORAIRES.has(chemin) or DOSSIERS_PERMIS.any(func(d: String) -> bool: return chemin.begins_with(d)):
			continue
		var lignes := FileAccess.get_file_as_string(chemin).split("\n")
		for numero in lignes.size():
			var ligne := lignes[numero].strip_edges()
			if ligne.begins_with("#"):
				continue
			if _interdits.search(ligne):
				fautes.append("%s:%d  %s" % [chemin, numero + 1, ligne])
	assert_eq(fautes.size(), 0, "Hasard du moteur utilisé hors de Hasard :\n" + "\n".join(fautes))


func test_l_expression_repere_les_tirages_caches() -> void:
	for interdit in ["var x := randi()", "randf_range(0, 1)", "liste.shuffle()", "ennemis.pick_random()",
			"randomize()", "rng.randomize()", "var rng := RandomNumberGenerator.new()"]:
		assert_not_null(_interdits.search(interdit), interdit)
	for permis in ["flux.de(20)", "Hasard.seed_vers_code(s)", "var randonnee := 3", "flux.melanger(liste)"]:
		assert_null(_interdits.search(permis), permis)


func _scripts_dans(dossier: String) -> PackedStringArray:
	var resultat: PackedStringArray = []
	var acces := DirAccess.open(dossier)
	if acces == null:
		return resultat
	for fichier in acces.get_files():
		if fichier.ends_with(".gd"):
			resultat.append(dossier + fichier)
	for sous_dossier in acces.get_directories():
		resultat.append_array(_scripts_dans(dossier + sous_dossier + "/"))
	return resultat
