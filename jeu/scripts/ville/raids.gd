class_name Raids
## Les raids de monstres sur la ville du joueur (raids_v1.json et lieux_et_raids_v1 de [05],
## partie 2 ; formule de [02] ; garnison et D2 Validés ; le reste Proposé ; chiffres dans
## la section « raids » de regles.json).
##
## 1. Fin de mois : raid si u < min(0,5 ; 0,10 + 0,01 × ⌊trésor / 1 000 po⌋).
## 2. Source : les groupes errants agressifs les plus proches de la ville (12 cases au plus),
##    pris jusqu'à P(jour) / 2 points. Ils se massent à 2 cases de la ville et ne rôdent plus.
## 3. Alerte (événement « raid_annonce ») ; le raid arrive à l'aube suivante (Proposé
##    (provisoire), fil [06] : les « 2 tours » de l'alerte deviennent la journée qui reste).
##    Le joueur peut l'intercepter (combattre les groupes massés), payer le tribut
##    (OrdreRepondreRaid), ou laisser faire.
## 4. Arrivée : un héros en ville, les groupes entrent en ville et le combat se joue (D2) ;
##    sinon défense calculée : r = défense / raid, x = 1,3 r, p = x^1,6 / (1 + x^1,6).
##    Défense = (milice + soldats) × murs + compagnons ; milice : 1 garde de 25 points pour
##    10 habitants (Proposé) ; pas encore de soldats (caserne) ni de compagnons gardés en ville.
## 5. Perdu : 4 po par point + 10 % du reste du trésor, −10 % de chaque réserve, −2 % des
##    habitants, 1 bâtiment arrêté, prospérité × 0,5 pendant 30 jours ; la ville est rasée si
##    r < 0,25, ou au deuxième raid perdu en 30 jours (Partie.perdre_ville).
## Garnison (soldats_v1 de [05], Proposé) : chaque Poste de garde recrute 1d4 gardes par
## semaine parmi les habitants sans travail, 10 au plus par poste, pour une prime de 10 jours
## de solde ; solde payée à l'aube. Garde-fous de [05] : pas de raid avant le jour 60, le raid
## ne dépasse jamais P(jour) / 2, pas de ville rasée avant le niveau Village.
## Nomade : jamais de raid (N2, Validé).

const DOMAINE := "raids"


static func _r(partie: Partie, cle: String, defaut: Variant) -> Variant:
	return partie.reglages.valeur("raids." + cle, defaut)


static func actif(partie: Partie) -> bool:
	return partie.ville != null and partie.villes.has(Partie.VILLE_DE_DEPART) and bool(_r(partie, "actif", true))


## La puissance de référence du jour (Règles du jeu) : 490 au jour 30, 7 200 au jour 300,
## 26 000 au jour 1 200, en puissance entre ces jalons.
static func puissance_ref(jour: int) -> float:
	var jalons := [[30.0, 490.0], [300.0, 7200.0], [1200.0, 26000.0]]
	var d := float(jour)
	if d <= 30.0:
		return 490.0 * d / 30.0
	for i in jalons.size() - 1:
		var a: Array = jalons[i]
		var b: Array = jalons[i + 1]
		if d <= float(b[0]):
			return float(a[1]) * pow(d / float(a[0]), log(float(b[1]) / float(a[1])) / log(float(b[0]) / float(a[0])))
	return 26000.0 * pow(d / 1200.0, 0.926)


## La chance de raid à la fin du mois, selon le trésor en po.
static func chance_raid(partie: Partie, tresor_po: int) -> float:
	return minf(float(_r(partie, "chance_max", 0.5)),
		float(_r(partie, "chance_base", 0.1)) + float(_r(partie, "chance_par_1000_po", 0.01)) * floorf(maxi(0, tresor_po) / 1000.0))


## La chance de repousser un raid calculé (formule de [02]).
static func p_victoire(partie: Partie, r: float) -> float:
	var x := float(_r(partie, "facteur_x", 1.3)) * maxf(0.0, r)
	var k := float(_r(partie, "k", 1.6))
	var xk := pow(x, k)
	return xk / (1.0 + xk)


## Le mur de la ville : "aucun", "palissade", "muraille" ou "chateau".
static func mur(partie: Partie) -> String:
	var ids := partie.ville.batiments.map(func(b: Dictionary) -> String: return String(b["id"]))
	if ids.has("batiments-donjon-ou-petit-chateau"):
		return "chateau"
	if ids.has("batiments-muraille-de-pierre"):
		return "muraille"
	if ids.has("batiments-palissade") or not partie.ville.enclos.is_empty():
		return "palissade"
	return "aucun"


