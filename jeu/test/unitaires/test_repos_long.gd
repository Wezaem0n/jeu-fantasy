extends GutTest
## L'écran du repos long : préparer les sorts du grimoire, puis se reposer ([03]).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func test_preparer_et_se_reposer() -> void:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Ilse", "espece": "especes-humain",
		"classe": "classes-magicien", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var p := partie.heros_principal()
	p.mana_depense = 4
	var ecran := EcranReposLong.new()
	add_child_autofree(ecran)
	ecran.ouvrir(partie)
	assert_eq((ecran.choix[p.identifiant] as Array).size(), 4, "préparation par défaut")
	assert_string_contains(ecran.basculer(p.identifiant, "sorts-vague-tonnante"), "au plus 4")
	assert_eq(ecran.basculer(p.identifiant, "sorts-mains-brulantes"), "", "décoché")
	assert_eq(ecran.basculer(p.identifiant, "sorts-armure-de-mage"), "")
	assert_eq(ecran.se_reposer(), "")
	assert_eq(p.mana_depense, 0, "mana rendu")
	assert_eq(Grimoire.lancables(p, partie.reglages),
		["sorts-projectile-magique", "sorts-sommeil", "sorts-bouclier", "sorts-armure-de-mage"] as Array[String])


func test_sans_lanceur() -> void:
	var partie := Partie.lancer(Lancement.new(31, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)
	var ecran := EcranReposLong.new()
	add_child_autofree(ecran)
	ecran.ouvrir(partie)
	assert_true(ecran.choix.is_empty())
	assert_eq(ecran.se_reposer(), "")
