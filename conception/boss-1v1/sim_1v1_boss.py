"""Simulation v2 du mode 1 contre 1 contre le boss (Propose), apres les retours d'Alexandre.

Changements v2 :
- Le boss ne chasse pas les heros : il va ravager la zone la plus riche et detruit ce qui rend
  le joueur plus fort (1 batiment ou mine par tour, jusqu'a 3 tours), sans jamais suivre un groupe.
- Seule la mort du heros principal elimine. Prendre la capitale = gros malus (le vainqueur prend
  la ville, le perdant continue avec ses heros seuls).
- Le boss tue un joueur -> l'autre gagne aussitot (dernier survivant).
- Trahison : le boss recupere tous ses PV et entre en fureur contre le traitre (seule fois ou il
  chasse un heros). Si la victime est morte, le traitre ne gagne qu'apres la fureur.

Unites : jauge en points (fil Progression). Force F = racine(points). Chance r^G/(1+r^G), G = 8.
"""
import random, math
from collections import Counter

REF = [(0, 75), (10, 1400), (20, 4200), (25, 4750), (30, 5350), (40, 6850), (50, 7850), (60, 8800)]


def ref_points(t):
    for (t0, p0), (t1, p1) in zip(REF, REF[1:]):
        if t <= t1:
            return p0 + (p1 - p0) * (t - t0) / (t1 - t0)
    return REF[-1][1]


PARAM = dict(
    G=8.0, T_MAX=60, WAKE=(22, 28),
    BOSS_K=0.66, BOSS_MIN=2.0, BOSS_CAP=0.80,
    TRAVEL=3, RAVAGE=3, SLEEP=2,
    LOSS_WALL=0.04, LOSS_OPEN=0.07,        # puissance detruite par tour de ravage (batiment, mine...)
    WALL_P=0.5,                            # part des joueurs qui ont une muraille au reveil
    DEFEND_P=0.30, DEFEND_BONUS=1.35, DEFEND_DEATH=0.25,   # repousser seul (murs, soldats)
    CAUGHT=0.08, CAUGHT_DEATH=0.40,        # heros surpris sur un chantier en ravage
    RAID_JOINT=0.60,                       # chance de combattre ensemble quand le boss est dans une zone
    DUEL_H0=0.035, PREWAKE=0.25, PASSIVE=0.7, S_AGGR=1.6, DEF_ADV=1.10, RAID_X=2.0,
    P_KILL=0.55,                           # duel gagne : heros principal tue (sinon capitale prise)
    CAP_LOSS=0.55, CAP_GAIN=1.15,
    PACT_TRY=0.55, DISCOVER_HINT=0.45, DISCOVER_FLAG=0.30,
    JOINT_ENGAGE=0.25, COORD=(0.80, 1.00), JOINT_DEATH=0.05, GUARD=0.9,
    BETRAY_BASE=0.5, BETRAY_WOUND=2.0, BETRAY_P=0.5, SURPRISE=1.5, BETRAY_KILL=0.55,
    FURY=5, FURY_HAZ=0.3, FURY_DEATH=0.6, VENGEANCE=1.10,
    SOLO_KILL_REWARD=1.25, V_SHARED=0.5, REIGN=True, REPEL_FLEE=2,
)
STRATS = ["C", "T", "S"]


def pwin(a, b, G):
    if b <= 0: return 1.0
    if a <= 0: return 0.0
    r = (a / b) ** G
    return r / (1 + r)


class Player:
    def __init__(s, rng, strat, prm):
        s.strat = strat
        s.a = math.exp(rng.gauss(0, 0.20))
        s.att = rng.betavariate(4, 2)
        s.aggr = rng.uniform(0.6, 1.4)
        s.wall = rng.random() < prm["WALL_P"]
        s.town = True
        s.knows = False
        s.dmg = 1.0
        s.alive = True
        s.vengeance = False

    def F(s, t):
        return math.sqrt(ref_points(t) * s.a) * s.dmg


def boss_points(F0, F1, prm):
    s = (F0 + F1) ** 2
    b = max(prm["BOSS_K"] * s, prm["BOSS_MIN"] * max(F0, F1) ** 2)
    return min(b, prm["BOSS_CAP"] * s)


