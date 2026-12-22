"""Fil [02] : profils d'IA des 84 monstres V1 (6 biomes V1). Proposé / Provisoire, rien n'est Validé.
Sources : export/fiches-app.json (comportement, Intelligence, attaques, biomes), temps-actions/agressivite_monstres.json ([01]),
doc [02] Moteur de combat 2.7 (7 profils, finesse par Intelligence, moral) et 2.8 (fuite, poursuite, Mort rare, vainqueurs).
Lancer : python3 profils_ia_v1.py  ->  profils_ia_v1.json"""
import json, collections

F = "/mnt/project-files/"
app = json.load(open(F + "export/fiches-app.json"))
AGR = json.load(open(F + "temps-actions/agressivite_monstres.json"))
BIOMES_V1 = [b["nom"] for b in app["categories"]["biomes"] if b["tri"] == "v1"]
MONSTRES = [m for m in app["categories"]["monstres"] if m["tri"] == "v1"]

# --- Regles generales (une table par champ, pour que [06] puisse recalculer un monstre ajoute plus tard) ---
PROFILS = {
    "agressif":    dict(approche="fonce_au_contact", cibles=["peut_faire_tomber", "plus_proche"], moral="normal", poursuite_rounds=2),
    "territorial": dict(approche="defend_sa_zone", cibles=["entre_dans_la_zone", "plus_proche"], moral="avantage_dans_repaire", poursuite_rounds=0,
                        rayon_zone_cases=10, avertit_d_abord=True),
    "embuscade":   dict(approche="cache_frappe_se_retire", cibles=["isolee", "plus_fragile"], moral="normal", poursuite_rounds=99),
    "passif":      dict(approche="s_eloigne_se_bat_accule", cibles=["bloque_la_fuite"], moral="desavantage", poursuite_rounds=0),
    "meute":       dict(approche="encercle_allie_au_contact", cibles=["cible_de_la_meute", "isolee"], moral="normal_tant_que_la_meute_tient", poursuite_rounds=99),
    "fuyard":      dict(approche="harcele_a_distance", cibles=["plus_fragile"], moral="desavantage_fuit_tot", poursuite_rounds=0),
    "prudent":     dict(approche="garde_la_distance_a_couvert", cibles=["mieux_touchee"], moral="normal", poursuite_rounds=0),
}
FINESSE = [(3, "bete", "Cible visible la plus proche ou la plus blessée ; ignore abris et risque."),
           (7, "tactique", "Note les coups, évite les attaques d'opportunité, profite des abris."),
           (99, "fine", "Vise lanceurs et soigneurs (+25 %), s'écarte des zones, protège son chef, se replie blessé.")]
ENGAGEMENT = {  # agressivite de [01] -> qui commence le combat quand les deux camps se voient sur la carte
    0: "n_attaque_jamais_en_premier", 25: "attaque_si_on_entre_dans_sa_zone_ou_s_il_surprend",
    50: "attaque_si_estimation_favorable", 100: "attaque_toujours"}
SANS_ESPRIT = {"squelette", "zombie", "armure-animee", "brindilles-malfaisantes-blights"}   # immunises au moral (doc 2.7)
LAISSE = {"cheval-de-selle-de-trait-de-guerre"}
NE_SE_REND_PAS = {"mort_vivant", "fielon", "artificiel", "plante"}
# Mort rare, decision d'Alexandre du 14 dec. (D-1214-ACHEVER, option A) : un heros a terre ne meurt pas et les monstres ordinaires
# ne le frappent pas. Seuls ces 6 grands monstres malveillants de FP 13+ l'achevent.
ACHEVER = {"liche": "malveillant", "demi-liche": "malveillant", "dracoliche": "malveillant", "vampire": "se_nourrit",
           "chevalier-de-la-mort": "malveillant", "rakshasa": "malveillant"}