static func mult_mur(partie: Partie) -> float:
	return float((_r(partie, "murs", {}) as Dictionary).get(mur(partie), 1.0))


## Les points de la milice : 1 garde (25 points) pour 10 habitants.
static func milice(partie: Partie) -> int:
	return partie.ville.habitants / int(_r(partie, "habitants_par_garde", 10)) * int(_r(partie, "points_par_garde", 25))


## Les points des soldats (XP D&D de leur fiche, [02]) : les gardes.
static func soldats(partie: Partie) -> int:
	return partie.ville.gardes * int(_r(partie, "points_par_garde", 25))


## La défense calculée : (milice + soldats) × murs + compagnons (pas encore de compagnons
## gardés en ville).
static func defense(partie: Partie) -> float:
	return (milice(partie) + soldats(partie)) * mult_mur(partie)


## Recrutement du premier jour de la semaine et solde du jour, à l'aube.
static func garnison_a_l_aube(partie: Partie, jour: int) -> void:
	if partie.ville == null or not partie.villes.has(Partie.VILLE_DE_DEPART):
		return
	var v := partie.ville
	var solde_pc := roundi(float(_r(partie, "solde_garde_po", 0.5)) * 100.0)
	# La solde : un garde qu'on ne peut pas payer s'en va.
	while v.gardes > 0 and partie.tresor_pc < v.gardes * solde_pc:
		v.gardes -= 1
		partie.bus.annoncer(&"garde_parti", {"jour": jour})
	partie.tresor_pc -= v.gardes * solde_pc
	if (jour - 1) % 7 != 0:
		return
	var postes := v.nombre(&"batiments-poste-de-garde")
	if postes == 0:
		return
	var capacite := postes * int(v.spec(&"batiments-poste-de-garde", partie.reglages).get("capacite_soldats", 10))
	var sans_travail := v.habitants - v.gardes - int(v.dernier_bilan.get("travailleurs", 0))
	var flux := Hasard.flux(partie.hasard.seed_partie, DOMAINE, [jour, "recrues"])
	var prime_pc := solde_pc * int(_r(partie, "prime_jours_de_solde", 10))
	var venus := 0
	for i in postes:
		var n := mini(flux.de(4), mini(capacite - v.gardes, sans_travail - venus))
		while n > 0 and partie.tresor_pc >= prime_pc:
			partie.tresor_pc -= prime_pc
			v.gardes += 1
			venus += 1
			n -= 1
	if venus > 0:
		partie.bus.annoncer(&"gardes_recrutes", {"jour": jour, "nombre": venus, "total": v.gardes})


## L'or pris par un raid perdu, en po : 4 po par point + 10 % de ce qui reste, jamais plus
## que le trésor.
static func or_perdu(partie: Partie, points: float, tresor_po: int) -> int:
	var base := float(_r(partie, "perdu_po_par_point", 4)) * points
	if base >= tresor_po:
		return maxi(0, tresor_po)
	return mini(tresor_po, roundi(base + float(_r(partie, "perdu_pct_tresor", 0.1)) * (tresor_po - base)))


static func points_des_groupes(partie: Partie, ids: Array) -> float:
	var total := 0.0
	for gid: Variant in ids:
		var g: Dictionary = partie.population().groupes[int(gid)]
		if Population.effectif(g) > 0:
			total += TableauQuetes.points_du_groupe(g, partie.catalogue)
	return total


## Les groupes encore debout du raid en cours.
static func groupes_debout(partie: Partie) -> Array:
	var ids: Array = []
	for gid: Variant in partie.raid.get("groupes", []):
		if Population.effectif(partie.population().groupes[int(gid)]) > 0:
			ids.append(int(gid))
	return ids


# --- Fin de mois : le tirage -------------------------------------------------------------

