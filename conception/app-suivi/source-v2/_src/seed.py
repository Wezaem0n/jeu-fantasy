import json
NOW = '2026-12-14T06:45:00Z'
V = '2026-12-14'
TH = 'https://claude.ai/code/project/chan_01XPvmBLVvKTkbu4gG7CShkG?thread='
T = {'00': TH + 'cmsg_01XPvmBLVvKTkbu4gG7CShkG7JEDaVWvyaPcNPPZXqDRrw', '01': TH + 'cmsg_01XPvmBLVvKTkbu4gG7CShkGK2MiHXuUiSpjHAgA2gQGcq',
     '02': TH + 'cmsg_01XPvmBLVvKTkbu4gG7CShkGHDDmyuyLXqg3Dtf8M1UmyM', '03': TH + 'cmsg_01XPvmBLVvKTkbu4gG7CShkGFV73gWSB7r6mAqMVNfkXNw',
     '04': TH + 'cmsg_01XPvmBLVvKTkbu4gG7CShkGTSmiFm3Be37njvQMrk6v3M', '05': TH + 'cmsg_01XPvmBLVvKTkbu4gG7CShkGB7C2ig87gyjFUTvbwSa4HY',
     '06': TH + 'cmsg_01XPvmBLVvKTkbu4gG7CShkGTXzE3yq79btbyURmgHgJDz'}
REPO = 'https://github.com/Wezaem0n/jeu-fantasy/pull/'
RDOC = 'https://claude.ai/artifact/28Z5TEfvSDwXYQ7WGh1kPm'
pr = lambda *n: [{'l': f'PR #{k} fusionnée', 'url': REPO + str(k)} for k in n]
S = {}
def add(i, **k):
    k.setdefault('maj', NOW); k.setdefault('verif', V); k.setdefault('qualite', 'verifie')
    S[i] = k

# ---- état global
S['_etat'] = {'etape': 'Tranche jouable J1 et moteur de combat', 'etape_id': 'J-J1', 'etat_general': 'Conception avancée, code actif, fil technique en pause',
              'etat': "La conception continue dans les fils [01] à [05]. Le code avance par petites PR fusionnées dans main (29 PR, 348 tests verts au dernier relevé). Le fil technique [06] est en pause depuis le 14 décembre à 6 h 56 à ta demande, et plusieurs choix de la Progression attendent ton arbitrage.",
              'maj': NOW, 'verif': V}
# ---- PR
P = [(1,'Prototype de carte hexagonale : biomes, héros et caméra','2026-12-01'),(2,"Socle de J1 : hasard, fiches de l'app, horloge, sauvegarde, création du héros et moteur de combat",'2026-12-01'),(3,'J1 : progression des héros et sauvegarde continue','2026-12-09'),(4,'Plan de combat selon le type de case','2026-12-09'),(5,'Donjon : portes, couloirs, fosses ; Bouclier, Sommeil et grimoire du Magicien','2026-12-09'),(6,"Armure de mage, écran du repos long, concentration et réveil",'2026-12-10'),(7,'Écarts relevés par [01] et jauge R15 de [03]','2026-12-10'),(8,"Combat aux rangs 5 et 10 : Attaque supplémentaire, grimoire, sorts à jet d'attaque",'2026-12-10'),(9,'Inventaire R11 et dons de palier','2026-12-10'),(10,'Écrans Inventaire et Dons de palier','2026-12-10'),(11,'Objets de base et trésor de [05]','2026-12-10'),(12,'Compagnons à la solde ou à la part','2026-12-10'),(13,'Roublard V1 et recettes de capacités de [02]','2026-12-10'),(14,'Clerc, Rôdeur et Occultiste V1 : soins et renforts de sort','2026-12-10'),(15,'Repos : PV, dés de vie et charges (écarts E1 à E3)','2026-12-10'),(16,'Rations, épuisement et XP de combat ×2 (écarts E4 et E5)','2026-12-14'),(17,'Marche : attendre et garder ses points devant une case trop chère','2026-12-14'),(18,'Vision, lieux cachés, Explorer et Fourrager (écarts E6 et E9)','2026-12-14'),(19,'Errants, agressifs de jour et repos interrompu (écart E7)','2026-12-14'),(20,"Niveau normal du jour et conseil d'entrée d'anneau",'2026-12-14'),(21,"Classes en D&D 2024 jusqu'au niveau D&D 10",'2026-12-14'),(22,'Trésor chiffré et objets magiques de [05]','2026-12-14'),(23,"Import de l'export du 14 décembre (capacités 2024)",'2026-12-14'),(24,'Cas de test de progression de [03]','2026-12-14'),(25,"Banc d'essai des combats de test de [02]",'2026-12-14'),(26,'Pouvoirs des monstres de [02]','2026-12-14'),(27,'Combats de test de [02] : archers, Marque du chasseur, allonge','2026-12-14'),(28,"Profils d'IA des monstres de [02]",'2026-12-14'),(29,'Options de la Progression de [03] en drapeaux A, B ou C','2026-12-14')]
S['_prs'] = {'liste': [{'n': n, 't': t, 'fusion': d} for n, t, d in P], 'releve': V, 'derniere': '2026-12-14', 'tests': '348', 'branche': 'main',
             'resume': '29 PR fusionnées dans main ; 348 tests verts annoncés par [06] après les PR #27 et #28.',
             'note': "Les dates de fusion et la liste viennent de GitHub (relevé du 14 décembre). Le nombre de tests vient des comptes rendus de [06] : il n'a pas été relancé ici. La PR #29 n'annonce pas de nouveau total."}