# Les goules (goule, bleme) ne l'achevent pas : elles emportent le corps au repaire (quete « Sauvetage » de 3 jours, [04]).
EMPORTE_LE_CORPS = {"goule": "se_nourrit (garde-manger)", "bleme-ghast": "se_nourrit (garde-manger)"}
# Qui protege qui (allies naturels, D&D) ; s'ajoute a la regle generale « finesse fine protege son chef ».
PROTEGE = {
    "gobelin": ["chef-de-bande-gobelin-leger", "gobelours"],
    "worg": ["gobelin", "hobgobelin", "chef-de-bande-gobelin-leger"],
    "hobgobelin": ["tireurs_du_groupe"],
    "kobold": ["tireurs_du_groupe"],
    "squelette": ["liche", "demi-liche", "chevalier-de-la-mort", "seigneur-momie", "pnj-religieux-cultiste-fanatique-acolyte-pretre-dru"],
    "zombie": ["liche", "chevalier-de-la-mort", "seigneur-momie", "pnj-religieux-cultiste-fanatique-acolyte-pretre-dru"],
    "armure-animee": ["pnj-mages-mage-archimage", "liche"],
    "arbre-eveille": ["dryade", "sylvanien-treant"],
    "sylvanien-treant": ["dryade", "licorne", "esprit-follet-sprite", "lutin-pixie"],
    "chien-esquiveur": ["licorne", "dryade"],
    "loup": ["loup-garou"],
    "ettercap": ["araignee-geante"],
    "pnj-combattants-garde-bandit-chef-bandit-chevalier-": ["pnj-mages-mage-archimage", "pnj-religieux-cultiste-fanatique-acolyte-pretre-dru", "pnj-civils-noble-roturier"],
    "orc": ["chef_du_groupe"], "gnoll": ["chef_du_groupe"],
    "ombre": ["seigneur-momie", "liche"], "goule": ["bleme-ghast"],
}
# Pouvoirs forts (etape 2 de l'arbre Beehave) quand la fiche ne les porte pas encore. D&D, de memoire, Provisoire.
POUVOIRS = {
    "dragon-rouge": ["Souffle de feu (cône, recharge 5-6)"], "dragon-vert": ["Souffle empoisonné (cône, recharge 5-6)"],
    "dragon-d-or": ["Souffle de feu ou d'affaiblissement (recharge 5-6)"], "dragon-d-argent": ["Souffle de froid ou paralysant (recharge 5-6)"],
    "dragon-de-cuivre": ["Souffle d'acide ou ralentissant (recharge 5-6)"], "dragon-d-airain": ["Souffle de feu ou soporifique (recharge 5-6)"],
    "dracoliche": ["Souffle (recharge 5-6)"], "chimere": ["Souffle de feu (cône 3 cases, recharge 5-6)"],
    "ankheg": ["Jet d'acide (ligne 6 cases, recharge 6)"], "banshee": ["Gémissement (1 fois)", "Visage horrifiant"],
    "liche": ["Sorts (Boule de feu, Doigt de mort)", "Actions légendaires"], "demi-liche": ["Hurlement", "Siphon de vie"],
    "vampire": ["Charme", "Morsure (se soigne)"], "guenaude-verte": ["Illusions", "Invisibilité"], "harpie": ["Chant envoûtant (charme, zone)"],
    "fantome": ["Visage horrifiant", "Possession"], "seigneur-momie": ["Regard terrifiant", "Sorts"], "chevalier-de-la-mort": ["Orbe de feu infernal (1 fois)"],
    "rakshasa": ["Sorts"], "pnj-mages-mage-archimage": ["Boule de feu", "Contresort"], "pnj-religieux-cultiste-fanatique-acolyte-pretre-dru": ["Sorts de soin et Flamme sacrée"],
    "dryade": ["Charme"], "esprit-follet-sprite": ["Flèche du sommeil"], "lutin-pixie": ["Sorts (Sommeil, Confusion)"], "satyre": ["Flûte (charme, sommeil, effroi)"],
    "androsphinx": ["Rugissement"], "ver-pourpre": ["Avaler"], "bulette": ["Saut mortel (zone)"], "spectre": ["Absorption de vie (PV max)"],
    "necrophage-wight": ["Absorption de vie"], "gnoll": ["Déchaînement (attaque bonus quand il fait tomber)"], "loup-garou": ["Lycanthropie (morsure)"],
    "geant-des-tempetes": ["Éclair"], "qilin-ki-rin": ["Soins et téléportation"], "licorne": ["Soins et téléportation"], "cocatrix": ["Morsure pétrifiante"],
    "araignee-geante": ["Toile (recharge 5-6, dans la fiche)"], "ettercap": ["Toile"], "sylvanien-treant": ["Animer les arbres"],
}

