"""Fil [02] Combat : simulation tactique simplifiee (verification des taches 2.7, 2.8, 2.10). Provisoire.

Moteur reduit mais fidele aux regles du doc "[02] Moteur de combat" :
  - plan de 30 x 30 cases carrees, diagonales 1-2-1, depart a 12 cases ;
  - formule de reussite en % bornee 1-99 %, critique = 5 % des coups qui touchent, avantage / desavantage ;
  - degats minimum selon la qualite (arme ordinaire des heros : moitie du max - 1) ;
  - attaque d'opportunite, tir au contact avec desavantage, initiative 1d20 + Dex (monstres identiques groupes) ;
  - heros a 0 PV : jets contre la mort a 55 %, stabilises par un soin ;
  - IA : profils agressif, meute (Tactique de meute), tireur ; moral (Sagesse DD 10 au 1er mort, a la moitie, au chef) ;
  - quelques pouvoirs ecrits en briques : Second souffle, Fougue, Projectile magique, Mains brulantes, Sommeil (2024),
    Bouclier, Mot de guerison, Attaque sournoise, Avantage martial, Tenacite du zombie, Morsure qui renverse, Toile.
Monstres : chiffres des fiches de l'app (stats_combat, attaques). Heros : niveau D&D 1 ou 2 (niveaux de jeu 1-5 et 6-10).
Jauge de Puissance : regle Proposee de Regles du jeu (seuil difficile par heros ; XP x multiplicateur plafonne a 2).
Lancer : python3 sim_combat.py   (aucune dependance ; resultats reproductibles, graine fixe)
"""
import random, math, statistics, json, os
# 15 dec. : Int des fiches 2024 (reveiller un dormeur si Int > 5) et repli individuel sous 25 % des profils IA (profils_ia_v1)
def _charger(chemin):
    try: return json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), chemin)))
    except Exception: return None
_f = _charger("v1/srd52/fiches_monstres_2024.json"); _p = _charger("v1/profils_ia_v1.json")
INT_2024 = {m["id"]: m["fiche"].get("caracteristiques", {}).get("intelligence", 3) for m in (_f or {}).get("monstres", []) if m.get("fiche")}
REPLI = {m["id"] for m in (_p or {}).get("monstres", []) if m.get("finesse") == "fine" or m.get("comportement") in ("fuyard", "passif", "prudent")}
ABRI = True
def _id(nom): return "monstres-" + nom.replace("_", "-")

N_PARTIES = 400
MORT = "dnd"   # "dnd" (jets contre la mort, regle des resultats de decembre) ou "rare" (regle Mort rare, Provisoire 7 dec.)
TAILLE = 30

# ---------- outils ----------
def dist(a, b):
    dx, dy = abs(a[0] - b[0]), abs(a[1] - b[1])
    return max(dx, dy) + min(dx, dy) // 2

def chance(bonus, defense, av=0):
    p = min(0.99, max(0.01, (21 - (defense - bonus)) / 20))
    if av > 0: p = 1 - (1 - p) ** 2
    if av < 0: p = p * p
    return min(0.99, max(0.01, p))

def des(rng, n, f):
    return sum(rng.randint(1, f) for _ in range(n))

# ---------- unites ----------
class U:
    def __init__(s, nom, camp, pv, ca, att, dmg, vit, dex, **kw):
        s.nom, s.camp, s.pvmax, s.pv, s.ca, s.att, s.dmg, s.vit, s.dex = nom, camp, pv, pv, ca, att, dmg, vit, dex
        s.pvbase = pv   # PV max de la fiche (seuil des degats massifs, meme si une absorption de vie baisse pvmax)
        s.portee = kw.get("portee", 1)          # attaque de base
        s.tir = kw.get("tir")                   # (att, dmg, portee) attaque a distance facultative
        s.profil = kw.get("profil", "agressif")
        s.sag = kw.get("sag", 0)
        s.sans_peur = kw.get("sans_peur", False)
        s.heros = camp == "H"
        s.kw = kw
        s.pos = (0, 0); s.reaction = True; s.etat = set(); s.mort = False
        s.js, s.je = 0, 0; s.stable = False
        s.mana = kw.get("mana", 0); s.charges = dict(kw.get("charges", {}))
        s.endormi = 0

    @property
    def debout(s):
        return not s.mort and s.pv > 0 and s.endormi == 0 and "fui" not in s.etat and "petrifie" not in s.etat and "charme_harpie" not in s.etat

    @property
    def actif(s):
        return not s.mort and s.pv > 0 and "fui" not in s.etat and "petrifie" not in s.etat