def game(rng, strats, regime="public", prm=PARAM):
    G = prm["G"]
    pl = [Player(rng, strats[i], prm) for i in range(2)]
    if regime == "public":
        for p in pl: p.knows = True
    W = rng.randint(*prm["WAKE"])
    st = dict(fled=0, raids=0, pacts=0, betray=0, joint=0, captures=0, repels=0)
    boss_alive, bossF, wound = True, 0.0, 1.0
    phase, phase_t, target = "sleep", 0, None
    pact, betrayed, traitor = False, False, None
    fury = 0                 # tours de fureur restants contre le traitre
    pending_win = None       # traitre qui a tue sa victime : gagne a la fin de la fureur
    wakeF = None

    def out(cat, winner, t):
        d = dict(cat=cat, winner=winner, t=t, W=W, wakeF=wakeF)
        d.update(st)
        return d

    def richest():
        v = [(p.a * (1.0 if p.town else 0.35) * math.exp(rng.gauss(0, 0.3))) if p.alive else -1 for p in pl]
        return 0 if v[0] >= v[1] else 1

    def kill(i, t, cause):
        """Le heros principal du joueur i meurt. Renvoie le resultat de fin de partie."""
        pl[i].alive = False
        o = 1 - i
        if not pl[o].alive:
            return out("boss", None, t)
        if cause == "boss":
            if betrayed and o == traitor and fury > 0:
                nonlocal pending_win
                pending_win = o
                return None   # le traitre doit encore survivre a la fureur
            return out("trahison" if betrayed else "survivant", o, t)
        return out("trahison" if betrayed else "duel", o, t)

    for t in range(1, prm["T_MAX"] + 1):
        for p in pl:
            p.dmg = min(1.0, p.dmg + 0.06)

        # --- fureur du dragon contre le traitre ---
        if fury > 0 and boss_alive:
            p = pl[traitor]
            if rng.random() < prm["FURY_HAZ"] * (1.5 - p.att):
                if rng.random() < pwin(p.F(t), bossF, G):
                    boss_alive = False; p.a *= prm["SOLO_KILL_REWARD"]
                elif rng.random() < prm["FURY_DEATH"]:
                    r = kill(traitor, t, "boss")
                    if r: return r
                    return out("boss", None, t)
                else:
                    p.dmg *= 0.5
            fury -= 1
            if (fury == 0 or not boss_alive) and pending_win is not None:
                return out("trahison", pending_win, t)
            if pending_win is not None:
                continue

        # --- reveil et mue ---
        if t == W:
            F0, F1 = pl[0].F(t), pl[1].F(t)
            bossF = math.sqrt(boss_points(F0, F1, prm))
            wakeF = (F0, F1, bossF)
            phase, phase_t = "travel", 0
            target = richest()
            if regime == "secret":
                for p in pl:
                    p.knows = rng.random() < prm["DISCOVER_HINT"]
        if t > W and boss_alive:
            if (t - W) % 4 == 0:
                F0 = math.sqrt(ref_points(t) * pl[0].a); F1 = math.sqrt(ref_points(t) * pl[1].a)
                bossF = max(bossF, math.sqrt(boss_points(F0, F1, prm)))
            wound = min(1.0, wound + 0.05)

        # --- pacte ---
        if t >= W and boss_alive and not pact and not betrayed:
            for i in range(2):
                o = pl[1 - i]
                if o.knows and o.strat in ("C", "T") and not pl[i].knows and rng.random() < prm["DISCOVER_FLAG"]:
                    pl[i].knows = True
            if all(p.knows and p.strat in ("C", "T") for p in pl) and rng.random() < prm["PACT_TRY"]:
                pact = True; st["pacts"] += 1

        # --- trahison ---
        if pact:
            for i in range(2):
                p, o = pl[i], pl[1 - i]
                if p.strat != "T":
                    continue
                opp = prm["BETRAY_BASE"]
                if wound < 0.9: opp += prm["BETRAY_WOUND"]
                if p.F(t) > o.F(t): opp += 0.5
                if o.dmg < 0.8: opp += 0.7
                if rng.random() < prm["BETRAY_P"] * opp / 2:
                    pact, betrayed, traitor = False, True, i
                    st["betray"] += 1
                    o.vengeance = True
                    wound = 1.0                 # le serment brise nourrit le dragon
                    fury = prm["FURY"]
                    sur = 1.0 if o.strat == "T" else prm["SURPRISE"]   # un traitre est sur ses gardes
                    if rng.random() < pwin(sur * p.F(t), o.F(t), G):
                        if rng.random() < prm["BETRAY_KILL"]:
                            o.alive = False
                            pending_win = i
                        else:
                            o.dmg *= 0.55
                    else:
                        p.dmg *= 0.7; o.dmg *= 0.85
                    break
            if pending_win is not None:
                continue

        # --- combat commun (au repaire, ou quand le boss ravage une zone) ---
        if pact and boss_alive:
            eng = prm["RAID_JOINT"] if phase == "ravage" else prm["JOINT_ENGAGE"]
            if rng.random() < eng:
                st["joint"] += 1
                c = [rng.uniform(*prm["COORD"]) * (prm["GUARD"] if pl[j].strat == "T" else 1.0) for j in range(2)]
                Fp = c[0] * pl[0].F(t) + c[1] * pl[1].F(t)
                if rng.random() < pwin(Fp, bossF * wound, G):
                    boss_alive = False
                    dead = []
                    for j, p in enumerate(pl):
                        p.dmg *= 0.7
                        if rng.random() < prm["JOINT_DEATH"]: dead.append(j)
                    if not dead:
                        return out("partagee", None, t)
                    if len(dead) == 2:
                        return out("boss", None, t)
                    return out("survivant", 1 - dead[0], t)
                else:
                    wound *= 0.7
                    if phase == "ravage":
                        phase, phase_t = "return", 0     # repousse
                    for j, p in enumerate(pl):
                        p.dmg *= 0.75
                        if rng.random() < prm["JOINT_DEATH"] * 1.2:
                            r = kill(j, t, "boss")
                            if r: return r
                    pact = pact and all(p.alive for p in pl)

        # --- cycle du boss : il va ravager la zone la plus riche ---
        if boss_alive and t >= W:
            phase_t += 1
            if phase == "travel" and phase_t >= prm["TRAVEL"]:
                phase, phase_t = "ravage", 0
                st["raids"] += 1
            elif phase == "ravage":
                p = pl[target]
                if p.alive:
                    # repousser seul ?
                    if not pact and rng.random() < prm["DEFEND_P"]:
                        bonus = prm["DEFEND_BONUS"] * (1.15 if p.wall else 1.0)
                        if rng.random() < pwin(bonus * p.F(t), bossF * wound * 0.75, G):
                            st["repels"] += 1; wound *= 0.8
                            if prm["REPEL_FLEE"] and st["repels"] >= prm["REPEL_FLEE"]:
                                boss_alive = False; st["fled"] = 1     # le dragon quitte la carte
                            phase, phase_t = "return", 0
                        else:
                            p.dmg *= 0.6
                            if rng.random() < prm["DEFEND_DEATH"]:
                                r = kill(target, t, "boss")
                                if r: return r
                    elif rng.random() < prm["CAUGHT"] * (1 - p.att):
                        p.dmg *= 0.6
                        if rng.random() < prm["CAUGHT_DEATH"]:
                            r = kill(target, t, "boss")
                            if r: return r
                    if phase == "ravage":
                        p.a *= 1 - (prm["LOSS_WALL"] if p.wall else prm["LOSS_OPEN"])
                if phase == "ravage" and phase_t >= prm["RAVAGE"]:
                    phase, phase_t = "return", 0
            elif phase == "return" and phase_t >= prm["TRAVEL"]:
                phase, phase_t = "sleep", 0
            elif phase == "sleep" and phase_t >= prm["SLEEP"]:
                phase, phase_t = "travel", 0
                target = richest()

        # --- duel ---
        if not pact:
            for i in range(2):
                p, o = pl[i], pl[1 - i]
                if not (p.alive and o.alive): continue
                h = prm["DUEL_H0"] * p.aggr * (t / 30) ** 0.5
                if t < W: h *= prm["PREWAKE"]
                # hors pacte, tout le monde joue le duel de la meme facon : on frappe quand on a l'avantage
                h *= prm["S_AGGR"] if (p.F(t) >= o.F(t) or o.dmg < 0.85) else 0.3
                if boss_alive and t >= W and phase == "ravage" and target == 1 - i:
                    h *= prm["RAID_X"]
                if rng.random() < h:
                    fa = p.F(t) * (prm["VENGEANCE"] if p.vengeance else 1)
                    fo = o.F(t) * prm["DEF_ADV"]
                    w, l = (i, 1 - i) if rng.random() < pwin(fa, fo, G) else (1 - i, i)
                    if rng.random() < prm["P_KILL"] or not pl[l].town:
                        r = kill(l, t, "duel")
                        if r: return r
                    else:
                        pl[l].town = False; pl[l].a *= prm["CAP_LOSS"]; pl[l].dmg *= 0.8
                        pl[w].a *= prm["CAP_GAIN"]; st["captures"] += 1
                    break

    if boss_alive and prm["REIGN"]:
        return out("boss", None, prm["T_MAX"])     # le dragon regne : personne ne gagne
    F0, F1 = pl[0].F(prm["T_MAX"]), pl[1].F(prm["T_MAX"])
    win = (0 if F0 >= F1 else 1) if pl[0].alive and pl[1].alive else (0 if pl[0].alive else 1)
    return out("trahison" if betrayed else "chrono", win, prm["T_MAX"])


def payoff(res, i, v):
    if res["cat"] == "partagee": return v
    if res["cat"] == "boss": return 0.0
    return 1.0 if res["winner"] == i else 0.0


def matrix(n=8000, regime="public", prm=PARAM, seed=1):
    rng = random.Random(seed)
    M = {}
    for a in STRATS:
        for b in STRATS:
            M[(a, b)] = sum(payoff(game(rng, (a, b), regime, prm), 0, prm["V_SHARED"]) for _ in range(n)) / n
    return M


def endings(mix, n=30000, regime="public", prm=PARAM, seed=2):
    rng = random.Random(seed)
    c = Counter(); res = []
    for _ in range(n):
        a = rng.choices(STRATS, [mix[s] for s in STRATS])[0]
        b = rng.choices(STRATS, [mix[s] for s in STRATS])[0]
        r = game(rng, (a, b), regime, prm)
        c[r["cat"]] += 1; res.append(r)
    return {k: c[k] / n for k in c}, res