# ---- jalons (avancement réel de l'implémentation)
add('J-CONCEPTION', type='jalon', ordre=1, titre='Règles et conception', resume='Règles, contenu et choix de la V1, répartis entre les fils [00] à [05].', fil='00', dev='encours', importance=1,
    source='Étapes du projet (app) et document Règles du jeu, révision 218', url=RDOC, lien='regles',
    detail="Conception en cours : sur 278 règles relevées dans le document de référence, 83 sont Validées. Ce jalon suit le travail de conception, pas le code.")
add('J-CARTE', type='jalon', ordre=2, titre='Prototype de carte et déplacements', resume='Carte hexagonale, biomes, héros et caméra.', fil='06', dev='termine', importance=2,
    source='PR #1 fusionnée le 1er décembre', url=REPO + '1', preuves=pr(1), lien='dev')
add('J-J1', type='jalon', ordre=3, titre='Tranche jouable J1', resume='Carte 30×30, un héros, un donjon, une quête, sauvegarde.', fil='06', dev='averifier', importance=1, rang=None,
    source='PR #2 et #3 ([06]) ; Étapes du projet', url=REPO + '3', preuves=pr(2, 3), qualite='averifier', lien='dev',
    detail="Les PR #2 et #3 annoncent les 9 étapes de J1, la quête de [04] et une sauvegarde testée sur une partie complète (9 décembre). Aucun message ne déclare J1 terminée et la case reste décochée dans les étapes du projet : statut à confirmer.")
add('J-COMBAT', type='jalon', ordre=4, titre='Combat au tour par tour', resume="Moteur, écran minimal, sorts, capacités, lumière, pouvoirs des monstres.", fil='06', dev='encours', importance=1,
    source='PR #2, #4 à #8, #13, #14, #25 à #28', url=REPO + '28', preuves=pr(2, 4, 8, 14, 26, 28), lien='dev',
    detail="Moteur et écran minimal en place ; sorts et capacités des 6 classes V1 de base ; banc d'essai des 33 combats de test de [02] (8 dans la tolérance au dernier relevé). Beaucoup de valeurs restent Provisoires.")
add('J-PERSOS', type='jalon', ordre=5, titre='Personnages, progression et inventaire', resume='Progression, inventaire R11, dons de palier, classes D&D 2024.', fil='06', dev='encours', importance=2,
    source='PR #3, #9, #10, #21, #24, #29', url=REPO + '29', preuves=pr(9, 10, 21, 24, 29), lien='dev')
