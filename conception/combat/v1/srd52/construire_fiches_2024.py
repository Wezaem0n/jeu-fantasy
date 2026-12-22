"""Fil [02] : construit les fiches app des monstres V1 en D&D 2024 a partir de monstres_srd52_v1.json.
Ecrit fiches_monstres_2024.json : pour chaque monstre, les champs de fiche a remplacer (format de export/fiches-app.json)
et la liste des ecarts avec la fiche 2014 de l'app. Les champs non chiffres par D&D (rang, groupe, lien, comportement,
tirage, biomes, capacites) ne sont pas touches. Lancer : python3 construire_fiches_2024.py"""
import json, re
D = "/mnt/project-files/combat/v1/srd52/"
src = json.load(open(D + "monstres_srd52_v1.json"))["monstres"]
app = {x["id"]: x for x in json.load(open("/mnt/project-files/export/fiches-app.json"))["categories"]["monstres"]}
TYPES = {"perforant": "perforant", "tranchant": "tranchant", "contondant": "contondant", "radiant": "radiant", "nécrotique": "necrotique",
         "force": "force", "foudre": "foudre", "tonnerre": "tonnerre", "froid": "froid", "feu": "feu", "acide": "acide", "poison": "poison", "psychique": "psychique"}
def typ(t):
    t = re.sub(r"^(de |d’|d')", "", t.strip()).rstrip("s")
    return TYPES.get(t, t)
def des(d):
    m = re.fullmatch(r"(\d+)d(\d+)(?:([+−-])(\d+))?", d.replace("−", "-"))
    if not m: return None, None
    n, f, s, b = int(m.group(1)), int(m.group(2)), m.group(3), int(m.group(4) or 0)
    b = -b if s == "-" else b
    return n + b, n * f + b
TAILLE = {"TP": 1, "P": 1, "M": 1, "G": 2, "TG": 3, "Gig": 3}   # echelle de l'app : 1 = M ou moins, 2 = G, 3 = TG et plus
def m_cases(x): return round(float(x.replace(",", ".")) / 1.5)

def fiche(b, ancienne):
    f = {}
    sc = dict(ancienne.get("stats_combat", {}))
    sc.update({"ca": b["ca"], "pv_max": b["pv"], "des_de_vie": b["des_de_vie"].replace("−", "-"), "initiative": b.get("initiative", sc.get("initiative", 0))})
    if b["attaques"]: sc["bonus_attaque"] = max(a["bonus"] for a in b["attaques"])
    f["stats_combat"] = sc
    f["caracteristiques"] = {k: v for k, v in b["caracteristiques"].items() if not k.startswith("js_")}
    f["jets_de_sauvegarde"] = {k[3:]: v for k, v in b["caracteristiques"].items() if k.startswith("js_")}
    mv = {"marche": 0, "nage": 0, "vol": 0, "fouissement": 0}
    mv.update(b.get("mouvement", {}))
    f["mouvement"] = mv
    att = []
    for a in b["attaques"]:
        mn, mx = des(a["des"])
        e = {"nom": a["nom"], "min": mn, "max": mx, "portee": a.get("allonge_cases") or (a["portee_cases"][0] if "portee_cases" in a else 1),
             "type_degats": typ(a["type_degats"]), "bonus": a["bonus"], "des": a["des"].replace("−", "-")}
        if "portee_cases" in a:
            e["portee_longue"] = a["portee_cases"][1]
            if "allonge_cases" in a: e["portee_distance"] = a["portee_cases"][0]
        if "plus" in a:
            pm, px = des(a["plus"]["des"]); e["degats_plus"] = {"des": a["plus"]["des"], "min": pm, "max": px, "type_degats": typ(a["plus"]["type_degats"])}
        if "note" in a: e["note"] = a["note"]
        att.append(e)
    f["attaques"] = att
    if b.get("attaques_multiples"): f["attaques_multiples"] = b["attaques_multiples"]
    f["fp"] = b["fp"]; f["xp_donnee"] = b["xp"]; f["bonus_maitrise"] = b["bm"]
    res = {k: 0 for k in TYPES.values()}
    for champ, val in (("resistances", 50), ("vulnerabilites", -100), ("immunites", 100)):
        txt = b.get(champ) or ""
        if champ == "vulnerabilites" and "infligés avec" in txt: f["vulnerabilite_speciale"] = txt; continue
        for part in txt.split(";"):
            for w in [w.strip() for w in part.split(",") if w.strip()]:
                if w[0].islower():
                    t = typ(w)
                    if t in res: res[t] = val
                    else: f.setdefault("resistances_speciales", []).append(f"{champ} : {w}")
                else: f.setdefault("immunites_etats", []).append(w)
    f["resistances"] = res
    sens = dict(ancienne.get("sens", {"odorat": 0, "vision": 12, "vision_nuit": 0}))
    st = b.get("sens", "")
    if (m := re.search(r"Vision dans le noir ([\d,]+) m", st)): sens["vision_nuit"] = m_cases(m.group(1))
    for k, n in (("vision_aveugle", "Vision aveugle"), ("vision_lucide", "Vision lucide"), ("perception_des_vibrations", "Perception des vibrations")):
        if (m := re.search(rf"{n} ([\d,]+) m", st)): sens[k] = m_cases(m.group(1))
    if (m := re.search(r"Perception passive (\d+)", st)): sens["perception_passive"] = int(m.group(1))
    f["sens"] = sens
    if b.get("taille_srd"): f["taille"] = TAILLE[b["taille_srd"]]
    if b.get("competences"): f["competences"] = b["competences"]
    return f