def finesse(i):
    return next(n for s, n, _ in FINESSE if i <= s)

def role(m):
    att = m["fiche"].get("attaques", [])
    dist = [a for a in att if a.get("portee", 1) >= 4 and a["nom"] != "Souffle"]
    if m["slug"] in POUVOIRS and any(k in " ".join(POUVOIRS[m["slug"]]) for k in ("Sorts", "Boule de feu", "Charme")):
        return "lanceur"
    if dist and not [a for a in att if a.get("portee", 1) <= 3 and a not in dist]:
        return "tireur"
    return "polyvalent" if dist else "melee"

def apres_victoire(m, intel):
    t = m["fiche"].get("type_creature")
    if t == "celeste" or m["slug"] in LAISSE: return "part_sans_rien_emporter"   # remarque de [04], 10 dec.
    if m["slug"] in SANS_ESPRIT or (t == "mort_vivant" and intel < 10): return "emporte_un_mort_laisse_les_autres"
    if t == "humanoide" and intel >= 6: return "pille_or_et_un_objet_ou_prisonniers_si_faction"
    if intel >= 6 and t in ("geant", "dragon", "fielon", "mort_vivant", "fee", "monstruosite"): return "pille_or_et_un_objet"
    return "emporte_un_mort_laisse_les_autres"

out, par_biome = [], collections.defaultdict(list)
for m in MONSTRES:
    f = m["fiche"]; m["slug"] = m["id"][len("monstres-"):]
    intel = f["caracteristiques"]["intelligence"]
    comp = f.get("comportement") or "agressif"
    agr = AGR.get(m["id"])
    agr_note = None
    if agr is None:
        agr, agr_note = 50, "absent de agressivite_monstres.json de [01] : 50 par défaut (comme le gobelin)"
    fin = finesse(intel)
    t = f.get("type_creature")
    p = PROFILS[comp]
    moral = dict(base=p["moral"], immunise=m["slug"] in SANS_ESPRIT,
                 se_rend=intel >= 6 and t not in NE_SE_REND_PAS and m["slug"] not in SANS_ESPRIT,
                 repli_individuel_sous_25pc=fin == "fine" or comp in ("fuyard", "passif", "prudent"))
    if agr >= 100 and not moral["immunise"]: moral["bonus_agressivite"] = "avantage"
    if agr == 0 and not moral["immunise"]: moral["bonus_agressivite"] = "desavantage"
    cibles = list(p["cibles"])
    if fin == "fine": cibles = ["lanceur_ou_soigneur (+25 %)"] + cibles
    prot = list(PROTEGE.get(m["slug"], []))
    if fin == "fine" and f.get("groupe", {}).get("max", 1) > 1 and "chef_du_groupe" not in prot: prot.append("chef_du_groupe")
    biomes = [b for b in m.get("biomes", []) if b in BIOMES_V1]
    e = {"id": m["id"], "nom": m["nom"], "biomes_v1": biomes, "fp": f.get("fp"), "rang": f.get("rang"),
         "profil": comp, "finesse": fin, "intelligence": intel, "role": role(m), "agressivite_01": agr,
         "engagement": ENGAGEMENT[min(ENGAGEMENT, key=lambda k: abs(k - agr))],
         "cibles": cibles, "protege": prot, "a_terre": "achever" if m["slug"] in ACHEVER else "emporter" if m["slug"] in EMPORTE_LE_CORPS else "ignore",
         "poursuite_rounds": p["poursuite_rounds"], "moral": moral, "apres_victoire": apres_victoire(m, intel),
         "pouvoirs_forts": POUVOIRS.get(m["slug"], [])}
    if m["slug"] in ACHEVER: e["a_terre_raison"] = ACHEVER[m["slug"]]
    if m["slug"] in EMPORTE_LE_CORPS:
        e["a_terre_raison"] = EMPORTE_LE_CORPS[m["slug"]]
        e["apres_victoire"] = "emporte_un_corps_suite_04"
    if agr_note: e["note"] = agr_note
    if not biomes: e["hors_biome_v1"] = "rencontré en ville, donjon, évènement ou autre biome (patch)"
    out.append(e)
    for b in biomes: par_biome[b].append(m["id"])