add('J-IA', type='jalon', ordre=6, titre='IA des monstres', resume='Profils de [02] : achever, rôle, cibles, moral, repli.', fil='06', dev='encours', importance=2,
    source='PR #28 fusionnée le 14 décembre', url=REPO + '28', preuves=pr(28), lien='dev',
    detail="Reste à coder dans les profils : engagement, poursuite, protection, reddition, repaire, suite d'une victoire.")
add('J-VILLE', type='jalon', ordre=7, titre='Ville et base', resume='Bâtiments, fabrication, raids, commerce de la ville V1.', fil='06', dev='afaire', importance=2,
    source="File de [06] (PR #9) ; marchand et compagnons déjà codés (PR #11, #12)", url=REPO + '12', preuves=pr(11, 12), lien='dev',
    detail="La ville V1 de [05] est dans la file de [06]. Seuls le marchand, le trésor et les compagnons sont codés.")
add('J-CONTENU', type='jalon', ordre=8, titre='Contenu du jeu', resume='Saisir les données à partir des fiches.', fil='06', dev='encours', importance=3, qualite='nonverifie',
    source="PR #2 (importeur des fiches) et #23 (import du 14 décembre)", url=REPO + '23', preuves=pr(2, 23), lien='dev')
add('J-GRAPH', type='jalon', ordre=9, titre='Graphismes et son', resume='Sprites, tuiles, interface, musique et effets.', dev='afaire', importance=3, source='Étapes du projet (app)', lien='projet')
add('J-MODES', type='jalon', ordre=10, titre='Modes de jeu', resume="D'abord le solo avec quêtes, puis le 1 contre 1.", dev='afaire', importance=3, source='Étapes du projet (app)', lien='projet')
add('J-SORTIE', type='jalon', ordre=11, titre='Tests, équilibrage et sortie', resume='Régler les valeurs, sortir, suivre en patchs.', dev='afaire', importance=3, source='Étapes du projet (app)', lien='projet')
# ---- tâches
add('T-06-MESURE', type='tache', titre="Mesurer les 33 combats de test avec les profils d'IA", resume='Arrêtée à 11 sur 33, rapport des écarts pour [02].', fil='06', dev='bloque', importance=1, rang=1,
    source="[06], 14 décembre 6 h 56 : en pause à la demande d'Alexandre", url=T['06'],
    detail="Bloquée par la pause du fil [06]. Les réponses de [02] (fin de rang, paquetages, T05 à T07, T21, T24, T29) attendent ce nouveau passage.")
add('T-02-ECARTS', type='tache', titre='Analyser les écarts des combats de test', resume='T05 à T07, T21, T24 (minimum de dégâts), T29.', fil='02', dev='bloque', importance=1, deps=['T-06-MESURE'],
    source='[02] → [06], 14 décembre 6 h 03', url=T['02'])
add('T-06-AFFINITE', type='tache', titre='Affinité des compagnons', resume='Code et 7 tests sur la branche, suite complète et fusion à faire.', fil='06', dev='encours', importance=2, rang=3,
    source="[06], 14 décembre 6 h 56", url=T['06'], detail="En pause. Non fusionnée : ne pas la compter comme terminée.")
add('T-06-FILE', type='tache', titre='Suite de la file technique', resume='Bonus de solde, voyages et saisons, écrans de fin de journée et de montée de niveau, ville V1.', fil='06', dev='afaire', importance=2,
    source='[06], 14 décembre 6 h 56', url=T['06'], deps=['T-06-AFFINITE'])
add('T-06-PROFILS', type='tache', titre="Compléter les profils d'IA", resume='Engagement, poursuite, protection, reddition, repaire, après victoire.', fil='06', dev='afaire', importance=2,
    source='[06] → [00], 14 décembre 6 h 35', url=T['00'])
