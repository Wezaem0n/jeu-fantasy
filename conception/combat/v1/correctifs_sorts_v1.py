"""Fil [02] : correctifs automatiques des fiches Sort triees V1 (export de l'app), Provisoire.
Ajoute forme_zone, duree_type, categorie_combat ; prefixe etat_inflige par etats- ; liste les sorts qui demandent une recette.
Lancer : python3 correctifs_sorts_v1.py -> correctifs_sorts_v1.json"""
import json, csv, collections
EXPORT = "/mnt/project-files/export/fiches-app.json"; CSV = "/mnt/project-files/combat/classement_actions.csv"
fiches = json.load(open(EXPORT))["categories"]["sorts"]
cls = {r["nom"]: r for r in csv.DictReader(open(CSV)) if r["type"] == "sort"}
# sorts tries V1 hors des 4 classes a sorts V1 (druide, barde, paladin) : classes a la main
def M(cat, br, fz="", dj=""): return {"categorie": cat, "briques": br, "forme_zone": fz, "duree_jeu": dj, "hors_classes_v1": True}
cls.update({"Druidisme": M("CARTE", "carte"), "Production de flamme": M("RECETTE", "degats + modificateur", "", "10 min à 1 h : fin de l'action"),
  "Gourdin magique": M("RECETTE", "modificateur", "", "1 minute (10 rounds)"), "Moquerie cruelle": M("RECETTE", "degats + modificateur", "", "instantané"),
  "Faveur divine": M("RECETTE", "declencheur + degats", "", "1 minute (10 rounds)"), "Enchevêtrement": M("RECETTE", "zone + etat", "cube", "1 minute (10 rounds)"),
  "Lueurs féeriques": M("RECETTE", "zone + modificateur", "cube", "1 minute (10 rounds)"), "Héroïsme": M("RECETTE", "modificateur + soin", "", "1 minute (10 rounds)"),
  "Appel de destrier": M("CARTE", "invocation", "", "jusqu'à dissipation"), "Lame de feu": M("RECETTE", "degats", "", "10 min à 1 h : fin de l'action"),
  "Chauffer le métal": M("RECETTE", "degats + modificateur", "", "1 minute (10 rounds)"), "Rayon de lune": M("RECETTE", "zone + degats", "cylindre", "1 minute (10 rounds)"),
  "Appel de la foudre": M("RECETTE", "zone + degats", "cylindre", "10 min à 1 h : fin de l'action"), "Coercition": M("RECETTE", "etat + deplacement", "", "1 minute (10 rounds)"),
  "Insecte géant": M("RECETTE", "invocation", "", "10 min à 1 h : fin de l'action"), "Aura anti-vie": M("RECETTE", "zone", "aura", "10 min à 1 h : fin de l'action"),
  "Éveil": M("CARTE", "carte"), "Réincarnation": M("CARTE", "carte (resurrection : lien avec la religion de [03]/[04])")})
DUREE = {"instantané": "instantane", "1 round(s)": "rounds", "1 minute (10 rounds)": "rounds", "10 min à 1 h : fin de l'action": "fin_action",
         "8 h : jusqu'au crépuscule": "crepuscule", "jusqu'à la même action le lendemain": "lendemain", "jusqu'à dissipation": "dissipation"}
etats = {e["id"] for e in json.load(open(EXPORT))["categories"]["etats"]}
out, manque, cnt = [], [], collections.Counter()
for f in fiches:
    if f.get("tri") != "v1": continue
    d = f["fiche"]; r = cls.get(d["nom"]); patch = {}
    if r is None: manque.append(d["nom"]); continue
    cat = {"FICHE": "fiche", "RECETTE": "recette", "CARTE": "carte", "REPORTE": "reporte"}[r["categorie"]]
    patch["categorie_combat"] = cat; cnt[cat] += 1
    if r["forme_zone"] and not d.get("forme_zone"): patch["forme_zone"] = r["forme_zone"]
    dt = DUREE.get(r["duree_jeu"])
    if dt and not d.get("duree_type"): patch["duree_type"] = dt
    e = d.get("etat_inflige") or ""
    if e and not e.startswith("etats-"):
        cand = "etats-" + e.replace("_", "-")
        patch["etat_inflige"] = cand if cand in etats else cand + " (a creer ou a corriger)"
    if cat == "recette": patch["effets"] = "A_ECRIRE : briques " + r["briques"]
    if r.get("hors_classes_v1"): patch["note_combat"] = "Sort trie V1 mais d'une classe hors V1 (druide, barde ou paladin) : utile aux PNJ et monstres, classe a la main."
    out.append({"type": "sort", "from": f["id"], "nom": d["nom"], "niveau": d["niveau"], "data": patch})
res = {"fil": "[02] Combat", "statut": "Provisoire", "note": "Correctifs a fusionner champ par champ ; effets 'A_ECRIRE' = recette a rediger (fichiers recettes_v1_*.json).",
       "compte": dict(cnt), "sorts_v1_absents_du_classement": manque, "correctifs": out}
json.dump(res, open("/mnt/project-files/combat/v1/correctifs_sorts_v1.json", "w"), ensure_ascii=False, indent=1)
print(dict(cnt), "absents du classement :", len(manque), manque[:15])
print("etats a creer :", sorted({c["data"]["etat_inflige"] for c in out if "a creer" in c["data"].get("etat_inflige", "")}))
