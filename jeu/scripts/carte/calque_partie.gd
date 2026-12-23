class_name CalquePartie
extends Node2D
## Par-dessus la carte d'une partie : la ville du joueur, les villes et villages connus,
## les sites trouvés et les groupes de monstres visibles. Il tient aussi à jour le
## brouillard de CartePeinte. Redessiné seulement quand la partie change.

## Taille d'un pion de monstres, en rayons d'hexagone.
const TAILLE_PION := 0.95

var modele: ModelePartie
var peinte: CartePeinte


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func rafraichir() -> void:
	if modele and peinte:
		peinte.mettre_a_jour(modele.partie.cases_connues, Vision.cases_visibles(modele.partie))
	queue_redraw()


## Vrai si une ville, un village ou un site est dessiné sur cette case.
func lieu_dessine(c: Vector2i) -> bool:
	if modele.partie.ville and modele.partie.ville.case_ville == c or modele.sites_trouves().has(c):
		return true
	var etablissements := modele.partie.monde().etablissements
	return etablissements != null and etablissements.lieux.any(func(l: Dictionary) -> bool: return l["case"] == c)


func _draw() -> void:
	if modele == null:
		return
	var partie := modele.partie
	var monde := partie.monde()
	var lieux: Array[Dictionary] = []
	if monde.etablissements:
		for lieu: Dictionary in monde.etablissements.lieux:
			if partie.cases_connues.has(lieu["case"]) or Vision.est_visible(partie, lieu["case"]):
				lieux.append({"genre": lieu["genre"], "case": lieu["case"],
					"drapeau": CartePeinte.DRAPEAU_HOSTILE if lieu["hostile"] else CartePeinte.DRAPEAU_ALLIE})
	if partie.ville:
		lieux.append({"genre": "ma_ville", "case": partie.ville.case_ville, "drapeau": CartePeinte.DRAPEAU_JOUEUR})
	for q in partie.quetes:
		if not partie.lieux_trouves.has(str(q["site"]["id"])):
			continue
		lieux.append({"genre": CartePeinte.genre_du_repaire(str(q["site"]["nom"])), "case": QueteJ1.case_du_site(q), "drapeau": CartePeinte.DRAPEAU_HOSTILE})
	if LieuxAExplorer.actif(partie):
		for site in LieuxAExplorer.sites(partie):
			if LieuxAExplorer.trouve(partie, site):
				var type := LieuxAExplorer.type_de(partie, site)
				lieux.append({"genre": "mine" if type == "mine" else "tertre" if type == "crypte" else "repaire",
					"case": site["case"], "drapeau": CartePeinte.DRAPEAU_HOSTILE})
	lieux.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["case"].y < b["case"].y)
	for lieu in lieux:
		if peinte:
			CartePeinte.dessiner_lieu(self, lieu["genre"], lieu["case"], lieu["drapeau"], Vision.est_visible(partie, lieu["case"]))
		else:
			draw_circle(CartePeinte.centre(lieu["case"]), GrilleHex.TAILLE * 0.4, lieu["drapeau"])
	for g in modele.groupes_visibles():
		_dessiner_les_monstres(g)


func _dessiner_les_monstres(g: Dictionary) -> void:
	var t := GrilleHex.TAILLE
	# Sur la case du groupe ou d'un lieu, le pion se décale pour rester visible.
	var c: Vector2i = g["case"]
	var decale := c == modele.partie.position or lieu_dessine(c)
	var milieu := CartePeinte.centre(c) + (Vector2(t * 0.42, -t * 0.4) if decale else Vector2.ZERO)
	var espece := _espece_principale(g)
	var nom: String = ImagesCombat.PORTRAITS_DES_MONSTRES.get(espece, "")
	var cote := t * TAILLE_PION * (0.75 if decale else 1.0)
	dessiner_pion(self, milieu, cote, "monstres", ImagesCombat.image("pions/" + nom) if not nom.is_empty() else null,
		modele.catalogue.fiche(espece).nom if modele.catalogue.a(espece) else "?")
	var effectif := Population.effectif(g)
	if effectif > 1:
		var police := ThemeDB.fallback_font
		var coin := milieu + Vector2(cote * 0.2, cote * 0.5)
		draw_string_outline(police, coin, "×%d" % effectif, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0.08, 0.05, 0.05))
		draw_string(police, coin, "×%d" % effectif, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.93, 0.8))


## La fiche qui représente le groupe : son chef, sinon l'espèce la plus nombreuse.
static func _espece_principale(g: Dictionary) -> StringName:
	if g.get("chef", &"") != &"":
		return Population.fiche_de(g["chef"])
	var meilleure: StringName = &""
	var ids: Array = g["membres"].keys()
	ids.sort()
	for id: StringName in ids:
		if meilleure == &"" or int(g["membres"][id]) > int(g["membres"][meilleure]):
			meilleure = id
	return Population.fiche_de(meilleure)


## Un pion rond comme en combat : ombre, fond du camp, portrait (ou initiale), anneau.
static func dessiner_pion(calque: CanvasItem, milieu: Vector2, cote: float, camp: String, portrait: Texture2D, nom: String) -> void:
	var disque := Rect2(milieu - Vector2(cote, cote) / 2.0, Vector2(cote, cote))
	var ombre := ImagesCombat.image("pions/ombre")
	if ombre:
		var sous := disque.grow(cote * 0.12)
		sous.position += Vector2(0.07, 0.1) * cote
		calque.draw_texture_rect(ombre, sous, false, Color(1, 1, 1, 0.65))
	var fond := ImagesCombat.image("pions/fond_" + camp)
	if fond:
		calque.draw_texture_rect(fond, disque, false)
	else:
		calque.draw_circle(milieu, cote * 0.45, PlanDeCombat.HEROS if camp == "heros" else PlanDeCombat.MONSTRES)
	if portrait:
		calque.draw_texture_rect(portrait, disque, false)
	else:
		var police := ThemeDB.fallback_font
		var taille := int(cote * 0.5)
		calque.draw_string(police, milieu + Vector2(-cote / 2.0, taille * 0.36), nom.substr(0, 1).to_upper(),
			HORIZONTAL_ALIGNMENT_CENTER, cote, taille, Color.WHITE)
	var anneau := ImagesCombat.image("pions/anneau_" + camp)
	if anneau:
		calque.draw_texture_rect(anneau, disque, false)