def ecarts(nv, anc):
    out = []
    sa, sn = anc.get("stats_combat", {}), nv["stats_combat"]
    for k in ("ca", "pv_max", "bonus_attaque", "initiative"):
        if sa.get(k) != sn.get(k): out.append(f"{k} {sa.get(k)} → {sn.get(k)}")
    if str(anc.get("fp")) != nv["fp"]: out.append(f"FP {anc.get('fp')} → {nv['fp']}")
    if anc.get("xp_donnee") != nv["xp_donnee"]: out.append(f"XP {anc.get('xp_donnee')} → {nv['xp_donnee']}")
    an = {a["nom"]: a for a in anc.get("attaques", [])}
    for a in nv["attaques"]:
        o = an.get(a["nom"])
        if not o: out.append(f"attaque nouvelle ou renommée : {a['nom']} ({a['des']} {a['type_degats']})")
        elif (o.get("min"), o.get("max")) != (a["min"], a["max"]): out.append(f"{a['nom']} {o.get('min')}-{o.get('max')} → {a['min']}-{a['max']}")
    for n in an:
        if n not in {a["nom"] for a in nv["attaques"]}: out.append(f"attaque disparue ou renommée : {n}")
    for k in ("marche", "vol", "nage", "fouissement"):
        if anc.get("mouvement", {}).get(k, 0) != nv["mouvement"].get(k, 0): out.append(f"{k} {anc.get('mouvement', {}).get(k, 0)} → {nv['mouvement'].get(k, 0)} cases")
    ra, rn = anc.get("resistances", {}), nv["resistances"]
    for k in rn:
        if ra.get(k, 0) != rn[k]: out.append(f"résistance {k} {ra.get(k, 0)} → {rn[k]}")
    if anc.get("taille") != nv.get("taille", anc.get("taille")): out.append(f"taille {anc.get('taille')} → {nv['taille']}")
    return out

GARDEES = {"monstres-chef-de-bande-gobelin-leger": "Proposé : fiche propre au jeu (chef allégé du donjon J1), gardée. Le Chef gobelin 2024 (FP 1, CA 17, 21 PV, "
             "2 attaques) ferait tomber le guerrier seul de J1 de 83 % à 47 % de victoires. Seul ajout 2024 : +1d4 avec Avantage."}
PRINCIPAL = {"monstres-pnj-combattants-garde-bandit-chef-bandit-chevalier-": "Vétéran", "monstres-pnj-discrets-eclaireur-espion-assassin": "Espion",
             "monstres-pnj-religieux-cultiste-fanatique-acolyte-pretre-dru": "Prêtre"}
res, n_ecarts = [], 0
for x in src:
    if x.get("absent_srd52"):
        res.append({"id": x["id"], "nom": x["nom_app"], "absent_srd52": True, "plus_proche": x["plus_proche"], "statut": x["statut"]}); continue
    anc = app[x["id"]]["fiche"]
    if x["id"] in GARDEES:
        res.append({"id": x["id"], "nom": x["nom_app"], "fiche_propre_au_jeu": True, "statut": GARDEES[x["id"]], "reference_srd52": x["blocs"][0]["nom_srd52"]}); continue
    # bloc principal : celui qui correspond a la fiche 2014 de l'app (regroupements), sinon le premier
    b0 = next((b for b in x["blocs"] if b["nom_srd52"] == PRINCIPAL.get(x["id"])), x["blocs"][0])
    nv = fiche(b0, anc)
    e = {"id": x["id"], "nom": x["nom_app"], "source": f"SRD 5.2.1 FR, bloc « {b0['nom_srd52']} »", "statut": "Validé (tout en 2024, 14 déc.) ; chiffres du SRD tels quels",
         "fiche": nv, "ecarts_avec_2014": ecarts(nv, anc)}
    if len(x["blocs"]) > 1:
        e["variantes"] = [{"nom_srd52": b["nom_srd52"], "fiche": fiche(b, anc)} for b in x["blocs"] if b is not b0]
    n_ecarts += len(e["ecarts_avec_2014"])
    res.append(e)
json.dump({"fil": "[02] Combat", "date": "2026-12-14", "note": "resistances : 50 = résistance, 100 = immunité, -100 = vulnérabilité (convention de l'app). portee en cases de 1,5 m ; "
           "pour une attaque « corps à corps ou à distance », portee = allonge et portee_distance = portée normale. Les champs absents de l'ancienne fiche (jets_de_sauvegarde, "
           "bonus_maitrise, bonus, des, degats_plus, attaques_multiples, immunites_etats, sens détaillés) sont des ajouts.", "monstres": res},
          open(D + "fiches_monstres_2024.json", "w"), ensure_ascii=False, indent=1)
print(len(res), "fiches ;", sum(1 for r in res if "fiche" in r), "refaites ;", sum(1 for r in res if r.get("fiche_propre_au_jeu")), "gardée ;", n_ecarts, "écarts avec 2014")