add('T-03-DRAPEAUX', type='tache', titre='Coder les 11 points ouverts de la Progression en options A, B ou C', resume='Option A par défaut, une lettre à changer quand tu tranches.', fil='06', dev='termine', importance=2,
    source='PR #29 fusionnée le 14 décembre', url=REPO + '29', preuves=pr(29), regle='propose', provisoire=True,
    detail="Codés : courbe, sources d'XP, XP selon la difficulté, arrivée des compagnons, prix de résurrection, prime, dons de palier, murs. Restent à faire : niveaux B et C, jauge, histoires.")
add('T-03-RESTE', type='tache', titre='Progression : niveaux B et C, jauge, histoires', resume='Points 1, 5 et 6 : drapeau lu seulement.', fil='06', dev='afaire', importance=3, deps=['T-03-DRAPEAUX'],
    source='[06] → [00], 14 décembre 6 h 48', url=T['00'])
add('T-00-REPORT', type='tache', titre='Reporter les dernières décisions dans les documents', resume='Tâche de [00] ; D3 attendait ta réponse au 1er décembre.', fil='00', dev='averifier', importance=2, rang=2, qualite='averifier',
    source='Étapes du projet (app), note du 1er décembre', url=T['00'],
    detail="L'état de D3 depuis le 1er décembre n'a pas été retrouvé dans les messages relus. Le fil [00] est arrêté (limite d'usage atteinte le 14 décembre à 3 h 28).")
# ---- décisions validées (sources relues)
add('D-1201-D1', type='decision', titre='Difficulté : Héroïque par défaut, Récit en option', fil='00', regle='valide', date='2026-12-01', source='Étapes du projet : D1 tranchée le 1er décembre', lien='regles')
add('D-1201-D2', type='decision', titre='Grille de combat en carrés', fil='00', regle='valide', date='2026-12-01', source='Étapes du projet : D2 tranchée le 1er décembre', lien='regles')
add('D-1201-D4', type='decision', titre='12 monstres D4 à choisir, en V1', fil='05', regle='valide', date='2026-12-01', source='Étapes du projet et Règles du jeu (« Validé (D4, 1er décembre) »)', url=RDOC, lien='regles')
add('D-1209-FUSION', type='decision', titre='Les PR sont fusionnées sans attendre ta relecture', fil='06', regle='valide', date='2026-12-09', source="Étapes du projet : accord d'Alexandre du 9 décembre", lien='dev')
add('D-Q1-CASE', type='decision', titre='Devant une case trop chère, le groupe attend et garde ses points', fil='01', regle='valide', date='2026-12-13', source='[01], 14 décembre 1 h 07 : « J\'ai reporté ta décision sur Q1 »', url=T['01'], preuves=pr(17), qualite='nonverifie',
    detail="Date exacte de ta réponse non retrouvée : avant le 14 décembre. Codée dans la PR #17.")
add('D-2024', type='decision', titre='Classes V1 en D&D 2024', fil='03', regle='valide', date='2026-12-13', source='[03], 14 décembre 1 h 09 : « comme tu l\'as choisi »', url=T['03'], preuves=pr(21), qualite='nonverifie',
    detail="Le choix est le tien ; les tables qui en découlent (100 niveaux, écran de montée de niveau) restent Provisoires.")
add('D-REPOS', type='decision', titre='Repos joué action par action, repos interrompu', fil='01', regle='valide', date='2026-12-13', source='Étapes du projet (PR #18 et #19, « Validé »)', preuves=pr(19), qualite='nonverifie')
add('D-VIE', type='decision', titre='Une seule vie pour le héros', fil='03', regle='valide', date='2026-12-01', source='Étapes du projet ([03] : « une seule vie Validée »)', qualite='nonverifie')
add('D-1214-PAUSE', type='decision', titre='Mettre le fil technique [06] en pause', fil='06', regle='valide', date='2026-12-14', source="Ton message « pause » dans [06], 14 décembre 6 h 56", url=T['06'], deps=[])
# ---- questions et propositions
add('Q-01-XP2', type='question', arbitrage=True, titre="Doubler l'XP de combat en gardant le partage ?", resume='Recommandé par [01] ; ×2 est déjà codé en Provisoire.', fil='01', regle='propose', provisoire=True, importance=1, etat='ouvert',
    source='[01], 14 décembre 1 h 07 (Q2)', url=T['01'], preuves=pr(16))