static func fin_de_mois(partie: Partie, mois: int) -> void:
	if not actif(partie) or not partie.raid.is_empty():
		return
	var jour := partie.horloge.jour
	if jour < int(_r(partie, "pas_de_raid_avant_jour", 60)):
		return
	var flux := Hasard.flux(partie.hasard.seed_partie, DOMAINE, [mois, "tirage"])
	if flux.reel() >= chance_raid(partie, partie.tresor_pc / 100):
		return
	var voulu := puissance_ref(jour) * float(_r(partie, "raid_x_P", 0.5))
	var ville_case: Vector2i = partie.ville.case_ville
	var portee := int(_r(partie, "portee_source", 12))
	var proches: Array = []
	for g in partie.population().groupes:
		if Population.est_errant(g) and not TableauQuetes._civils(g) and CarteMonde.distance(g["case"], ville_case) <= portee:
			var ids: Array = (g["membres"] as Dictionary).keys()
			ids.sort()
			if partie.agressivite(Population.fiche_de(ids[0])) > 0:
				proches.append(g)
	proches.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := CarteMonde.distance(a["case"], ville_case)
		var db := CarteMonde.distance(b["case"], ville_case)
		return da < db or (da == db and int(a["id"]) < int(b["id"])))
	var pris: Array = []
	var points := 0.0
	for g: Dictionary in proches:
		# Le raid ne dépasse jamais P(jour) / 2 ([05]) : un groupe de trop reste chez lui.
		var p := TableauQuetes.points_du_groupe(g, partie.catalogue)
		if points + p > voulu:
			continue
		pris.append(int(g["id"]))
		points += p
	if pris.is_empty():
		return
	var g0: Dictionary = partie.population().groupes[int(pris[0])]
	var masse := case_de_masse(partie, g0["case"])
	for gid: int in pris:
		var g: Dictionary = partie.population().groupes[gid]
		g["case"] = masse
		g["raid"] = true
	var source := TableauQuetes._nom_du_groupe(partie, g0)
	var r := defense(partie) / maxf(1.0, points)
	partie.raid = {"groupes": pris, "points": roundi(points), "source": source, "annonce_le": jour,
		"arrivee": jour + int(_r(partie, "jours_avant_arrivee", 1)), "case": [masse.x, masse.y], "en_ville": false}
	partie.bus.annoncer(&"raid_annonce", {"points": roundi(points), "source": source, "arrivee": int(partie.raid["arrivee"]),
		"chance": roundi(100.0 * p_victoire(partie, r)), "tribut_po": tribut_po(partie), "case": [masse.x, masse.y]})


## La case où le raid se masse : à 2 cases de la ville, du côté d'où il vient.
static func case_de_masse(partie: Partie, origine: Vector2i) -> Vector2i:
	var ville_case: Vector2i = partie.ville.case_ville
	var ecart := int(_r(partie, "cases_d_approche", 2))
	var meilleure := ville_case
	var meilleure_d := 1 << 30
	for c in partie.monde().cases_autour(ville_case, ecart):
		if CarteMonde.distance(c, ville_case) != ecart or not OrdreMarcher.case_franchissable(partie, c):
			continue
		var d := CarteMonde.distance(c, origine)
		if d < meilleure_d or (d == meilleure_d and (c.x < meilleure.x or (c.x == meilleure.x and c.y < meilleure.y))):
			meilleure_d = d
			meilleure = c
	return meilleure


## Le tribut : 2 po par point, ou 5 % du trésor si c'est plus.
static func tribut_po(partie: Partie) -> int:
	var points := points_des_groupes(partie, groupes_debout(partie)) if not partie.raid.is_empty() else 0.0
	return maxi(roundi(float(_r(partie, "tribut_po_par_point", 2)) * points),
		roundi(float(_r(partie, "tribut_pct_tresor", 0.05)) * partie.tresor_pc / 100.0))


## "" si le joueur peut payer le tribut maintenant : le héros principal en ville, ou à 12
## cases ou moins (un messager), et assez d'or.
static func raison_tribut(partie: Partie) -> String:
	if partie.raid.is_empty() or bool(partie.raid.get("en_ville", false)):
		return "Aucun raid à payer."
	if groupes_debout(partie).is_empty():
		return "Le raid est déjà défait."
	if partie.ville == null or CarteMonde.distance(partie.position, partie.ville.case_ville) > int(_r(partie, "messager_cases", 12)):
		return "La ville est trop loin pour envoyer le tribut."
	if partie.tresor_pc < tribut_po(partie) * 100:
		return "Le trésor ne suffit pas (%d po)." % tribut_po(partie)
	return ""


static func payer_tribut(partie: Partie) -> void:
	var po := tribut_po(partie)
	partie.tresor_pc -= po * 100
	_noter(partie, "tribut", {"or_po": po})
	_disperser(partie)


# --- L'arrivée ---------------------------------------------------------------------------