doc = {
    "fil": "[02] Combat", "statut": "Proposé (profils et finesse, doc 2.7) ; Validé (seuls 6 grands monstres FP 13+ achèvent, les goules emportent, 14 déc.) ; Provisoire (engagement, protège, pouvoirs)",
    "sources": ["export/fiches-app.json", "temps-actions/agressivite_monstres.json ([01])", "doc [02] 2.7 et 2.8"],
    "regles": {
        "profils": PROFILS,
        "finesse_par_intelligence": [{"intelligence_max": s, "finesse": n, "effet": t} for s, n, t in FINESSE],
        "engagement_par_agressivite": ENGAGEMENT,
        "moral": "Sagesse DD 10 du groupe (meilleur modificateur) au 1er mort, à la moitié hors de combat, à la chute du chef, et seul sous 25 % PV. "
                 "base = avantage/désavantage du profil ; bonus_agressivite s'y ajoute (avantage et désavantage s'annulent, D&D).",
        "emporte": "Un héros emporté va au repaire de la zone le plus proche, à 1 jour de marche au plus (sinon le plus proche) ; délai 3 jours ; textes : narration/textes/sauvetage_textes.json ([04]).",
        "poursuite": "poursuite_rounds : 0 laisse partir, 2 poursuit 2 rounds, 99 poursuit jusqu'au bord du plan. Un héros qui porte un allié est la cible prioritaire.",
        "a_terre": "Mort rare (Validé, décision d'Alexandre du 14 déc.) : un héros à terre ne meurt pas ; 'ignore' (cas général) ne le frappe jamais ; 'achever' (6 grands monstres FP 13+) le frappe dès qu'il n'a pas mieux à faire (coup sans risque) ; "
                  "'emporter' (goules) ne le frappe pas, le ramasse à la fin du combat et l'emporte au repaire (quête Sauvetage, 3 jours). La fuite reste possible.",
        "protege": "Un protecteur reste à 1 case du protégé si possible et prend pour cible qui l'attaque. 'chef_du_groupe' = le monstre de plus haut rang du groupe ; "
                   "'tireurs_du_groupe' = tient la ligne devant les tireurs.",
        "role": "tireur : tire tant qu'il n'est pas au contact ; lanceur : pouvoir fort d'abord ; polyvalent : tire tant qu'il n'est pas au contact (doc 2.7), frappe au contact ; melee : va au contact.",
    },
    "par_biome": dict(par_biome), "monstres": out,
}
json.dump(doc, open(F + "combat/v1/profils_ia_v1.json", "w"), ensure_ascii=False, indent=1)
c = collections.Counter(e["profil"] for e in out)
print(len(out), "monstres ;", dict(c), "; achever :", sum(e["a_terre"] == "achever" for e in out),
      "; hors biome V1 :", sum("hors_biome_v1" in e for e in out), "; par biome :", {b: len(v) for b, v in par_biome.items()})