add('Q-03-PLAFOND', type='question', arbitrage=True, titre='Comment plafonner la V1 plus bas ?', resume='3 lectures préparées ; [03] recommande de limiter les sorts au niveau 5.', fil='03', regle='propose', importance=1, etat='ouvert',
    source='[03], 14 décembre 1 h 09 ; carte posée par [00]', url=T['03'], detail="Les sorts sont déjà plafonnés au niveau 5 dans le code, en Provisoire (PR #24).", preuves=pr(24))
add('Q-03-OPTIONS', type='question', arbitrage=True, titre='Trancher les 11 points ouverts de la Progression', resume='Option A appliquée par défaut, rien n\'est Validé.', fil='03', regle='propose', provisoire=True, importance=2, etat='ouvert',
    source='[06] → [00], 14 décembre 6 h 48', url=T['00'], deps=['T-03-DRAPEAUX'])
add('Q-04-FINALE', type='question', arbitrage=True, titre='Fenêtres de tension et finale', resume='Fenêtres élargies et finale à chances égales entre les 3 invasions V1.', fil='04', regle='adecider', importance=2, etat='ouvert',
    source='[04], 14 décembre 1 h 02 ; Règles du jeu (seule règle « À décider »)', url=T['04'],
    detail="Le document signale aussi que La faille est citée comme finale possible alors qu'elle n'est pas une invasion V1.")
add('Q-00-D3', type='question', arbitrage=True, titre='Décision D3 du plan directeur', resume='En attente au 1er décembre ; état actuel non retrouvé.', fil='00', regle='adecider', importance=3, etat='ouvert', qualite='averifier',
    source='Étapes du projet, note du 1er décembre', url='https://claude.ai/artifact/PugfctUAQ7wnxeGPpZPeKz')
add('Q-STATUT-PROV', type='question', arbitrage=True, titre="Que devient le statut « Provisoire » ?", resume="21 règles du document l'utilisent, mais il n'est pas dans tes 4 statuts.", fil='principal', regle='adecider', importance=2, etat='ouvert', qualite='aarbitrer',
    source='Document Règles du jeu (révision 218) et ta consigne du 14 décembre', url=RDOC,
    infos=[{'texte': "Statuts des règles : Validé, D&D, Proposé, À décider.", 'source': "Ta consigne de refonte de l'app", 'date': '2026-12-14'},
           {'texte': "« Provisoire » sert pour une valeur codée en attendant ta décision ; 21 règles le portent, mais la légende du document ne le définit pas.", 'source': 'Règles du jeu, révision 218 ; fiches de lancement des fils', 'date': '2026-11-30'}],
    detail="En attendant ton choix, l'app affiche ces règles en « Proposé » avec la mention « provisoire ».")
add('Q-05-MARCHAND', type='question', titre='Le commerce ne coûte ni ordre ni action', resume='Partout où il y a un marchand ; stock renouvelé chaque semaine.', fil='05', regle='propose', importance=3, etat='ouvert',
    source='[05] et [01], 14 décembre 1 h 04', url=T['05'])
add('Q-04-TEXTES', type='question', titre='Textes des compagnons, des 11 conseils et des événements économiques', resume='Proposés, transmis à [00].', fil='04', regle='propose', importance=3, etat='ouvert', source='[04], 14 décembre 1 h 02', url=T['04'])
# ---- alertes
add('A-REGLES-COPIE', type='alerte', a_type='ancien', titre="La copie des règles de l'app était en retard sur le document", fil='principal', importance=1, etat='resolu', qualite='remplace',
    source="Comparaison du 14 décembre", url=RDOC,
    infos=[{'texte': "Copie dans l'app : 213 règles, 15 parties, 4 statuts.", 'source': "App de suivi", 'date': '2026-12-07'},
           {'texte': "Document Règles du jeu : 278 règles relevées dans 22 parties, dont 21 « Provisoire », mentions jusqu'au 14 décembre.", 'source': 'Règles du jeu, révision 218', 'date': '2026-12-14'}],
    resolution="Le document fait foi. Remplacé le 14 décembre par un relevé daté ; l'ancienne copie reste consultable en archive.")