## À l'aube : le raid arrive le jour dit.
static func aube(partie: Partie, jour: int) -> void:
	if partie.raid.is_empty():
		return
	if not actif(partie):
		_disperser(partie)
		partie.raid = {}
		return
	var debout := groupes_debout(partie)
	if debout.is_empty():
		_noter(partie, "repousse", {"intercepte": true})
		partie.raid = {}
		return
	if bool(partie.raid.get("en_ville", false)) or jour < int(partie.raid["arrivee"]):
		return
	var points := points_des_groupes(partie, debout)
	if partie.groupe.any(func(p: Personnage) -> bool: return p.pv > 0) and partie.en_ville():
		# Un héros en ville : le combat se joue (D2), groupe après groupe.
		for gid: int in debout:
			partie.population().groupes[gid]["case"] = partie.ville.case_ville
		partie.raid["en_ville"] = true
		partie.rencontre_en_attente = int(debout[0])
		partie.bus.annoncer(&"raid_arrive", {"points": roundi(points), "joue": true})
		return
	var r := defense(partie) / maxf(1.0, points)
	var p := p_victoire(partie, r)
	var u := Hasard.flux(partie.hasard.seed_partie, DOMAINE, [jour, "defense"]).reel()
	if u < p:
		for gid: int in debout:
			var g: Dictionary = partie.population().groupes[gid]
			for m: StringName in (g["membres"] as Dictionary).keys():
				partie.population().retirer(gid, m, int(g["membres"][m]))
		_noter(partie, "repousse", {"chance": roundi(100.0 * p)})
		partie.raid = {}
		return
	perdre(partie, points, r)


## Un raid perdu : le pillage, et la ville rasée si la défense était trop faible ou si c'est
## le deuxième raid perdu en 30 jours.
static func perdre(partie: Partie, points: float, r: float) -> void:
	var jour := partie.horloge.jour
	var or_po := or_perdu(partie, points, partie.tresor_pc / 100)
	partie.tresor_pc -= or_po * 100
	var flux := Hasard.flux(partie.hasard.seed_partie, DOMAINE, [jour, "pillage"])
	var pille := partie.ville.piller(float(_r(partie, "perdu_pct_stocks", 0.1)), 0.0001,
		int(_r(partie, "jours_batiment_arrete", 7)), flux, partie.reglages)
	var partis := roundi(partie.ville.habitants * float(_r(partie, "perdu_habitants", 0.02)))
	partie.ville.habitants -= partis
	partie.ville.pillage_jours = int(_r(partie, "perdu_prosperite_jours", 30))
	var recent := partie.raids_historique.any(func(h: Dictionary) -> bool:
		return str(h["issue"]) == "perdu" and jour - int(h["jour"]) <= int(_r(partie, "jours_entre_deux_pertes", 30)))
	var niveaux: Array = _r(partie, "niveaux", ["campement", "hameau", "village", "bourg", "ville", "cite"])
	var assez_grande := niveaux.find(String(partie.ville.niveau)) >= niveaux.find(str(_r(partie, "pas_de_ville_rasee_avant", "village")))
	var rasee := assez_grande and (r < float(_r(partie, "r_ville_rasee", 0.25)) or recent)
	_noter(partie, "perdu", {"or_po": or_po, "stocks": pille["stocks"], "batiments": pille["batiments"],
		"habitants": partis, "rasee": rasee})
	_disperser(partie)
	if rasee:
		partie.perdre_ville(Partie.VILLE_DE_DEPART)


## Après un combat contre un groupe du raid (intercepté ou en ville).
static func apres_combat(partie: Partie, g: Dictionary, issue: String) -> void:
	if partie.raid.is_empty() or not (partie.raid.get("groupes", []) as Array).has(int(g["id"])):
		return
	var en_ville := bool(partie.raid.get("en_ville", false))
	if en_ville and issue in ["heros_fuient", "defaite"]:
		var debout := groupes_debout(partie)
		var points := points_des_groupes(partie, debout)
		perdre(partie, points, defense(partie) / maxf(1.0, points))
		return
	var debout := groupes_debout(partie)
	if debout.is_empty():
		_noter(partie, "repousse", {"intercepte": not en_ville})
		partie.raid = {}
	elif en_ville and issue in ["victoire", "monstres_fuient"]:
		partie.rencontre_en_attente = int(debout[0])


## Les survivants repartent : ils redeviennent des groupes qui rôdent.
static func _disperser(partie: Partie) -> void:
	for gid: Variant in partie.raid.get("groupes", []):
		partie.population().groupes[int(gid)].erase("raid")
	partie.raid = {}


static func _noter(partie: Partie, issue: String, details: Dictionary) -> void:
	var h := details.merged({"jour": partie.horloge.jour, "issue": issue, "source": str(partie.raid.get("source", "")),
		"points": int(partie.raid.get("points", 0))})
	partie.raids_historique.append(h)
	partie.bus.annoncer(&"raid_fini", h.duplicate(true))
