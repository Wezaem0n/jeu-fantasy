extends GutTest
## Le marchand de J1 (fil [05], 5.8 ; étape 8 de l'ordre de codage).

var catalogue: Catalogue


func before_all() -> void:
	catalogue = Catalogue.depuis_dossier()


func _partie(seed_partie: int = 2024) -> Partie:
	return Partie.lancer(Lancement.new(seed_partie, {"nom": "Aldric", "espece": "especes-humain",
		"classe": "classes-guerrier", "serie": 0, "placement": [0, 1, 2, 3, 4, 5]}), catalogue)


func _finir_journees(partie: Partie, nombre: int) -> void:
	for i in nombre:
		assert_eq(partie.executer(OrdreFinirJournee.new()), "")


func test_semaines() -> void:
	var r := Reglages.charger()
	assert_eq([Marchand.semaine_du_jour(1, r), Marchand.semaine_du_jour(7, r), Marchand.semaine_du_jour(8, r),
		Marchand.semaine_du_jour(15, r)], [1, 1, 2, 3])


func test_exemple_de_05() -> void:
	# La chemise de mailles en bon état revendue 30 po, 2 potions achetées 60 po pièce :
	# la bourse passe de 500 à 590 po (variation nulle, hameau).
	var partie := _partie()
	partie.marchand.variation = 0.0
	partie.tresor_pc = 20000
	partie.changer_le_coffre("equipement-armures-intermediaires", "bon", 1)
	assert_eq(partie.marchand.prix_local_pc("equipement-armures-intermediaires", partie.reglages), 6000)
	assert_eq(partie.executer(OrdreVendre.new("equipement-armures-intermediaires", "bon", 1)), "")
	assert_eq(partie.tresor_pc, 20000 + 3000)
	partie.marchand._ajouter_au_stock("equipement-consommables", "neuf", 2)
	assert_eq(partie.executer(OrdreAcheter.new("equipement-consommables", "neuf", 2)), "")
	assert_eq(partie.marchand.bourse_pc, 59000)
	assert_eq(partie.dans_le_coffre("equipement-consommables", "neuf"), 2)
	assert_eq(partie.dans_le_coffre("equipement-armures-intermediaires", "bon"), 0)
	assert_eq(partie.marchand.en_stock("equipement-armures-intermediaires", "bon"), 1, "ce qu'on lui vend entre dans son stock")
	assert_eq(partie.horloge.actions_jouees, 0, "commercer ne coûte aucune action")


func test_meme_seed_memes_prix_et_variation_bornee() -> void:
	var a := _partie(7)
	var b := _partie(7)
	assert_eq(a.marchand.vers_dict(), b.marchand.vers_dict())
	var variations := {}
	for s in range(1, 30):
		var v := _partie(s).marchand.variation
		assert_between(v, -0.1, 0.1)
		variations[v] = true
	assert_gt(variations.size(), 10, "la variation change avec la seed")
	assert_eq(_partie(7).marchand.prix_local_pc("armes-epee-longue", a.reglages),
		roundi(1500 * (1.0 + a.marchand.variation) * 1.2), "objet fabriqué : +20 % dans un hameau")


func test_la_bourse_revient_a_500_au_jour_8() -> void:
	var partie := _partie()
	partie.tresor_pc = 1000000
	var objet: String = partie.marchand.stock[0]["objet"]
	assert_eq(partie.executer(OrdreAcheter.new(objet, "neuf", 1)), "")
	assert_gt(partie.marchand.bourse_pc, 50000)
	var variation := partie.marchand.variation
	_finir_journees(partie, 6)
	assert_eq(partie.horloge.jour, 7)
	assert_gt(partie.marchand.bourse_pc, 50000, "même semaine")
	_finir_journees(partie, 1)
	assert_eq(partie.horloge.jour, 8)
	assert_eq(partie.marchand.semaine, 2)
	assert_eq(partie.marchand.bourse_pc, 50000)
	assert_ne(partie.marchand.variation, variation, "nouvelle variation (seed 2024)")