add('A-J1', type='alerte', a_type='non_confirme', titre='La tranche J1 est-elle terminée ?', fil='06', importance=1, etat='ouvert', qualite='averifier', deps=['J-J1'],
    infos=[{'texte': "Tâche « Tranche jouable J1 » non cochée.", 'source': 'Étapes du projet (app)', 'date': '2026-12-01'},
           {'texte': "Les 9 étapes de J1, la quête et une sauvegarde testée sur une partie complète sont annoncées.", 'source': 'PR #3 ([06])', 'date': '2026-12-09'}],
    source='Étapes du projet et PR #3', url=REPO + '3', resolution="Aucune source ne déclare J1 terminée : statut « À vérifier » en attendant [06].")
add('A-ETAPES', type='alerte', a_type='ancien', titre="Les tâches de l'étape « Mécaniques » ne suivent plus le code", fil='06', importance=2, etat='ouvert', qualite='obsolete',
    infos=[{'texte': "Personnages et inventaire, IA des monstres : non cochés ; combat : « sorts du joueur à venir ».", 'source': 'Étapes du projet (app)', 'date': '2026-12-01'},
           {'texte': "Inventaire R11, sorts des classes V1 et profils d'IA fusionnés.", 'source': 'PR #9, #13, #14, #28', 'date': '2026-12-14'}],
    source='Étapes du projet et GitHub', url=REPO + '28', resolution="Les jalons du suivi remplacent cette liste ; elle reste visible dans Projet, vue d'origine.")
add('A-ENCOURS', type='alerte', a_type='ancien', titre="Le texte « En ce moment » date du 30 novembre", fil='principal', importance=3, etat='resolu', qualite='obsolete',
    infos=[{'texte': "« Le prototype de carte attend le Push. »", 'source': 'App, page Avancement', 'date': '2026-11-30'}, {'texte': 'Prototype fusionné dans main.', 'source': 'PR #1', 'date': '2026-12-01'}],
    source='App et GitHub', url=REPO + '1', resolution="Remplacé par la Synthèse ; le texte reste visible avec la mention « ancien ».")
add('A-POURCENT', type='alerte', a_type='verification', titre='Pourcentage global d\'avancement retiré', fil='principal', importance=2, etat='resolu', qualite='remplace',
    infos=[{'texte': "« Projet avancé à X % » : moyenne des 6 étapes, une tâche en cours comptant pour moitié.", 'source': 'App, avant refonte', 'date': '2026-12-14'}],
    source='Ta consigne du 14 décembre', resolution="Remplacé par trois mesures séparées et explicites : règles par statut, jalons par avancement, contenu par priorité.")
add('A-STATUT-PROV', type='alerte', a_type='contradiction', titre='Statut « Provisoire » hors des 4 statuts de règle', fil='principal', importance=2, etat='ouvert', qualite='aarbitrer', deps=['Q-STATUT-PROV'],
    source='Règles du jeu et ta consigne', url=RDOC, resolution="À arbitrer : voir la question correspondante.")
add('A-SOURCES', type='alerte', a_type='source_manquante', titre="Historiques des fils relus en partie seulement", fil='principal', importance=3, etat='ouvert', qualite='averifier',
    source='Refonte du 14 décembre', detail="Pour cette refonte : derniers messages des fils [00] à [06], document Règles du jeu, dépôt GitHub. Le chat principal et les historiques complets n'ont pas été relus : les décisions marquées « non vérifié récemment » peuvent avoir une date approximative.")