def lancer_degats(rng, dmg, crit=False, qualite=True):
    n, f, b = dmg
    total = des(rng, n * (2 if crit else 1), f) + b
    if qualite:  # minimum ordinaire = moitie du max - 1 (sur les des de l'arme)
        total = max(total, (n * f) // 2 - 1 + b)
    return max(1, total)


class Combat:
    def __init__(s, heros, monstres, rng, depart=12):
        s.rng, s.u = rng, heros + monstres
        s.rounds = 0
        for i, h in enumerate(heros): h.pos = (TAILLE // 2 - len(heros) // 2 + i, 3)
        cols = TAILLE // 2 - len(monstres) // 2
        for i, m in enumerate(monstres): m.pos = (cols + i, 3 + depart + (i % 2))
        s.groupe_init = len(monstres)
        s.moral_teste = set()

    def abri(s, a, c):
        (x0, y0), (x1, y1) = a.pos, c.pos; n = max(abs(x1 - x0), abs(y1 - y0))
        if n <= 1: return False
        cases = {(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)) for i in range(1, n)}
        return any(v is not a and v is not c and not v.mort and v.pv > 0 and "fui" not in v.etat and v.pos in cases for v in s.u)

    def ennemis(s, u): return [v for v in s.u if v.camp != u.camp and v.actif]
    def allies(s, u): return [v for v in s.u if v.camp == u.camp and v.actif and v is not u]
    def occupe(s, p): return any(v.pos == p and v.actif for v in s.u)

    # ----- attaque -----
    def attaquer(s, a, c, att, dmg, portee, av=0):
        rng = s.rng
        if a.heros and portee == 1 and a.charges.get("str_perdue"):   # 2024 : le modificateur de Force suit la valeur drainee (15 dec.)
            f0 = a.kw.get("forc", 0); delta = (10 + 2 * f0 - a.charges["str_perdue"] - 10) // 2 - f0
            att += delta; dmg = (dmg[0], dmg[1], dmg[2] + delta)
        if portee > 1 and any(dist(e.pos, a.pos) <= 1 and e.debout for e in s.ennemis(a)): av -= 1
        if a.kw.get("meute") and any(dist(x.pos, c.pos) <= 1 for x in s.allies(a) if x.debout): av += 1
        if "a_terre" in c.etat: av += 1 if portee == 1 else -1
        if "expose" in c.etat: av += 1; c.etat.discard("expose")          # 2024 : worg, la prochaine attaque contre la cible a l'Avantage
        if a.kw.get("fureur_peril") and a.pv <= a.pvmax // 2: av += 1      # 2024 : sanglier En peril
        if "a_terre" in a.etat: av -= 1
        if "entrave" in c.etat or "petrif1" in c.etat: av += 1
        if c.endormi or (c.heros and c.pv <= 0) or "paralyse" in c.etat: av += 1
        if a.kw.get("ruse") and portee > 1 and rng.random() < 0.5: av += 1      # Ruse : se cacher en action bonus (Provisoire : reussit 1 fois sur 2)
        if a.kw.get("sournois") and (av > 0 or any(dist(x.pos, c.pos) <= 1 for x in s.allies(a) if x.debout)): sour = True
        else: sour = False
        av = (av > 0) - (av < 0)
        a_avantage = av > 0
        ca = c.ca
        if portee > 1 and ABRI and s.abri(a, c): ca += 2          # 2024 : demi-couvert si une creature est sur la ligne de tir (15 dec.)
        p = chance(att, ca, av)
        touche = rng.random() < p
        # Bouclier : seulement si l'attaque touche et que +5 la ferait rater
        if touche and c.kw.get("bouclier") and c.reaction and c.mana >= 2 and c.debout:
            if rng.random() >= chance(att, ca + 5, av) / p:
                c.mana -= 2; c.reaction = False; return
        if touche and portee == 1 and c.kw.get("parade") and c.reaction and c.debout and not c.heros:
            if rng.random() >= chance(att, ca + c.kw["parade"], av) / p:
                c.reaction = False; return
        if not touche: return
        crit = rng.random() < 0.05 or ((c.endormi or "paralyse" in c.etat or (c.heros and c.pv <= 0)) and portee == 1)
        d = lancer_degats(rng, dmg, crit, qualite=a.heros)
        if sour and a.charges.get("sournoise_tour", 0) == 0:
            d += des(rng, a.kw["sournois"] * (2 if crit else 1), 6); a.charges["sournoise_tour"] = 1
        if a.kw.get("avantage_martial") and a.charges.get("am_tour", 0) == 0 and any(dist(x.pos, c.pos) <= 1 for x in s.allies(a) if x.debout):
            d += des(rng, 2, 6); a.charges["am_tour"] = 1
        magique = a.kw.get("role") == "mage" or a.nom == "Occultiste" or not a.heros
        if not magique and c.kw.get("immun_ordinaire"): d = 0
        elif not magique and c.kw.get("resist_ordinaire"): d //= 2
        if a.kw.get("charge") and a.charges.get("elan") and portee == 1 and a.charges.get("charge_tour", 0) == 0:
            nd, fa, ddc = a.kw["charge"]; a.charges["charge_tour"] = 1
            if nd: d += des(rng, nd, fa)
            if ddc == "auto" or (ddc and rng.random() >= chance(c.kw.get("forc", 0), ddc)): c.etat.add("a_terre")
        if a.kw.get("drain_force") and c.heros:
            c.charges["str_perdue"] = c.charges.get("str_perdue", 0) + des(rng, 1, 4)
            if c.charges["str_perdue"] >= 10 + 2 * c.kw.get("forc", 0):
                if MORT == "rare": c.pv = 0; c.stable = True; return     # Mort rare (Provisoire 14 dec.) : Force 0 = a terre et stable, pas mort
                c.mort = True; c.pv = 0; return
        if a.kw.get("petrifiant") and c.heros and "petrif1" not in c.etat and rng.random() >= chance(c.kw.get("con", 0), 11):
            c.etat.add("petrif1")
        arme = a.charges.get("arme"); dp = 0      # degats « plus » (2024) ; en Mort rare, second instant de degats comme le poison
        if a.kw.get("plus") and portee == 1 and arme != "griffe": dp += des(rng, a.kw["plus"][0] * (2 if crit else 1), a.kw["plus"][1])
        if a.kw.get("plus_tir") and portee > 1: dp += des(rng, a.kw["plus_tir"][0] * (2 if crit else 1), a.kw["plus_tir"][1])
        if a.kw.get("plus_si_av") and a_avantage: dp += des(rng, a.kw["plus_si_av"][0] * (2 if crit else 1), a.kw["plus_si_av"][1])
        if MORT != "rare" or not c.heros: d += dp; dp = 0
        if a.charges.get("marque_active"):   # Marque du chasseur / Malefice : +1d6 a chaque coup qui touche
            d += des(rng, 2 if crit else 1, 6)
        pd = 0
        if a.kw.get("poison") and portee == 1:
            pd = des(rng, 2, 8)
            if rng.random() < chance(c.kw.get("con", 0), 11): pd //= 2
            if MORT != "rare": d += pd; pd = 0
        pv_avant = c.pv
        s.blesser(c, d, crit, source=a)
        # Mort rare : le poison est un second instant de degats ; il ne compte pas si le coup a deja fait tomber le heros
        if pd and c.actif: s.blesser(c, pd, source=a)
        if dp and c.actif: s.blesser(c, dp, source=a)
        if a.kw.get("absorption") and a.charges.get("absorb_tour", 0) == 0 and c.heros and portee == 1:
            a.charges["absorb_tour"] = 1
            if rng.random() >= chance(c.kw.get("con", 0), a.kw["absorption"]):
                c.pvmax = max(0, c.pvmax - d); c.pv = min(c.pv, c.pvmax)
                if c.pvmax == 0:
                    if MORT == "rare": c.pvmax = 1; c.pv = 0; c.stable = True   # Mort rare (Provisoire 14 dec.) : a terre et stable, PV max rendus au repos long
                    else: c.mort = True
        if a.kw.get("dechainement") == "2024":   # 2024 : 1/jour, apres des degats a une creature deja En peril ; demi-Vitesse puis une Saignee
            if c.heros and pv_avant <= c.pvmax // 2 and not a.charges.get("dech_jour"):
                a.charges["dech_jour"] = 1
                autres = [e for e in s.ennemis(a) if e.debout]
                if autres:
                    e = c if c.debout else s.cible_proche(a, autres); v0 = a.vit; a.vit = v0 // 2; s.bouger(a, e.pos); a.vit = v0
                    if a.debout and dist(a.pos, e.pos) <= 1: s.attaquer(a, e, a.att, a.dmg, 1)
        elif a.kw.get("dechainement") and c.heros and c.pv <= 0 and not c.mort and a.charges.get("dech_tour", 0) == 0:
            a.charges["dech_tour"] = 1
            autres = [e for e in s.ennemis(a) if e.debout]
            if autres:
                e = s.cible_proche(a, autres); v0 = a.vit; a.vit = v0 // 2; s.bouger(a, e.pos); a.vit = v0
                if a.debout and dist(a.pos, e.pos) <= 1: s.attaquer(a, e, a.att, a.kw.get("dmg_bonus", a.dmg), 1)
        if a.kw.get("paralysie") and portee == 1 and (not a.kw.get("griffe") or arme == "griffe") and c.actif and c.heros and rng.random() >= chance(c.kw.get("con", 0), a.kw["paralysie"]):
            c.etat.add("paralyse")
            if a.kw.get("griffe"): c.charges["paralyse_un_tour"] = 1    # 2024 (goule, bleme) : jusqu'a la fin de son tour suivant, sans nouveau jet
        if a.kw.get("renverse") and c.actif and rng.random() >= chance(c.kw.get("forc", 0), 11): c.etat.add("a_terre")
        if a.kw.get("renverse_auto") and portee == 1 and c.actif and not (a.kw["renverse_auto"] == "premiere" and a.charges.get("renv_tour")):
            c.etat.add("a_terre"); a.charges["renv_tour"] = 1       # 2024 : a terre sans jet de sauvegarde
        if a.kw.get("expose") and c.actif: c.etat.add("expose")

    def blesser(s, c, d, crit=False, source=None):
        if c.endormi: c.endormi = 0
        if d > 0: c.etat.discard("neutralise_s")      # Sommeil : prend fin si la cible subit des degats
        if "charme_harpie" in c.etat and d > 0 and s.rng.random() < chance(c.sag, 11): c.etat.discard("charme_harpie")
        if source is not None and source.heros and source.kw.get("role") == "mage" and c.kw.get("resiste_feu"): d //= 2
        if c.kw.get("esquive_instinctive") and c.reaction and c.pv > 0 and c.debout and d >= 6:
            c.reaction = False; d //= 2
        if source is not None and source.heros and source.kw.get("role") == "mage": c.charges["regen_bloquee"] = 1
        if c.charges.get("esprits") and c.pv > 0 and d > 0:
            if s.rng.random() >= chance(c.kw.get("con", 0), max(10, d // 2)): c.charges["esprits"] = 0
        if c.charges.get("marque_active") and c.pv > 0 and d > 0:
            if s.rng.random() >= chance(c.kw.get("con", 0), max(10, d // 2)): c.charges["marque_active"] = 0
        if c.heros and c.pv > 0 and MORT == "rare" and c.pv - d <= 0 and -(c.pv - d) < 2 * c.pvbase:
            c.pv = 0; c.js = c.je = 0; c.stable = True; return
        if c.heros and c.pv <= 0:
            c.je += 2 if crit else 1; c.stable = False
            if c.je >= 3: c.mort = True
            return
        if c.kw.get("implacable") and not c.heros and c.pv - d <= 0 and d <= c.kw["implacable"] and not c.charges.get("implacable_utilise"):
            c.charges["implacable_utilise"] = 1; c.pv = 1; return    # Implacable (sanglier) : 1 fois par repos court
        if c.kw.get("tenacite") and c.pv - d <= 0 and not crit:
            if s.rng.random() < chance(c.kw.get("con", 0), 5 + d): c.pv = 1; return
        c.pv -= d
        if not c.heros and 0 < c.pv <= c.pvmax // 4 and _id(c.nom) in REPLI and not c.sans_peur: c.etat.add("fuite")   # repli individuel sous 25 %
        if c.pv <= 0:
            if c.heros:
                if -c.pv >= c.pvmax: c.mort = True
                c.pv = 0; c.js = c.je = 0
            else:
                c.mort = True; s.moral(c.camp, chef=c.kw.get("chef", False))

    def soigner(s, c, n):
        if c.mort: return
        c.pv = min(c.pvmax, max(c.pv, 0) + n); c.js = c.je = 0; c.stable = False

    # ----- moral (2.7) -----
    def moral(s, camp, chef=False):
        if camp == "H": return
        groupe = [v for v in s.u if v.camp == camp]
        if all(v.sans_peur for v in groupe): return
        hors = sum(1 for v in groupe if not v.actif)
        cle = "premier" if hors == 1 else "moitie" if hors * 2 >= len(groupe) else None
        if chef: cle = "chef"
        if not cle or cle in s.moral_teste: return
        s.moral_teste.add(cle)
        vivants = [v for v in groupe if v.actif and not v.sans_peur]
        if not vivants: return
        mod = max(v.sag for v in vivants)
        if s.rng.random() >= chance(mod, 10):
            for v in vivants: v.etat.add("fuite")

    # ----- deplacement -----
    def bouger(s, u, cible_pos, garder=0):
        """Avance case par case vers cible_pos (ou s'eloigne si garder>0 : rester a 'garder' cases)."""
        budget = u.vit // 2 if "a_terre" in u.etat else u.vit
        if "a_terre" in u.etat: u.etat.discard("a_terre")
        if "entrave" in u.etat: return
        diag = 0
        while budget > 0:
            best, bestv = None, None
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    if not dx and not dy: continue
                    p = (u.pos[0] + dx, u.pos[1] + dy)
                    if not (0 <= p[0] < TAILLE and 0 <= p[1] < TAILLE) or s.occupe(p): continue
                    cout = 2 if (dx and dy and diag % 2 == 1) else 1
                    if cout > budget: continue
                    d = dist(p, cible_pos)
                    v = -d if not garder else -abs(d - garder)
                    if best is None or v > bestv: best, bestv, bc = p, v, cout
            cur = dist(u.pos, cible_pos) if not garder else abs(dist(u.pos, cible_pos) - garder)
            if best is None or -bestv >= cur: break
            # attaque d'opportunite
            for e in s.ennemis(u):
                if e.debout and e.reaction and e.portee == 1 and dist(e.pos, u.pos) <= 1 and dist(e.pos, best) > 1 \
                        and not u.charges.get("desengage"):
                    e.reaction = False; s.attaquer(e, u, e.att, e.dmg, 1)
                    if not u.debout: return
            if best[0] != u.pos[0] and best[1] != u.pos[1]: diag += 1
            u.pos = best; budget -= bc

    def fuir(s, u):
        u.charges["desengage"] = 1 if u.kw.get("agile") else u.charges.get("desengage", 0)
        cible = (u.pos[0], TAILLE + 5)
        s.bouger(u, cible)
        if u.pos[1] >= TAILLE - 1: u.etat.add("fui")

    # ----- tours -----
    def tour(s, u):
        u.reaction = True; u.charges["sournoise_tour"] = 0; u.charges["am_tour"] = 0; u.charges["desengage"] = 0
        u.charges["charge_tour"] = 0; u.charges["absorb_tour"] = 0; u.charges["dech_tour"] = 0; u.charges["elan"] = 0; u.charges["renv_tour"] = 0
        if "charme_harpie" in u.etat:   # charme : neutralise, marche vers la harpie ; sauvegarde en fin de tour
            chanteuses = [v for v in s.u if v.kw.get("chant") and v.actif]
            if not chanteuses: u.etat.discard("charme_harpie")
            else:
                s.bouger(u, s.cible_proche(u, chanteuses).pos)
                if s.rng.random() < chance(u.sag, 11): u.etat.discard("charme_harpie")
                return
        if "petrif1" in u.etat and u.heros and u.pv > 0:
            if s.rng.random() >= chance(u.kw.get("con", 0), 11): u.etat.discard("petrif1"); u.etat.add("petrifie"); return
            u.etat.discard("petrif1")
        if u.endormi:
            u.endormi -= 1; return
        if "neutralise_s" in u.etat:   # Sommeil 2024 : perd ce tour, puis nouveau JS Sag ; 2e echec = Inconscient (1 min)
            u.etat.discard("neutralise_s")
            if s.rng.random() >= chance(u.sag, 13): u.endormi = 10
            return
        if u.kw.get("regen") and u.pv > 0 and not u.mort:
            if not u.charges.get("regen_bloquee"): u.pv = min(u.pvmax, u.pv + u.kw["regen"])
            u.charges["regen_bloquee"] = 0
        if not u.heros and u.actif:
            for g in s.u:
                if g.heros and g.debout and g.charges.get("esprits") and dist(g.pos, u.pos) <= 3:
                    g.charges["esprits"] -= 1
                    dd = d_ = des(s.rng, g.kw["esprits_des"], 8)
                    if s.rng.random() < chance(u.sag, g.kw["dd_sorts"]): dd = d_ // 2
                    s.blesser(u, dd, source=g)
                    if not u.actif: return
        if u.heros and u.pv <= 0 and not u.mort and MORT == "rare":
            return
        if u.heros and u.pv <= 0 and not u.mort:
            if u.stable: return
            if s.rng.random() < 0.55: u.js += 1
            else: u.je += 1
            if u.js >= 3: u.stable = True
            if u.je >= 3: u.mort = True
            return
        if not u.debout: return
        if "paralyse" in u.etat:   # paralysie de goule : 2014, sauvegarde de Con en fin de tour ; 2024, fin automatique apres ce tour
            if u.charges.pop("paralyse_un_tour", 0) or s.rng.random() < chance(u.kw.get("con", 0), 10): u.etat.discard("paralyse")
            return
        if "entrave" in u.etat:
            if s.rng.random() < chance(u.kw.get("forc", 0), 12): u.etat.discard("entrave")
            return
        if "fuite" in u.etat:
            s.fuir(u); return
        (s.tour_heros if u.heros else s.tour_monstre)(u)

    def cible_proche(s, u, liste):
        return min(liste, key=lambda e: (dist(u.pos, e.pos), e.pv)) if liste else None

    def tour_monstre(s, u):
        en = [e for e in s.ennemis(u) if e.actif or ("charme_harpie" in e.etat and e.pv > 0 and not e.mort)]   # 2024 : un heros charme reste une cible
        if not en: return
        dormeurs = [a for a in s.u if a.camp == u.camp and a is not u and a.endormi > 0 and not a.mort and dist(a.pos, u.pos) <= u.vit + 1]
        if dormeurs and INT_2024.get(_id(u.nom), 3) > 5:      # 2024 : une action pour secouer un dormeur (Int > 5)
            a = dormeurs[0]
            if dist(a.pos, u.pos) > 1: s.bouger(u, a.pos)
            if dist(a.pos, u.pos) <= 1: a.endormi = 0; return
        debout = [e for e in en if e.debout] or en
        if u.kw.get("chant") and not any(v.charges.get("chante") for v in s.u if v.kw.get("chant") and v.actif):
            u.charges["chante"] = 1
            for e in en:
                if e.heros and e.debout and s.rng.random() >= chance(e.sag, u.kw["chant"]): e.etat.add("charme_harpie")
            return
        if u.kw.get("jet_acide"):
            if not u.charges.get("acide_pret", 1) and s.rng.random() < 1 / 6: u.charges["acide_pret"] = 1
            prim = s.cible_proche(u, debout)
            if u.charges.get("acide_pret", 1) and dist(u.pos, prim.pos) <= 6:
                u.charges["acide_pret"] = 0
                for e in [e for e in debout if dist(u.pos, e.pos) <= 6 and dist(e.pos, prim.pos) <= 1][:2]:
                    d = des(s.rng, u.kw.get("acide_des", 3), 6)
                    if s.rng.random() < chance(e.kw.get("jdex", 0), u.kw["jet_acide"]): d //= 2
                    s.blesser(e, d, source=u)
                return
        if u.kw.get("achever") and MORT == "rare":   # profil d'IA « achever » (profils_ia_v1.json) : frappe un heros a terre au contact
            tombes = [v for v in s.u if v.heros and v.pv <= 0 and not v.mort and dist(u.pos, v.pos) <= 1]
            if tombes and not any(dist(u.pos, e.pos) <= 1 for e in debout if e.heros):
                s.attaquer(u, tombes[0], u.att, u.dmg, 1); return
        if u.kw.get("souffle"):
            nd, fa, dd, portee = u.kw["souffle"]
            if u.charges.get("souffle", 1) == 0 and s.rng.random() < 1 / 3: u.charges["souffle"] = 1
            prim = s.cible_proche(u, debout)
            if u.charges.get("souffle", 1) and dist(u.pos, prim.pos) <= portee:
                u.charges["souffle"] = 0
                for e in [e for e in debout if dist(u.pos, e.pos) <= portee and dist(e.pos, prim.pos) <= 2]:
                    d = des(s.rng, nd, fa)
                    if s.rng.random() < chance(e.kw.get("con", 0), dd): d //= 2
                    s.blesser(e, d)
                return
        # toile (recharge 5-6)
        if u.kw.get("toile") and u.charges.get("toile", 1) and min(dist(u.pos, e.pos) for e in debout) > 1:
            c = s.cible_proche(u, debout)
            if dist(u.pos, c.pos) <= 6:
                u.charges["toile"] = 0
                if u.kw["toile"] is True:
                    if s.rng.random() < chance(5, c.ca): c.etat.add("entrave")
                elif s.rng.random() >= chance(c.kw.get("jdex", 0), u.kw["toile"]): c.etat.add("entrave")   # 2024 : JS Dex
                return
        if not u.charges.get("toile", 1) and s.rng.random() < 1 / 3: u.charges["toile"] = 1
        if u.tir and u.profil == "tireur" and not any(dist(e.pos, u.pos) <= 1 for e in debout):
            c = min(debout, key=lambda e: (e.pv, dist(u.pos, e.pos)))
            if dist(u.pos, c.pos) > u.tir[2]: s.bouger(u, c.pos)
            elif dist(u.pos, c.pos) < 4: s.bouger(u, c.pos, garder=6)
            if dist(u.pos, c.pos) <= u.tir[2]: s.attaquer(u, c, u.tir[0], u.tir[1], u.tir[2])
            return
        # meute : meme cible que les allies ; agressif : la plus proche
        if u.profil == "meute":
            visees = [e for e in debout if any(dist(a.pos, e.pos) <= 1 for a in s.allies(u))]
            # profils_ia_v1 meute : cible_de_la_meute, sinon isolee (aucun allie debout a 2 cases ou moins, atteignable ce tour), sinon la plus proche
            isolees = [e for e in debout if dist(u.pos, e.pos) <= u.vit + 1
                       and not any(x is not e and x.debout and dist(x.pos, e.pos) <= 2 for x in s.ennemis(u))]
            c = s.cible_proche(u, visees or isolees or debout)
        else:
            c = s.cible_proche(u, debout)
        if u.kw.get("charge_bonus") and dist(u.pos, c.pos) > 1:
            u.vit2 = u.vit; u.vit *= 2; s.bouger(u, c.pos); u.vit = u.vit2
        elif dist(u.pos, c.pos) > 1:
            p0 = u.pos; s.bouger(u, c.pos)
            if dist(p0, u.pos) >= 4: u.charges["elan"] = 1      # charge / bond : 4 cases parcourues ce tour (approximation de la ligne droite)
        if u.debout and dist(u.pos, c.pos) <= 1 and u.kw.get("griffe") and "paralyse" not in c.etat and c.debout:
            u.charges["arme"] = "griffe"      # goule 2024 : Griffe (paralysie) tant que la cible n'est pas Paralysee, sinon deux Morsures
            s.attaquer(u, c, u.kw["griffe"][0], u.kw["griffe"][1], 1); u.charges["arme"] = None
        elif u.debout and dist(u.pos, c.pos) <= 1:
            nb = u.kw.get("nb_att", 1)
            if u.kw.get("absorption_action") and c.heros and c.debout:
                nb -= 1; d = des(s.rng, 1, 8) + 2
                if s.rng.random() >= chance(c.kw.get("con", 0), u.kw["absorption_action"]):
                    c.pvmax = max(0, c.pvmax - d); c.pv = min(c.pv, c.pvmax)
                    if c.pvmax == 0:
                        if MORT == "rare": c.pvmax = 1; c.pv = 0; c.stable = True
                        else: c.mort = True
                    else: s.blesser(c, d, source=u)
                else: d = 0
            for _ in range(nb):
                if MORT == "rare" and c.heros and c.pv <= 0 and not u.kw.get("achever"):
                    # Mort rare (doc 2.8) : les attaques restantes vont a un autre heros debout au contact, sinon s'arretent
                    autres = [e for e in debout if e.debout and dist(u.pos, e.pos) <= 1]
                    if not autres: break
                    c = autres[0]
                s.attaquer(u, c, u.att, u.dmg, 1)
            if u.kw.get("bond") and u.charges.get("charge_tour") and "a_terre" in c.etat and c.actif:
                s.attaquer(u, c, u.att, u.kw["bond"], 1)
        elif u.debout and u.tir and dist(u.pos, c.pos) <= u.tir[2]:
            s.attaquer(u, c, u.tir[0], u.tir[1], u.tir[2])

    def tour_heros(s, u):
        en = [e for e in s.ennemis(u) if e.debout] or [e for e in s.ennemis(u) if e.actif]
        if not en: return
        allies_tombes = [a for a in s.allies(u) if a.heros and a.pv <= 0 and not a.mort]
        # soins
        if u.kw.get("mot_guerison") and allies_tombes and u.mana >= 2:
            u.mana -= 2; s.soigner(allies_tombes[0], des(s.rng, 2 if u.kw.get("niv", 1) >= 5 else 1, 4) + (4 if u.kw.get("niv", 1) >= 5 else 3))
        if u.kw.get("second_souffle") and u.pv <= u.pvmax // 2 and u.charges.get("ss", 0) > 0:
            u.charges["ss"] -= 1; s.soigner(u, des(s.rng, 1, 10) + u.kw["niv"])
        role = u.kw.get("role")
        if u.kw.get("esprits_des") and not u.charges.get("esprits") and u.mana >= u.kw["esprits_cout"] and any(dist(e.pos, u.pos) <= 8 for e in en):
            u.mana -= u.kw["esprits_cout"]; u.charges["esprits"] = 60     # 10 rounds x 6 declenchements au plus
            s.bouger(u, s.cible_proche(u, en).pos); return
        if role == "mage" and u.kw.get("niv", 1) >= 5:
            best = max(en, key=lambda x: sum(1 for e in en if dist(e.pos, x.pos) <= 4))
            nb = sum(1 for e in en if dist(e.pos, best.pos) <= 4)
            sorts = [(u.kw["cone"], 3)] if u.kw.get("cone") else []
            sorts.append(((8, 6, 5, 30), 4))
            for (nd, fa, cout, portee), rayon in sorts:
                groupe = [e for e in en if dist(e.pos, best.pos) <= rayon]
                if u.mana >= cout and len(groupe) >= 2 and dist(u.pos, best.pos) <= portee:
                    u.mana -= cout
                    for e in groupe:
                        d = des(s.rng, nd, fa)
                        if s.rng.random() < chance(e.kw.get("jdex", 0), u.kw["dd_sorts"]): d //= 2
                        s.blesser(e, d, source=u)
                    return
            proches = [e for e in en if dist(e.pos, u.pos) <= 2]
            if proches: s.bouger(u, proches[0].pos, garder=6)
            c = min(en, key=lambda e: (e.pv, dist(u.pos, e.pos)))
            s.attaquer(u, c, u.att, u.dmg, 24)
            return
        if role == "mage":
            dormeurs = [e for e in en if not e.sans_peur and e.kw.get("type") != "mort_vivant"]   # Sommeil : pas lance sur des cibles qui reussissent d'office
            groupes = [(sum(1 for e in dormeurs if dist(e.pos, x.pos) <= 1), x) for x in en]
            nb, centre = max(groupes, key=lambda t: t[0])
            if u.mana >= 2 and nb >= 2 and dist(u.pos, centre.pos) <= 12 and not u.charges.get("sommeil_lance"):
                u.mana -= 2; u.charges["sommeil_lance"] = 1
                for e in en:
                    if dist(e.pos, centre.pos) <= 1 and not e.sans_peur and e.kw.get("type") != "mort_vivant":
                        # 2024 : 1er echec = Neutralise jusqu'a la fin de son tour suivant, puis nouveau jet ; 2e echec = Inconscient 1 min
                        if s.rng.random() >= chance(e.sag, 13): e.etat.add("neutralise_s"); e.reaction = False   # Neutralise : ni avantage ni critique contre lui
                return
            proches = [e for e in en if dist(e.pos, u.pos) <= 3]
            if u.mana >= 2 and len(proches) >= 2:
                u.mana -= 2
                for e in proches:
                    d = des(s.rng, 3, 6)
                    if s.rng.random() < chance(e.kw.get("jdex", 0), 13): d //= 2
                    s.blesser(e, d, source=u)      # Mains brulantes : feu (resistance des ombres, 15 dec.)
                return
            if proches and len(proches) == 1:
                s.bouger(u, proches[0].pos, garder=6)
            c = min(en, key=lambda e: (e.pv, dist(u.pos, e.pos)))
            if u.mana >= 2 and c.pv <= 7 and c.pv > 5:
                u.mana -= 2
                for _ in range(3): s.blesser(c, des(s.rng, 1, 4) + 1) if c.actif else None
            elif dist(u.pos, c.pos) <= 24:
                s.attaquer(u, c, u.att, u.dmg, 24)
            return
        if role == "archer":
            c = min(en, key=lambda e: (e.pv, dist(u.pos, e.pos)))
            if u.kw.get("marque") and not u.charges.get("marque_active"):   # action bonus, concentration
                if u.charges.get("marque_gratuite", 0) > 0: u.charges["marque_gratuite"] -= 1; u.charges["marque_active"] = 1
                elif u.mana >= 2: u.mana -= 2; u.charges["marque_active"] = 1
            if any(dist(e.pos, u.pos) <= 1 for e in en) and (u.kw.get("ruse") or (u.nom == "Roublard" and u.kw.get("niv", 1) >= 2)):
                u.charges["desengage"] = 1; s.bouger(u, c.pos, garder=6)     # Ruse (roublard D&D 2+) : se desengager en action bonus
            # sans Ruse (rodeur, occultiste, roublard D&D 1) : il reste au contact et tire avec Desavantage (15 dec.)
            s.attaquer(u, c, u.att, u.dmg, u.kw.get("portee_tir", 16))
            return
        # melee : achever le plus faible a portee, sinon le plus proche
        c = s.cible_proche(u, en)
        if dist(u.pos, c.pos) > 1: s.bouger(u, c.pos)
        if not u.debout: return
        a_portee = [e for e in en if dist(e.pos, u.pos) <= 1 and e.actif]
        actions = 1 + (1 if u.kw.get("fougue") and u.charges.get("fougue", 0) and len(a_portee) else 0)
        if actions == 2: u.charges["fougue"] = 0
        for _ in range(actions * u.kw.get("nb_att", 1)):
            a_portee = [e for e in s.ennemis(u) if dist(e.pos, u.pos) <= 1 and e.actif]
            if not a_portee: break
            s.attaquer(u, min(a_portee, key=lambda e: e.pv), u.att, u.dmg, 1)

    def jouer(s, max_rounds=40):
        rng = s.rng
        ini = {}
        for v in s.u:
            k = v.nom if not v.heros else id(v)
            if k not in ini: ini[k] = rng.randint(1, 20) + v.dex
        ordre = sorted(s.u, key=lambda v: -ini[v.nom if not v.heros else id(v)])
        while s.rounds < max_rounds:
            s.rounds += 1
            for v in ordre:
                s.tour(v)
                fin = s.fin()
                if fin: return fin
        return "nul"

    def fin(s):
        h = [v for v in s.u if v.heros]
        m = [v for v in s.u if not v.heros]
        if not any(v.actif for v in m): return "victoire"
        if not any(v.debout for v in h):
            if all(v.mort or (v.stable and v.pv <= 0) or v.pv <= 0 or "petrifie" in v.etat for v in h): return "defaite"
        return None


# ---------- catalogue (fiches de l'app ; heros niveau D&D 1 ou 2) ----------
# Guerrier (15 dec.) : D&D 2024 n'a qu'un style de combat avant le Champion 7 ; la reference prend Defense (CA +1, paquetage),
# donc pas de +2 de Duel avant D&D 7 ; aux niveaux 8 et 10, Style de combat supplementaire du Champion = Duel.
HAUT = {  # niveaux D&D 4 a 10 : (PV, CA, attaque, degats). 4, 6 et 8 ajoutes le 10 dec. (entree des anneaux 3 a 5), Provisoire.
    ("G", 3): (28, 19, 5, (1, 8, 3)), ("G", 4): (36, 19, 6, (1, 8, 4)), ("G", 5): (44, 19, 7, (1, 8, 4)), ("G", 6): (52, 19, 7, (1, 8, 4)), ("G", 8): (68, 20, 8, (1, 8, 7)), ("G", 10): (84, 20, 9, (1, 8, 7)),
    ("M", 3): (18, 15, 5, (1, 10, 0)), ("M", 4): (22, 15, 6, (1, 10, 0)), ("M", 5): (27, 15, 7, (2, 10, 0)), ("M", 6): (32, 15, 7, (2, 10, 0)), ("M", 8): (42, 15, 8, (2, 10, 0)), ("M", 10): (52, 15, 9, (2, 10, 0)),
    ("C", 3): (24, 18, 4, (1, 8, 2)), ("C", 4): (31, 18, 5, (1, 8, 2)), ("C", 5): (38, 18, 6, (1, 8, 3)), ("C", 6): (45, 18, 6, (1, 8, 3)), ("C", 8): (59, 19, 7, (1, 8, 4)), ("C", 10): (73, 19, 8, (1, 8, 4)),
    ("R", 3): (21, 15, 5, (1, 6, 3)), ("R", 4): (27, 15, 6, (1, 6, 4)), ("R", 5): (33, 15, 7, (1, 6, 4)), ("R", 6): (39, 15, 7, (1, 6, 4)), ("R", 8): (51, 16, 8, (1, 6, 5)), ("R", 10): (63, 16, 9, (1, 6, 5)),
}
MANA = {3: 14, 4: 17, 5: 27, 6: 32, 8: 44, 10: 64}          # points de sort D&D (emplacement 1 = 2, 2 = 3, 3 = 5, 4 = 6, 5 = 7)
DD = {3: 13, 4: 13, 5: 15, 6: 15, 8: 16, 10: 17}
ESPRITS = {5: (3, 5), 6: (3, 5), 8: (4, 6), 10: (5, 7)}  # (des, cout) d'Esprits gardiens selon l'emplacement le plus haut utile
def heros_haut(c, niv):
    pv, ca, att, dmg = HAUT[(c, niv)]; dd = DD[niv]
    if c == "G": return U("Guerrier", "H", pv, ca, att, dmg, 6, 1, niv=niv, second_souffle=True, nb_att=2 if niv >= 5 else 1, fougue=True,
                          charges={"ss": 2 if niv < 5 else 3 if niv < 10 else 4, "fougue": 1}, con=5 if niv < 10 else 6, forc=7 if niv < 8 else 9, jdex=1)
    if c == "M": return U("Magicien", "H", pv, ca, att, dmg, 6, 2, niv=niv, role="mage", mana=MANA[niv], dd_sorts=dd, bouclier=True,
                          cone=(8, 8, 7, 12) if niv == 10 else None, con=2, jdex=2, forc=-1)
    if c == "C":
        e = ESPRITS.get(niv)
        return U("Clerc", "H", pv, ca, att, dmg, 6, 0, niv=niv, mot_guerison=True, mana=MANA[niv], dd_sorts=dd,
                 esprits_des=e[0] if e else None, esprits_cout=e[1] if e else None, con=2, forc=2, sag=4 if niv < 8 else 5)
    return U("Roublard", "H", pv, ca, att, dmg, 6, 4, niv=niv, role="archer", sournois=(niv + 1) // 2, esquive_instinctive=niv >= 5, ruse=True, con=1,
             jdex=7 if niv < 8 else 9, forc=0)

def guerrier(niv):
    if niv >= 3: return heros_haut("G", niv)
    pv = 12 if niv == 1 else 20
    return U("Guerrier", "H", pv, 19, 5, (1, 8, 3), 6, 1, niv=niv, second_souffle=True, charges={"ss": 2, "fougue": 1 if niv >= 2 else 0},
             fougue=niv >= 2, con=2, forc=3, jdex=1)
def magicien(niv):
    if niv >= 3: return heros_haut("M", niv)
    return U("Magicien", "H", 8 if niv == 1 else 14, 15, 5, (1, 10, 0), 6, 2, niv=niv, role="mage", mana=4 if niv == 1 else 6,
             bouclier=True, con=2, jdex=2, forc=-1)
def clerc(niv):
    if niv >= 3: return heros_haut("C", niv)
    return U("Clerc", "H", 10 if niv == 1 else 17, 18, 4, (1, 6, 2), 6, 0, niv=niv, mot_guerison=True, mana=4 if niv == 1 else 6, con=2, forc=2)
def roublard(niv):
    if niv >= 3: return heros_haut("R", niv)
    return U("Roublard", "H", 10 if niv == 1 else 16, 14, 5, (1, 6, 3), 6, 3, niv=niv, role="archer", sournois=1, con=1, jdex=3, forc=0)
def rodeur(niv):   # D&D 2024, Chasseur : arc long, Marque du chasseur (Ennemi jure : 2 lancers gratuits), Archerie au niveau 2
    return U("Rodeur", "H", 12 if niv == 1 else 20, 15, 5 if niv == 1 else 7, (1, 8, 3), 6, 3, niv=niv, role="archer", marque=True,
             charges={"marque_gratuite": 2}, mana=4, portee_tir=30, con=2, jdex=3, forc=1)
def occultiste(niv):   # D&D 2024, Fielon : Decharge occulte (Decharge amelioree au niveau 2), Malefice sur emplacement de pacte
    return U("Occultiste", "H", 10 if niv == 1 else 17, 13, 5, (1, 10, 0 if niv == 1 else 3), 6, 2, niv=niv, role="archer", marque=True,
             mana=2 if niv == 1 else 4, portee_tir=24, con=2, jdex=2, forc=-1)

def M(rng, nom, n):
    out = []
    for i in range(n):
        f = FICHES[nom]
        pv = sum(rng.randint(1, f["dv"][1]) for _ in range(f["dv"][0])) + f["dv"][2]
        out.append(U(nom, "M", max(1, pv), f["ca"], f["att"], f["dmg"], f["vit"], f["ini"], **f.get("kw", {})))
    return out

FICHES = {   # stats_combat et attaques des fiches de l'app ; degats = des D&D equivalents au min/max de la fiche
    "loup": dict(dv=(2, 8, 2), ca=13, att=4, dmg=(2, 4, 2), vit=8, ini=2, xp=50, fp=0.25, kw=dict(profil="meute", meute=True, renverse=True, sag=1, jdex=2)),
    "gobelin": dict(dv=(2, 6, 0), ca=15, att=4, dmg=(1, 6, 2), vit=6, ini=2, xp=50, fp=0.25, kw=dict(profil="tireur", tir=(4, (1, 6, 2), 16), agile=True, sag=-1, jdex=2)),
    "hobgobelin": dict(dv=(2, 8, 2), ca=18, att=3, dmg=(1, 8, 1), vit=6, ini=1, xp=100, fp=0.5, kw=dict(avantage_martial=True, tir=(3, (1, 8, 1), 20), sag=0, jdex=1)),
    "orc": dict(dv=(2, 8, 6), ca=13, att=5, dmg=(1, 12, 3), vit=6, ini=1, xp=100, fp=0.5, kw=dict(charge_bonus=True, tir=(5, (1, 6, 3), 6), sag=0, jdex=1)),
    "squelette": dict(dv=(2, 8, 4), ca=13, att=4, dmg=(1, 6, 2), vit=6, ini=2, xp=50, fp=0.25, kw=dict(profil="tireur", tir=(4, (1, 6, 2), 16), sans_peur=True, type="mort_vivant", jdex=2)),
    "zombie": dict(dv=(3, 8, 9), ca=8, att=3, dmg=(1, 6, 1), vit=4, ini=-2, xp=50, fp=0.25, kw=dict(sans_peur=True, tenacite=True, con=3, type="mort_vivant", jdex=-2)),
    "araignee": dict(dv=(4, 10, 4), ca=14, att=5, dmg=(1, 8, 3), vit=6, ini=3, xp=200, fp=1, kw=dict(profil="embuscade", poison=True, toile=True, sag=0, jdex=3)),
    "worg": dict(dv=(4, 10, 4), ca=13, att=5, dmg=(2, 6, 3), vit=10, ini=1, xp=100, fp=0.5, kw=dict(profil="meute", renverse=True, sag=1, jdex=1)),
    "gnoll": dict(dv=(5, 8, 0), ca=15, att=4, dmg=(1, 8, 2), vit=6, ini=1, xp=100, fp=0.5, kw=dict(tir=(3, (1, 8, 1), 20), sag=0, jdex=1)),
    "ours": dict(dv=(4, 10, 12), ca=11, att=6, dmg=(1, 8, 4), vit=8, ini=0, xp=200, fp=1, kw=dict(nb_att=2, sag=1, jdex=0)),
    "hibours": dict(dv=(7, 10, 21), ca=13, att=7, dmg=(1, 10, 5), vit=8, ini=1, xp=700, fp=3, kw=dict(nb_att=2, sag=1, jdex=1)),
    "manticore": dict(dv=(8, 10, 24), ca=14, att=5, dmg=(1, 8, 3), vit=6, ini=3, xp=700, fp=3, kw=dict(nb_att=3, tir=(5, (1, 8, 3), 20), sag=1, jdex=3)),
    "veteran": dict(dv=(9, 8, 18), ca=17, att=5, dmg=(1, 8, 3), vit=6, ini=1, xp=700, fp=3, kw=dict(nb_att=2, tir=(3, (1, 10, 1), 20), sag=0, jdex=1)),
    "ettin": dict(dv=(10, 10, 30), ca=12, att=7, dmg=(2, 8, 5), vit=8, ini=-1, xp=1100, fp=4, kw=dict(nb_att=2, sag=1, jdex=-1)),
    "troll": dict(dv=(8, 10, 40), ca=15, att=7, dmg=(2, 6, 4), vit=6, ini=1, xp=1800, fp=5, kw=dict(nb_att=3, regen=10, sag=-1, jdex=1)),
    "geant_collines": dict(dv=(10, 12, 40), ca=13, att=8, dmg=(3, 8, 5), vit=8, ini=-1, xp=1800, fp=5, kw=dict(nb_att=2, tir=(8, (3, 10, 5), 12), sag=-1, jdex=-1)),
    "geant_pierre": dict(dv=(11, 12, 55), ca=17, att=9, dmg=(3, 8, 6), vit=8, ini=2, xp=2900, fp=7, kw=dict(nb_att=2, tir=(9, (4, 10, 6), 12), sag=1, jdex=5)),
    "jeune_dragon_vert": dict(dv=(16, 10, 48), ca=18, att=7, dmg=(2, 6, 4), vit=8, ini=1, xp=3900, fp=8, kw=dict(nb_att=3, souffle=(12, 6, 14, 6), sag=1, jdex=4, chef=True)),
    "goule": dict(dv=(5, 8, 0), ca=12, att=4, dmg=(2, 4, 2), vit=6, ini=2, xp=200, fp=1, kw=dict(profil="meute", paralysie=10, sag=0, jdex=2)),
    "goule_achever": dict(dv=(5, 8, 0), ca=12, att=4, dmg=(2, 4, 2), vit=6, ini=2, xp=200, fp=1, kw=dict(profil="meute", paralysie=10, achever=True, sag=0, jdex=2)),
    # Ajouts du 10 dec. (pouvoirs FP 5 et moins), D&D 2014 de memoire ; doutes notes dans v1/recettes_v1_monstres.json
    "sanglier": dict(dv=(2, 8, 2), ca=11, att=3, dmg=(1, 6, 1), vit=8, ini=0, xp=50, fp=0.25, kw=dict(charge=(1, 6, 11), implacable=7, sag=-1, jdex=0)),
    "lion": dict(dv=(4, 10, 4), ca=12, att=5, dmg=(1, 6, 3), vit=10, ini=2, xp=200, fp=1, kw=dict(profil="meute", meute=True, charge=(0, 6, 13), bond=(1, 8, 3), sag=1, jdex=2)),
    "gnoll_dechaine": dict(dv=(5, 8, 0), ca=15, att=4, dmg=(1, 6, 2), vit=6, ini=1, xp=100, fp=0.5, kw=dict(tir=(3, (1, 8, 1), 20), dechainement=True, dmg_bonus=(1, 4, 2), sag=0, jdex=1)),
    "gobelours": dict(dv=(5, 8, 5), ca=16, att=4, dmg=(2, 8, 2), vit=6, ini=2, xp=200, fp=1, kw=dict(tir=(4, (1, 6, 2), 6), sag=0, jdex=2)),
    "loup_garou": dict(dv=(9, 8, 18), ca=12, att=4, dmg=(1, 8, 2), vit=6, ini=1, xp=700, fp=3, kw=dict(nb_att=2, immun_ordinaire=True, sag=0, jdex=1)),
    "harpie": dict(dv=(7, 8, 7), ca=11, att=3, dmg=(2, 4, 1), vit=4, ini=1, xp=200, fp=1, kw=dict(nb_att=2, chant=11, sag=0, jdex=1)),
    "ombre": dict(dv=(3, 8, 3), ca=12, att=4, dmg=(2, 6, 2), vit=8, ini=2, xp=100, fp=0.5, kw=dict(drain_force=True, resist_ordinaire=True, resiste_feu=True, sans_peur=True, type="mort_vivant", sag=0, jdex=2)),
    "necrophage": dict(dv=(6, 8, 18), ca=14, att=4, dmg=(1, 8, 2), vit=6, ini=1, xp=700, fp=3, kw=dict(nb_att=2, absorption=13, resist_ordinaire=True, tir=(4, (1, 8, 2), 20), type="mort_vivant", sag=1, jdex=1)),
    "ankheg": dict(dv=(6, 10, 6), ca=14, att=5, dmg=(2, 6, 3), vit=6, ini=0, xp=450, fp=2, kw=dict(jet_acide=13, sag=1, jdex=0)),
    "cocatrix": dict(dv=(6, 6, 6), ca=11, att=3, dmg=(1, 4, 1), vit=4, ini=1, xp=100, fp=0.5, kw=dict(petrifiant=True, sag=1, jdex=1)),
    "ogre": dict(dv=(7, 10, 21), ca=11, att=6, dmg=(2, 8, 4), vit=8, ini=-1, xp=450, fp=2, kw=dict(tir=(6, (2, 6, 4), 6), sag=-2, jdex=-1, chef=True)),
}

# ---- D&D 2024 (SRD 5.2.1 FR), valide par Alexandre le 14 dec. (« tout en 2024 »). Source : v1/srd52/fiches_monstres_2024.json.
# Approximations du moteur (notees dans v1/srd52/ecarts_sim_2024.md) : une seule attaque a distance par tour, allonge 3 m comptee
# comme 1 case, Morsure de remplacement (loup-garou), Rugissement (lion), Empoignade (gobelours, ankheg) et Membres abominables (troll) ignores.
FICHES_2014 = FICHES
FICHES_2024 = {
    "loup": dict(dv=(2, 8, 2), ca=12, att=4, dmg=(1, 6, 2), vit=8, ini=2, xp=50, fp=0.25, kw=dict(profil="meute", meute=True, renverse_auto=True, sag=1, jdex=2, con=1, forc=2)),
    "gobelin": dict(dv=(3, 6, 0), ca=15, att=4, dmg=(1, 6, 2), vit=6, ini=2, xp=50, fp=0.25, kw=dict(profil="tireur", tir=(4, (1, 6, 2), 16), plus_si_av=(1, 4), agile=True, sag=-1, jdex=2)),
    "hobgobelin": dict(dv=(2, 8, 2), ca=18, att=3, dmg=(2, 10, 1), vit=6, ini=3, xp=100, fp=0.5, kw=dict(meute=True, tir=(3, (1, 8, 1), 30), plus_tir=(3, 4), sag=0, jdex=1, con=1)),
    "orc": FICHES["orc"],   # absent du SRD 5.2 : fiche 2014 gardee en attendant la decision d'Alexandre
    "squelette": dict(dv=(2, 8, 4), ca=14, att=5, dmg=(1, 6, 3), vit=6, ini=3, xp=50, fp=0.25, kw=dict(profil="tireur", tir=(5, (1, 6, 3), 16), sans_peur=True, type="mort_vivant", sag=-1, jdex=3, con=2)),
    "zombie": dict(dv=(2, 8, 6), ca=8, att=3, dmg=(1, 8, 1), vit=4, ini=-2, xp=50, fp=0.25, kw=dict(sans_peur=True, tenacite=True, con=3, type="mort_vivant", sag=0, jdex=-2)),
    "araignee": dict(dv=(4, 10, 4), ca=14, att=5, dmg=(1, 8, 3), vit=6, ini=3, xp=200, fp=1, kw=dict(profil="embuscade", plus=(2, 6), toile=13, sag=0, jdex=3, con=1)),
    "worg": dict(dv=(4, 10, 4), ca=13, att=5, dmg=(1, 8, 3), vit=10, ini=1, xp=100, fp=0.5, kw=dict(profil="meute", expose=True, sag=0, jdex=1, con=1)),
    "gnoll": dict(dv=(6, 8, 0), ca=15, att=4, dmg=(1, 6, 2), vit=6, ini=1, xp=100, fp=0.5, kw=dict(tir=(3, (1, 10, 1), 30), dechainement="2024", sag=0, jdex=1)),
    "ours": dict(dv=(3, 10, 6), ca=11, att=5, dmg=(1, 6, 3), vit=8, ini=1, xp=200, fp=1, kw=dict(nb_att=2, renverse_auto="premiere", sag=1, jdex=1, con=2)),
    "hibours": dict(dv=(7, 10, 21), ca=13, att=7, dmg=(2, 8, 5), vit=8, ini=1, xp=700, fp=3, kw=dict(nb_att=2, sag=1, jdex=1, con=3)),
    "manticore": dict(dv=(8, 10, 24), ca=14, att=5, dmg=(1, 8, 3), vit=6, ini=3, xp=700, fp=3, kw=dict(nb_att=3, tir=(5, (1, 8, 3), 20), sag=1, jdex=3, con=3)),
    "veteran": dict(dv=(10, 8, 20), ca=17, att=5, dmg=(2, 6, 3), vit=6, ini=3, xp=700, fp=3, kw=dict(nb_att=2, tir=(3, (2, 10, 1), 20), parade=2, sag=0, jdex=1, con=2)),
    "ettin": dict(dv=(10, 10, 30), ca=12, att=7, dmg=(2, 8, 5), vit=8, ini=-1, xp=1100, fp=4, kw=dict(nb_att=2, renverse_auto="premiere", sans_peur=True, sag=0, jdex=-1, con=3)),
    "troll": dict(dv=(9, 10, 45), ca=15, att=7, dmg=(2, 6, 4), vit=6, ini=1, xp=1800, fp=5, kw=dict(nb_att=3, regen=15, sag=-1, jdex=1, con=5)),
    "geant_collines": dict(dv=(10, 12, 40), ca=13, att=8, dmg=(3, 8, 5), vit=8, ini=2, xp=1800, fp=5, kw=dict(nb_att=2, renverse_auto=True, tir=(8, (2, 10, 5), 12), sag=-1, jdex=-1, con=4)),
    "geant_pierre": dict(dv=(11, 12, 55), ca=17, att=9, dmg=(3, 10, 6), vit=8, ini=5, xp=2900, fp=7, kw=dict(nb_att=2, tir=(9, (2, 8, 6), 12), sag=4, jdex=5, con=8)),
    "jeune_dragon_vert": dict(dv=(16, 10, 48), ca=18, att=7, dmg=(2, 6, 4), vit=8, ini=4, xp=3900, fp=8, kw=dict(nb_att=3, plus=(2, 6), souffle=(12, 6, 14, 6), sag=4, jdex=4, con=3, chef=True)),
    "goule": dict(dv=(5, 8, 0), ca=12, att=4, dmg=(1, 6, 2), vit=6, ini=2, xp=200, fp=1, kw=dict(profil="meute", nb_att=2, plus=(1, 6), griffe=(4, (1, 4, 2)), paralysie=10, sag=0, jdex=2, con=0)),
    "goule_achever": dict(dv=(5, 8, 0), ca=12, att=4, dmg=(1, 6, 2), vit=6, ini=2, xp=200, fp=1, kw=dict(profil="meute", nb_att=2, plus=(1, 6), griffe=(4, (1, 4, 2)), paralysie=10, achever=True, sag=0, jdex=2, con=0)),
    "sanglier": dict(dv=(2, 8, 4), ca=11, att=3, dmg=(1, 6, 1), vit=8, ini=0, xp=50, fp=0.25, kw=dict(charge=(1, 6, "auto"), fureur_peril=True, sag=-1, jdex=0, con=2)),
    "lion": dict(dv=(4, 10, 0), ca=12, att=5, dmg=(1, 8, 3), vit=10, ini=2, xp=200, fp=1, kw=dict(profil="meute", meute=True, nb_att=2, sag=1, jdex=2, con=0)),
    "gnoll_dechaine": dict(dv=(6, 8, 0), ca=15, att=4, dmg=(1, 6, 2), vit=6, ini=1, xp=100, fp=0.5, kw=dict(tir=(3, (1, 10, 1), 30), dechainement="2024", sag=0, jdex=1)),
    "gobelours": dict(dv=(6, 8, 6), ca=14, att=4, dmg=(2, 6, 2), vit=6, ini=2, xp=200, fp=1, kw=dict(tir=(4, (3, 4, 2), 4), sag=0, jdex=2, con=1)),
    "loup_garou": dict(dv=(11, 8, 22), ca=15, att=5, dmg=(2, 6, 3), vit=6, ini=4, xp=700, fp=3, kw=dict(nb_att=2, meute=True, tir=(4, (2, 8, 2), 30), sag=0, jdex=2, con=2)),
    "harpie": dict(dv=(7, 8, 7), ca=11, att=3, dmg=(2, 4, 1), vit=4, ini=1, xp=200, fp=1, kw=dict(chant=11, sag=0, jdex=1, con=1)),
    "ombre": dict(dv=(5, 8, 5), ca=12, att=4, dmg=(1, 6, 2), vit=8, ini=2, xp=100, fp=0.5, kw=dict(drain_force=True, resiste_feu=True, sans_peur=True, type="mort_vivant", sag=0, jdex=2, con=1)),
    "necrophage": dict(dv=(11, 8, 33), ca=14, att=4, dmg=(1, 8, 2), vit=6, ini=4, xp=700, fp=3, kw=dict(nb_att=2, plus=(1, 8), absorption_action=13, tir=(4, (1, 8, 2), 30), plus_tir=(1, 8), type="mort_vivant", sag=1, jdex=2, con=3)),
    "ankheg": dict(dv=(6, 10, 12), ca=14, att=5, dmg=(2, 6, 3), vit=6, ini=0, xp=450, fp=2, kw=dict(plus=(1, 6), jet_acide=12, acide_des=4, sag=1, jdex=0, con=2)),
    "cocatrix": dict(dv=(5, 6, 5), ca=11, att=3, dmg=(1, 4, 1), vit=4, ini=1, xp=100, fp=0.5, kw=dict(petrifiant=True, sag=1, jdex=1, con=1)),
    "ogre": dict(dv=(8, 10, 24), ca=11, att=6, dmg=(2, 8, 4), vit=8, ini=-1, xp=450, fp=2, kw=dict(tir=(6, (2, 6, 4), 6), sag=-2, jdex=-1, con=3, chef=True)),
}
EDITION = "2024"
FICHES = FICHES_2024 if EDITION == "2024" else FICHES_2014

TH_DIFF = {1: 75, 2: 150, 3: 225, 4: 375, 5: 750, 6: 900, 7: 1100, 8: 1400, 9: 1600, 10: 1900}     # 2014 (R15), garde pour comparaison
# 2024 (Proposé 15 dec.) : budget « modéré » du Guide du MJ 2024 par héros, sans multiplicateur de groupe.
BUDGET_2024 = {1: 75, 2: 150, 3: 225, 4: 375, 5: 750, 6: 1000, 7: 1300, 8: 1700, 9: 2000, 10: 2300}
# XP de jauge (Proposé 15 dec., demande de [01]) : monstres que l'XP D&D sous-estime, facteur mesuré par v1/calibrer_xp_jauge.py.
# Troll : x1,6 si le groupe n'a ni feu ni acide (la régénération n'est jamais bloquée).
FACTEUR_XP_JAUGE = {"troll": 1.3, "ettin": 1.3, "geant_collines": 1.3, "ombre": 1.5}   # ombre : Propose 15 dec.
def jauge(heros_niv, nb_heros, compo, feu_ou_acide=True):
    if EDITION == "2024":
        xp = sum(FICHES[nom]["xp"] * k * (1.6 if nom == "troll" and not feu_ou_acide else FACTEUR_XP_JAUGE.get(nom, 1)) for nom, k in compo)
        return nb_heros * BUDGET_2024[heros_niv] / xp
    xp = sum(FICHES[nom]["xp"] * k for nom, k in compo)
    p_h = nb_heros * TH_DIFF[heros_niv]
    n = sum(k for _, k in compo)
    mult = 1 if n == 1 else 1.5 if n == 2 else 2
    return p_h / (xp * mult)

def bande(r):
    if EDITION == "2024": return "favorable" if r >= 1.5 else "incertain" if r >= 1.0 else "défavorable"
    return "favorable" if r >= 1.5 else "incertain" if r >= 0.75 else "défavorable"


def scenario(nom_heros, niv, compo, graine=1, n=N_PARTIES):
    rng = random.Random(graine)
    res = {"victoire": 0, "defaite": 0, "nul": 0}
    morts, pvfin, rounds, tours_joueur = 0, [], [], []
    for _ in range(n):
        heros = [{"G": guerrier, "M": magicien, "C": clerc, "R": roublard}[c](niv) for c in nom_heros]
        mons = [m for nom, k in compo for m in M(rng, nom, k)]
        c = Combat(heros, mons, rng)
        r = c.jouer()
        res[r] += 1
        # apres le combat (2.8) : un allie conscient stabilise les tombes (Medecine DD 10) ; sinon jets jusqu'au bout
        conscient = any(h.debout for h in heros)
        for h in heros:
            if h.pv <= 0 and not h.mort and not h.stable:
                if conscient or MORT == "rare": h.stable = True; continue
                while h.js < 3 and h.je < 3:
                    if rng.random() < 0.55: h.js += 1
                    else: h.je += 1
                h.mort = h.je >= 3
        morts += sum(1 for h in heros if h.mort)
        if r == "victoire": pvfin.append(sum(max(0, h.pv) for h in heros) / sum(h.pvmax for h in heros))
        rounds.append(c.rounds); tours_joueur.append(c.rounds * len(heros))
    return dict(v=res["victoire"] / n, d=res["defaite"] / n, mort=morts / (n * len(nom_heros)),
                pv=statistics.mean(pvfin) if pvfin else 0, rounds=statistics.mean(rounds), tours=statistics.mean(tours_joueur))


def main():
    print("== A. Tranche J1 : un heros seul (niveau de jeu 1 = D&D 1 ; niveau 6 a 10 = D&D 2) ==")
    print(f"{'Heros':10} {'Rencontre':22} {'jauge':>6} {'bande':12} {'victoire':>8} {'mort/heros':>10} {'PV restants':>11} {'rounds':>6}")
    cas = [("G", 1, [("loup", 2)]), ("G", 1, [("gobelin", 3)]), ("G", 1, [("orc", 1)]), ("G", 1, [("squelette", 2)]),
           ("G", 1, [("zombie", 2)]), ("G", 1, [("araignee", 1)]), ("G", 1, [("hobgobelin", 2)]), ("G", 1, [("loup", 4)]),
           ("M", 1, [("loup", 2)]), ("M", 1, [("gobelin", 3)]), ("M", 1, [("zombie", 2)]),
           ("G", 2, [("gobelin", 4), ("hobgobelin", 1)]), ("G", 2, [("ogre", 1)]), ("M", 2, [("gobelin", 4)]), ("G", 2, [("loup", 4)])]
    for h, niv, compo in cas:
        r = scenario(h, niv, compo)
        j = jauge(niv, len(h), compo)
        txt = " + ".join(f"{k} {n}" for n, k in compo)
        print(f"{h + ' D&D' + str(niv):10} {txt:22} {j:6.2f} {bande(j):12} {r['v']:8.0%} {r['mort']:10.0%} {r['pv']:11.0%} {r['rounds']:6.1f}")

    print("\n== B. Groupe de 4 (Guerrier, Magicien, Clerc, Roublard), D&D 1 puis 2 ==")
    print(f"{'Niv':4} {'Rencontre':28} {'jauge':>6} {'bande':12} {'victoire':>8} {'mort/heros':>10} {'PV restants':>11} {'tours joueur':>12}")
    cas4 = [(1, [("loup", 4)]), (1, [("gobelin", 6)]), (1, [("orc", 3)]), (1, [("hobgobelin", 4)]), (1, [("zombie", 5)]),
            (1, [("ogre", 1)]), (1, [("gobelin", 4), ("hobgobelin", 1)]), (2, [("ogre", 1), ("orc", 2)]),
            (2, [("gobelin", 8), ("hobgobelin", 2)]), (2, [("araignee", 3)])]
    for niv, compo in cas4:
        r = scenario("GMCR", niv, compo)
        j = jauge(niv, 4, compo)
        txt = " + ".join(f"{k} {n}" for n, k in compo)
        print(f"{niv:<4} {txt:28} {j:6.2f} {bande(j):12} {r['v']:8.0%} {r['mort']:10.0%} {r['pv']:11.0%} {r['tours']:12.1f}")

    print("\n== C. La jauge est-elle un verdict ? Meme jauge, issues differentes (4 heros D&D 1) ==")
    tests = []
    for compo in ([("ogre", 1)], [("loup", 4)], [("gobelin", 6)], [("orc", 3)], [("zombie", 6)], [("hobgobelin", 3)],
                  [("araignee", 2)], [("squelette", 6)], [("loup", 6)], [("orc", 2), ("gobelin", 2)]):
        j = jauge(1, 4, compo)
        r = scenario("GMCR", 1, compo, graine=7, n=300)
        tests.append((j, r["v"], r["mort"], compo))
    for j, v, mo, compo in sorted(tests):
        txt = " + ".join(f"{k} {n}" for n, k in compo)
        print(f"jauge {j:4.2f} ({bande(j):11}) {txt:24} victoire {v:4.0%}  mort/heros {mo:4.0%}")

    print("\n== D. Heros seul face a de petits groupes, et duo Guerrier + Magicien ==")
    for h, niv, compo in [("G", 1, [("loup", 1)]), ("G", 1, [("gobelin", 1)]), ("G", 1, [("gobelin", 2)]), ("G", 1, [("zombie", 1)]),
                          ("M", 1, [("gobelin", 1)]), ("G", 2, [("loup", 2)]), ("G", 2, [("gobelin", 3)]), ("M", 2, [("loup", 2)]),
                          ("GM", 1, [("loup", 2)]), ("GM", 1, [("gobelin", 3)]), ("GM", 2, [("loup", 4)])]:
        r = scenario(h, niv, compo); j = jauge(niv, len(h), compo)
        txt = " + ".join(f"{k} {n}" for n, k in compo)
        print(f"{h + ' D&D' + str(niv):10} {txt:22} jauge {j:4.2f} victoire {r['v']:4.0%} mort/heros {r['mort']:4.0%} rounds {r['rounds']:4.1f}")

    print("\n== E. Poids du moral : memes combats sans test de moral ==")
    Combat.moral = lambda self, camp, chef=False: None
    for h, compo in [("GMCR", [("loup", 6)]), ("GMCR", [("gobelin", 6)]), ("GMCR", [("orc", 3)]), ("G", [("loup", 2)])]:
        r = scenario(h, 1, compo, graine=7, n=300)
        txt = " + ".join(f"{k} {n}" for n, k in compo)
        print(f"{h:5} D&D1 {txt:12} sans moral : victoire {r['v']:4.0%} mort/heros {r['mort']:4.0%}")


if __name__ == "__main__":
    main()
