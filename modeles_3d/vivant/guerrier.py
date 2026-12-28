"""Le Guerrier d'Alexandre (la peinture en pied) : mailles, acier, echarpe et cape rouges."""
from gestes import *

HERO = {**HOMME, "macrodetails/proportions/male-young-maxmuscle-averageweight-idealproportions": .5, "torso/torso-scale-horiz-incr": .25,
    "chin/chin-width-incr": .3, "chin/chin-bones-incr": .3}
ROUGE = C("8a3230")


def bas_de_jupe(p, t, th):
    """Le liseré rouge du bas et de la fente."""
    bord = (t > .80) | (np.abs(th) < .30 * (t - .12))
    return np.where(bord[:, None], patine(p, ROUGE * .75, 14, .2), 1.)


def habille():
    a = Atelier("guerrier", HERO)
    a.mailles()
    a.pantalon(C("53453a"))
    a.bottes(C("56463e"), C("6b5038"))
    a.genouilleres()
    a.mains(CUIRF)
    a.avant_bras("r", ACIER, "acier")
    a.avant_bras("l", C("6a4631"), "cuir", .009)
    a.coude("r", CUIRF)
    a.coude("l", C("7c2a28"))
    a.epaulieres()
    a.ceinture("ceinture0", TAILLE + .012, (0, .0), .008, .021, boucle=C("b9b3a2"))
    a.ceinture("ceinture1", TAILLE - .03, (-.22, .1), .014, .016)
    a.bourse()
    a.baudrier()
    a.echarpe(ROUGE)
    a.fibule()
    a.tete("visage_guerrier.png", [[478, 173], [541, 173], [517, 213], [506, 241], [499, 287], [403, 187]], C("d39a78"))
    a.cheveux(C("6b452b"))
    a.epee()
    a.javelot()
    a.ecu()
    a.jupe("jupe", bas_de_jupe, mat="mailles")
    a.cape(ROUGE * .92)
    return a.pret()