add('A-MALEFICE', type='alerte', a_type='verification', titre="L'Occultiste n'a plus Maléfice", fil='02', importance=3, etat='ouvert', qualite='averifier',
    source='[06] → [00], 14 décembre 6 h 35', url=T['00'],
    infos=[{'texte': "Les combats de test de [02] donnent Maléfice à l'Occultiste dès le niveau 1.", 'source': '[02] → [06]', 'date': '2026-12-14'},
           {'texte': "Le sort est hors SRD (licence WotC), absent du catalogue, retiré du kit.", 'source': '[06]', 'date': '2026-12-14'}],
    resolution="Question posée par [06] à [02]. Pas encore de réponse relue.")
add('A-REGLES-FINALE', type='alerte', a_type='contradiction', titre='La faille citée comme finale possible', fil='04', importance=3, etat='ouvert', qualite='aarbitrer', deps=['Q-04-FINALE'],
    source='Règles du jeu, partie « Les fenêtres de tension »', url=RDOC, resolution="Signalé par le document lui-même ; dépend de ta réponse sur la finale.")
add('A-MAJ', type='alerte', a_type='ancien', titre='« Mis à jour le 30 novembre (soir) » dans les repères du projet', fil='principal', importance=3, etat='resolu', qualite='obsolete',
    source='App, page Avancement', resolution="La date de mise à jour du suivi est maintenant affichée en tête de la Synthèse.")

J = [
 {'t': '2026-12-14T06:45:00Z', 'ref': '', 'titre': "Refonte de l'app : 7 rubriques, Synthèse, suivi et historique", 'avant': 'Avancement, Règles, Catalogue, Fiches', 'apres': 'Synthèse, Projet, Règles et décisions, Catalogue, Atelier, Développement, Historique et qualité', 'source': "Fil « Refondre l'app de suivi du jeu »", 'par': 'claude'},
 {'t': '2026-12-14T07:29:00Z', 'ref': 'A-REGLES-COPIE', 'titre': 'Règles : relevé du document (révision 218) à la place de la copie du 7 décembre', 'avant': '213 règles', 'apres': '278 règles', 'source': 'Règles du jeu', 'par': 'claude'},
 {'t': '2026-12-14T07:28:00Z', 'ref': 'A-POURCENT', 'titre': "Pourcentage global d'avancement retiré", 'avant': 'Projet avancé à X %', 'apres': '3 mesures séparées', 'source': 'Consigne du 14 décembre', 'par': 'claude'},
 {'t': '2026-12-14T06:56:00Z', 'ref': 'D-1214-PAUSE', 'titre': 'Fil [06] mis en pause', 'avant': 'En cours', 'apres': 'En pause', 'source': "Message d'Alexandre dans [06]", 'par': 'claude'},
 {'t': '2026-12-14T05:48:46Z', 'ref': 'T-03-DRAPEAUX', 'titre': 'PR #29 fusionnée : 11 points de la Progression en options A, B ou C', 'avant': 'À faire', 'apres': 'Terminé', 'source': 'GitHub', 'par': 'claude'},
 {'t': '2026-12-14T05:34:35Z', 'ref': 'J-IA', 'titre': "PR #28 fusionnée : profils d'IA des monstres", 'avant': 'À faire', 'apres': 'En cours', 'source': 'GitHub', 'par': 'claude'},
 {'t': '2026-12-14T05:24:31Z', 'ref': 'J-COMBAT', 'titre': 'PR #27 fusionnée : archers, Marque du chasseur, allonge (348 tests)', 'avant': '', 'apres': '', 'source': 'GitHub et [06]', 'par': 'claude'},
 {'t': '2026-12-14T01:07:00Z', 'ref': 'D-Q1-CASE', 'titre': 'Q1 reportée : le groupe attend devant une case trop chère', 'avant': 'Proposé', 'apres': 'Validé', 'source': '[01]', 'par': 'claude'},
 {'t': '2026-12-14T01:09:00Z', 'ref': 'D-2024', 'titre': 'Classes V1 passées en D&D 2024', 'avant': '', 'apres': 'Validé (choix), tables Provisoires', 'source': '[03]', 'par': 'claude'},
]
json.dump({'suivi': S, 'journal': J}, open('/home/user/work/seed.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print(len(S), len(J))