func test_refus() -> void:
	var partie := _partie()
	partie.tresor_pc = 0
	var objet: String = partie.marchand.stock[0]["objet"]
	assert_string_contains(partie.executer(OrdreAcheter.new(objet, "neuf", 1)), "Il faut")
	assert_ne(partie.executer(OrdreAcheter.new(objet, "neuf", 99)), "", "pas assez en stock")
	assert_ne(partie.executer(OrdreAcheter.new("objet-inconnu", "neuf", 1)), "")
	assert_ne(partie.executer(OrdreVendre.new("armes-dague", "bon", 1)), "", "rien dans le coffre")
	# Au-delà de sa bourse, il refuse.
	partie.changer_le_coffre("equipement-armures-intermediaires", "neuf", 20)
	partie.marchand.variation = 0.0
	assert_string_contains(partie.executer(OrdreVendre.new("equipement-armures-intermediaires", "neuf", 12)), "plus que")
	assert_eq(partie.executer(OrdreVendre.new("equipement-armures-intermediaires", "neuf", 11)), "", "11 × 45 po = 495 po")
	assert_eq(partie.marchand.bourse_pc, 500)
	assert_ne(partie.executer(OrdreVendre.new("equipement-armures-intermediaires", "neuf", 1)), "")
	# Hors de la ville, pas de commerce.
	partie.position = Vector2i(3, 0)
	assert_string_contains(partie.executer(OrdreVendre.new("equipement-armures-intermediaires", "neuf", 1)), "en ville")


func test_materiaux_dans_les_reserves_de_la_ville() -> void:
	var partie := _partie()
	partie.tresor_pc = 1000000
	partie.marchand.variation = 0.0
	assert_eq(partie.marchand.prix_local_pc("fer", partie.reglages), 180, "2 po × 0,9 (matière, hameau)")
	assert_eq(partie.marchand.prix_de_rachat_pc("fer", "abime", partie.reglages), 90, "50 % quel que soit l'état")
	var bois := int(partie.ville.stocks["bois"])
	assert_eq(partie.executer(OrdreAcheter.new("bois", "neuf", 5)), "")
	assert_eq(int(partie.ville.stocks["bois"]), bois + 5)
	assert_eq(partie.dans_le_coffre("bois", "neuf"), 0)
	assert_eq(partie.executer(OrdreVendre.new("bois", "neuf", bois + 5)), "")
	assert_eq(int(partie.ville.stocks["bois"]), 0)
	partie.marchand._ajouter_au_stock("pierre", "neuf", 100000)
	var place := partie.ville.plafond_stock("pierre", partie.reglages) - int(partie.ville.stocks["pierre"])
	assert_string_contains(partie.executer(OrdreAcheter.new("pierre", "neuf", place + 1)), "place")


func test_sauvegarde_et_rejeu() -> void:
	# Le trésor de départ suffit : torches et bois.
	var partie := _partie()
	partie.changer_le_coffre("armes-dague", "use", 2)
	assert_eq(partie.executer(OrdreAcheter.new("equipement-torche", "neuf", 3)), "")
	_finir_journees(partie, 8)
	assert_eq(partie.executer(OrdreAcheter.new("bois", "neuf", 2)), "")
	assert_eq(partie.executer(OrdreVendre.new("armes-dague", "use", 1)), "")
	assert_eq(partie.dans_le_coffre("equipement-torche", "neuf"), 3)
	assert_eq(Partie.depuis_dict(JSON.parse_string(JSON.stringify(partie.vers_dict())), catalogue).empreinte(),
		partie.empreinte())


func test_stock_de_materiaux_selon_la_taille_de_la_ville() -> void:
	var r := Reglages.charger()
	var petit := Marchand.new()
	petit.nouvelle_semaine(11, &"ville-depart", 1, r, 10)
	var grand := Marchand.new()
	grand.nouvelle_semaine(11, &"ville-depart", 1, r, 100)
	for objet in ["bois", "pierre", "fer"]:
		assert_eq(petit.en_stock(objet, "neuf") % 10, 0, "1d10 × 10 pour 10 habitants")
		assert_eq(grand.en_stock(objet, "neuf"), petit.en_stock(objet, "neuf") * 5, "1d10 × 50 pour 100 habitants")
	# Un objet racheté en bon état se revend au prix du neuf × 50 ÷ 75, jamais plus que le neuf.
	petit.variation = 0.0
	assert_eq(petit.prix_de_vente_pc("equipement-armures-intermediaires", "bon", r), 4000)
	assert_eq(petit.prix_de_vente_pc("equipement-armures-intermediaires", "neuf", r), 6000)
