{
const D=window.__D;
const CATS=[
 {k:'especes',n:'Espèces',tpl:'Espèce'},{k:'classes',n:'Classes',tpl:'Classe'},{k:'monstres',n:'Monstres',tpl:'Monstre'},
 {k:'armes',n:'Armes',tpl:'Arme'},{k:'equipement',n:'Équipement',tpl:'Accessoire'},{k:'materiaux',n:'Matériaux',tpl:'Matériau'},
 {k:'structures',n:'Structures',tpl:'Structure'},{k:'batiments',n:'Bâtiments',tpl:'Structure'},{k:'environnements',n:'Environnements',tpl:'Environnement'},
 {k:'sorts',n:'Sorts',todo:'de sort'},{k:'capacites',n:'Capacités',todo:'de capacité'},{k:'dons',n:'Dons',todo:'de don'},{k:'etats',n:'États et malus',todo:'d\'état'},{k:'particularites',n:'Particularités',todo:'de particularité'},{k:'factions',n:'Factions',tpl:'Faction'},{k:'liens',n:'Liens',tpl:'Lien'},{k:'evenements',n:'Événements',tpl:'Événement'},{k:'villages',n:'Villages',tpl:'Village'},{k:'histoires',n:'Histoires',tpl:'Histoire'}];
const CAT=Object.fromEntries(CATS.map(c=>[c.k,c]));CAT.biomes={k:'biomes',n:'Biomes',tpl:'Environnement'};
const TSEC={Monstre:1,Personnage:2,Arme:3,'Matériau':3,Environnement:4};
const EX={};{const js=s=>D.tpl[s].b.filter(b=>b.k==='code'&&b.lang==='json').map(b=>{try{return JSON.parse(b.t)}catch(e){return null}}).filter(Boolean);
 const pick=(s,f)=>js(s).find(f)||js(s)[0];EX.Monstre=pick(1,o=>o.type_creature);EX.Personnage=pick(2,o=>o.role);EX.Arme=pick(3,o=>o.categorie);EX['Matériau']=pick(3,o=>o.multiplicateur_prix!=null);EX.Environnement=pick(4,o=>o.cases);}
const TYPES={'Aberrations':'aberration','Bêtes':'bete','Célestes':'celeste','Créatures artificielles':'artificiel','Dragons':'dragon','Élémentaires':'elementaire','Fées':'fee','Fiélons':'fielon','Géants':'geant','Humanoïdes':'humanoide','Monstruosités':'monstruosite','Vases':'vase','Plantes':'plante','Morts-vivants':'mort_vivant'};
const LIC={srd:'SRD',generique:'Générique',wotc:'WotC, à renommer',nouveau:'Nouveau'};
const TRI={v1:'Version 1',patch:'Patch plus tard',ecarte:'Écarté'};
const TS={v1:'V1',patch:'P',ecarte:'✕'};
const PENDING={};
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const norm=s=>String(s).normalize('NFD').replace(/[̀-ͯ]/g,'').toLowerCase();
const items=D.items;const byId=Object.fromEntries(items.map(i=>[i.id,i]));
for(const i of items)i.hay=norm([i.nom,i.alt,i.sub,...Object.values(i.f),...(i.biomes||[])].join(' '));
let tri={};
try{tri=JSON.parse(localStorage.getItem('tri-catalogue')||'{}')}catch(e){}
const st={ft:'personnage',fiche:'',tsec:0,tab:'synthese',q:'',sub:'',lic:'',t:'*',view:'grille',mode:'type',biome:''};
try{Object.assign(st,JSON.parse(localStorage.getItem('ui-catalogue')||'{}'),{q:''})}catch(e){}
let db=null,cur=null,list=[],FSET=new Set();
const $=id=>document.getElementById(id);
const saveUI=()=>{try{localStorage.setItem('ui-catalogue',JSON.stringify({view:st.view,mode:st.mode}))}catch(e){}};
const saveLocal=()=>{try{localStorage.setItem('tri-catalogue',JSON.stringify(tri))}catch(e){}};
const setSave=t=>$('save').textContent=t;

function counts(arr){const c={v1:0,patch:0,ecarte:0,none:0};for(const i of arr)c[tri[i.id]||'none']++;return c}
function barHTML(c,tot){return ['v1','patch','ecarte'].map(k=>`<i style="width:${tot?c[k]/tot*100:0}%;background:var(--${k})" title="${TRI[k]} : ${c[k]}"></i>`).join('')}
const MAJ='30 novembre 2026 (soir)';
const V1B=['Plaines et prairies','Forêt tempérée','Collines','Montagnes','Ruines, cimetières, tertres','Forêt ancienne et féerique'];
const V1R={especes:['humain','elfe','nain','halfelin','orc','drakeide-dragonborn'],classes:['guerrier','magicien','roublard','clerc','rodeur','occultiste-warlock'],materiaux:['fer-acier','bronze-cuivre-etain-plomb','argent-arme-argentee','or-platine-electrum','mithral','bois-communs-chene-frene-if-he','cuir-fourrure-peau','ecailles-de-dragon','os-ivoire-corne-crocs','tissus-lin-laine-soie-velours','pierres-fines-amethyste-topaze','pierre-marbre-granit-obsidienn','herbes-champignons-plantes-rar'],structures:['hotel-de-ville','muraille','caserne','forge','taverne','marche','temple-chapelle','academie','ferme','crypte','mine-abandonnee','chateau-ou-forteresse','repaire-de-dragon','antre-de-monstre','camp-de-gobelins','tour-de-mage','cercle-de-pierres'],environnements:['prairies','collines','montagnes','foret-temperee','urbain']};
const V1PATCH=new Set(['factions-culte-du-ver','factions-ordre-des-paladins','liens-domination','liens-invocation','liens-vassalite','liens-monture','evenements-eruption-volcanique','evenements-croisade','evenements-ouverture-d-une-faille','evenements-pluie-d-etoiles','evenements-zone-de-magie-sauvage','evenements-extinction-locale','evenements-mariage-princier','evenements-secession-d-un-village','evenements-migration-d-une-espece','villages-hameau-de-pecheurs','villages-cercle-de-firbolgs','villages-clan-de-goliaths','villages-nid-d-ailecimes','villages-village-d-hommes-lezards','villages-village-de-tritons','villages-village-des-marais','villages-village-gnome','histoires-l-hiver-sans-fin','histoires-le-volcan','histoires-la-faille','histoires-l-etoile-tombee','histoires-la-secheresse-et-le-feu','batiments-port','batiments-merveilles','batiments-palais-ou-grand-chateau','batiments-arene','batiments-quartier-urbain']);
function v1Of(i){const c=i.cat,s=i.id.slice(c.length+1),pre=a=>a.some(x=>s.startsWith(x));
 if(['factions','liens','evenements','villages','histoires','batiments'].includes(c))return !V1PATCH.has(i.id);
 if(c==='especes'||c==='classes')return V1R[c].includes(s);
 if(c==='materiaux'||c==='structures'||c==='environnements')return pre(V1R[c]);
 if(c==='biomes')return V1B.includes(i.nom);
 if(c==='monstres')return i.lic!=='wotc'&&((i.biomes||[]).some(b=>V1B.includes(b))||s.startsWith('pnj-'));
 if(c==='armes')return i.sub!=='Ajout';
 if(c==='equipement')return !['instruments','montures-et-harnachement','objets-lies-aux-monstres-a-creer'].includes(s);
 if(c==='sorts')return i.lic==='srd'&&+(i.f.Niveau||0)<=5;
 if(c==='capacites')return ['Guerrier','Magicien','Roublard','Clerc','Rôdeur','Occultiste','Toutes','Classes martiales','Classes de lanceurs'].some(k=>(i.f.Classe||'').includes(k));
 if(c==='dons'||c==='etats')return i.lic==='srd';
 if(c==='particularites')return i.sub==='Bonus'||i.sub==='Malus';
 return null}
let planDone=false;
async function applyV1Plan(has){if(planDone||has||!db)return;planDone=true;const todo=items.map(i=>{const v=v1Of(i);return v===null?null:[i.id,v?'v1':'patch']}).filter(x=>x&&tri[x[0]]!==x[1]);
 for(let k=0;k<todo.length;k+=25){setSave(`Tri de la Version 1 : ${k} sur ${todo.length}…`);await Promise.all(todo.slice(k,k+25).map(([id,v])=>setTri(id,v)))}
 try{await db.collection('tri').doc('_plan_v1b').set({v:'meta',n:todo.length,t:Date.now()})}catch(e){}setSave('Tri de la Version 1 appliqué et enregistré en ligne.');render()}
const STEPS=[
 {n:'Règles et conception',etat:'encours',d:'Définir les règles du jeu sur la base de D&D, le contenu, et choisir ce qui entre dans la Version 1.',
  r:['Échelle de D&D : héros du niveau 1 au 100 (un rang de 5 niveaux = un niveau D&D), monstres du FP 0 au FP 30, caractéristiques de 1 à 30.','1 case = 1,5 m : une vitesse de 30 pieds donne 6 cases par tour.','Modificateur = (caractéristique − 10) ÷ 2, arrondi vers le bas. Bonus de maîtrise de +2 (niveaux 1 à 20) à +6 (dès le niveau 81).','Chance de réussite = (21 − défense + bonus) × 5 %. La défense est la Classe d\'armure (CA) pour une attaque.','Jamais moins de 1 %, jamais plus de 99 %.','Coup critique : 5 % des coups qui touchent, il double les dégâts de l\'arme (pas le bonus).','Avantage et désavantage selon le terrain et la situation : 50 % devient 75 % ou 25 %.','Dégâts = arme + modificateur. Minimum selon la qualité : médiocre 1, ordinaire moitié du max − 1, supérieure moitié du max + 1.','Variation comme dans D&D. Gens ordinaires : caractéristiques à 3d6 (3 à 18, moyenne 10,5). Héros : 4d6 en gardant les 3 meilleurs (moyenne 12), puis le bonus d\'espèce (+1 partout pour l\'humain).','Monstres : caractéristiques D&D de la fiche ±2.','Points de vie par dés de vie : loup 2d8+2 (4 à 18, moyenne 11), roturier 1d8. Un héros a le dé au maximum au niveau 1, puis un tirage par niveau (guerrier : 1d10 + Con).','±10 % pour ce que D&D ne fait pas varier : prix, CA, production, quantités, biomes. Taille, déplacement et règles d\'espèce ou de classe restent fixes.','Anomalies : 1 % des entités, avec une contrepartie obligatoire (malédiction si plus fort, don si plus faible), et 1 sur 1 000 « anomalie bénie », positive sans contrepartie.','Mana = points de sort de D&D : un sort coûte 2 à 13 mana selon son niveau, les tours de magie sont gratuits ; la réserve dépend de la classe et du niveau.','Énergie = ki du Moine et sorcellerie de l\'Ensorceleur (points = niveau dès le niveau 2) ; les autres capacités gardent leurs charges D&D.','4 actions par tour de carte : repos court = 1 action, repos moyen = 2, repos long = 4 (un tour complet).','Zones de population = les biomes (ou des morceaux de grands biomes, sur plusieurs cases), pour que les apparitions ne soient pas fixes.'],
  docs:[['Règles du jeu (référence)','https://claude.ai/artifact/28Z5TEfvSDwXYQ7WGh1kPm'],['Fiches vierges','https://claude.ai/artifact/Xr7moHWfLT4jQDzaJUXjUV'],['Fiches de base remplies (valeurs D&D)','https://claude.ai/artifact/Dq5QxcRX6CDMSmvbY4F5JF'],['Première version avec exemples JSON','https://claude.ai/artifact/CS88KidT5JcKBbrhdgCzsf'],['Analyse critique et liste prioritaire de la V1','https://claude.ai/artifact/BQVNPqnHBp188qfPu2kGmA'],['Plan directeur : audit et plan central V1','https://claude.ai/artifact/PugfctUAQ7wnxeGPpZPeKz']],
  t:[{n:'Catalogue de conception (espèces, classes, monstres, équipement, monde)',ok:1,go:'apercu'},{n:'Templates vierges des 14 catégories',ok:1,go:'fiches'},{n:'Sorts, capacités de classe, dons, états et particularités au catalogue',ok:1,go:'sorts'},{n:'Fiches de base remplies avec les valeurs de D&D (dans le Catalogue, en Version 1)',ok:1,go:'apercu'},{n:'Règles de combat (réussite, critique, dégâts, avantage)',ok:1},{n:'Variation des entités (dés de D&D, ±10 % pour le reste)',ok:1},{n:'Anomalies (1 % avec contrepartie, 1 sur 1 000 bénie)',ok:1},{n:'Règles du jeu : document de référence et garde-fou',ok:1,go:'regles'},{n:'Contenu des classes (niveaux 1 à 20, une sous-classe libre)',ok:1},{n:'Mana et énergie',ok:1},{n:'Progression (niveaux, expérience, gains) : conçue, reste à valider',ok:0,url:'https://claude.ai/artifact/93F6WJeoFWdWLpM1VHBHSM'},{n:'Économie (or, ressources, fabrication)',ok:1},{n:'Liens avec les monstres, PNJ et factions',ok:1,go:'factions'},{n:'Monde vivant : catalogue d\'événements et de villages',ok:1,go:'evenements'},{n:'Templates d\'histoires (rôles remplis par la seed)',ok:1,go:'histoires'},{n:'Choisir le contenu de la Version 1 : du classique et une touche spéciale (Drakéide, Occultiste, Forêt féerique, mithral)',tri:1,go:'apercu'},{n:'Plan directeur : audit, 6 erreurs majeures, plan central (les 47 points de la liste V1 répartis en 6 priorités)',ok:1,url:'https://claude.ai/artifact/PugfctUAQ7wnxeGPpZPeKz'},{n:'[00] Reporter les dernières décisions dans les docs et trancher D1 à D4',wip:1,w:'D1, D2 et D4 tranchés le 1er décembre ; D3 attend Alexandre',url:'https://claude.ai/artifact/PugfctUAQ7wnxeGPpZPeKz'},{n:'[01] Le temps et les actions (repère commun à tous les systèmes)',wip:1,w:'conçu, à valider',url:'https://claude.ai/artifact/QeDyE6rsVMV7k9hykpKLUU'},{n:'[02] Rencontres et combat tactique',wip:1,w:'2.1 à 2.12 conçus, recettes J1 livrées, grille tranchée (carrés), D2 tranchée ; en cours : létalité (Provisoire), défense des raids, hauteur et lumière',url:'https://claude.ai/artifact/Swy885GazTEzkwypSQtt39'},{n:'[03] Personnages, groupe et progression',wip:1,w:'table d\'XP sur 1,3 ; mort et succession reportées (une seule vie Validée ; nouveau héros, fuite et compagnon de J1 Provisoires) ; attend la carte létalité',url:'https://claude.ai/artifact/5abAWv874q7rBjKpU7dYiK'},{n:'[04] Quêtes et événements',wip:1,w:'4.1 à 4.6 conçus le 7 décembre (quêtes modulaires, tableau de la ville, quête et dialogues de J1, rumeurs, 23 histoires en jeu, réactions des factions), en Proposé ; fenêtres élargies et finale attendent Alexandre',url:'https://claude.ai/artifact/ERqDSerYe8sNNyvuxVYqU7'},{n:'[05] Ville, territoire et économie',wip:1,w:'population, territoire, croissance, marchand de J1 et or des 4 styles conçus et testés ; D4 tranché (12 monstres à choisir) ; Ville et Cité à 1/5 de leur prix, palais en 600 jours ; 12 monstres D4 en V1 ; les 10 tâches conçues (dont raids, constructions isolées, villes PNJ, fabrication) ; salaire, caravane, rang élite et dracoliche tranchés le 1er décembre ; or refait le 7 décembre : personne n\'est ruiné mais tous finissent avec trop d\'or, dépenses de fin de partie proposées ; briques de quêtes pour [04] et ordre de codage de J1 livrés',url:'https://claude.ai/artifact/T7H5qBAA3LVtd7BfPMwBU6'},{n:'[06] Sauvegarde et déroulé d\'une partie',wip:1,w:'PR #1 et #2 fusionnées dans main le 1er décembre (moteur de combat sans affichage, grille carrée, tir 2.7, importeur des fiches). PR #3 fusionnée dans main le 9 décembre, 199 tests : table d\'XP sur 1,3, D1 (Héroïque par défaut, Récit en option), mort du héros selon R12 et R13, carte du monde tirée de la seed (6.8), les 9 étapes de J1 de [05] (zones, groupes, rencontre, fin de mois, territoire, ville de départ, marchand, sauvegarde testée sur une partie complète) la quête de J1 de [04] (donjon, dialogues, XP au retour) , les rencontres de nuit et le compagnon de l\'auberge. Écran de combat minimal inclus : plan en carrés, déplacement, attaque, IA à la demande, rejeu identique, létalité en réglage ; PR #4 fusionnée dans main le 9 décembre (229 tests) : salles de donjon murées (8 à 14 cases, décor, une salle sur deux éclairée par des torches murales), lumière en combat case par case (jour, nuit, ténèbres sous le couvert, feu de camp, torches, vision dans le noir, réglage nuit sans lune), se cacher (hautes herbes, broussailles, obscurité ; Fuite agile des gobelins), décor du plan par type de case, capacités au clic, Aider, Agripper et Bousculer, mana (coût Validé, réserve Provisoire de [03]) et sorts à zone avec aperçu ; provisoire : pas d\'échappement d\'une prise, effets autres que les dégâts non appliqués, l\'IA ne lance pas de sort à mana ; poussée de Vague tonnante et sorts à mana lancés par l\'IA faits ; estimation avant combat sur le vrai plan et dards de Projectile magique répartis faits ; PR #5 fusionnée le 9 décembre (233 tests ; les PR suivantes sont fusionnées sans attendre, accord d\'Alexandre du 9 décembre) : portes, couloirs et fosses des salles, Bouclier, Sommeil, grimoire et sorts préparés du Magicien ; PR #6 fusionnée le 10 décembre (237 tests) : Armure du mage, écran de préparation des sorts au repos long, concentration, réveil d\'un dormeur ; PR #7 fusionnée le 10 décembre (241 tests) : écarts relevés par [01] corrigés, choix du camp caché ou avec feu, jauge R15 finale ; PR #8 fusionnée le 10 décembre (246 tests) : combat aux rangs 5 et 10 du Guerrier et du Magicien (Attaque supplémentaire, grimoire qui grandit, rayons, correctifs de sorts de [02]) ; PR #29 fusionnée : les 11 points ouverts de la Progression sont des drapeaux A/B/C (option A par défaut, une lettre à changer quand Alexandre tranche) ; codés : courbe, sources d\'XP, XP selon la difficulté (triviale ×0,1, facile ×0,5, mortelle ×1,25, puis ×2), arrivée des compagnons, prix de résurrection, prime, dons de palier, murs ; à faire : niveaux B et C, jauge, histoires. Avant : PR #27 et #28 fusionnées (348 tests) : paquetages d\'archers (Roublard arc court, Rôdeur arc long), Marque du chasseur, allonge, chant des harpies, profils d\'IA de [02] (achever ou ignorer, rôle, cibles, moral, repli sous 25 % des PV), tout Provisoire ; reste à faire dans les profils : engagement, poursuite, protection, reddition, repaire, suite d\'une victoire. Avant : PR #25 et #26 fusionnées (341 tests) : banc d\'essai des 33 combats de test de [02] (8 dans la tolérance, écarts en cours d\'analyse avec [02] et [03]), pouvoirs des monstres dans le moteur (multiattaque, souffle, régénération, charge, paralysie, pétrification, drain, immunités…, Provisoire). Avant : PR #24 fusionnée (329 tests) : 10 cas de progression de [03] branchés, mana de [03] (demi-lanceurs dès le rang 1), sorts plafonnés au niveau 5 (Provisoire), rattrapage ×3 (drapeau actif, Provisoire), partage d\'XP arrondi vers le bas. Avant : PR #22 et #23 fusionnées (319 tests) : trésor chiffré, 56 objets magiques au butin, vente à 50 % dans la limite de la bourse, drapeaux de fin de partie désactivés ; import de l\'export du 14 décembre (fiches des capacités 2024 de [02]). Avant : PR #21 fusionnée (316 tests) : classes en D&D 2024 (capacités et sous-classes jusqu\'au niveau D&D 10, Critique amélioré joué). Avant : PR #20 fusionnée (311 tests) : niveau normal du jour (auberge et héritier) et conseil d\'entrée d\'anneau (calcul et annonces ; panneau et trait sur la carte avec l\'affichage de la carte). Avant : PR #18 et #19 fusionnées (306 tests) : vision et brouillard (données), lieux cachés, ordres Explorer et Fourrager, errants et agressifs de jour, repos joué action par action et repos interrompu (Validé). Avant : PR #16 et #17 fusionnées (295 tests) : rations, épuisement, XP de combat ×2 (Provisoire), case trop chère = le groupe attend et garde ses points (Validé). Avant : PR #15 fusionnée (288 tests) : repos selon les Règles du jeu (court = dés de vie, moyen = + moitié du mana et des charges, long = tout), charges gardées d\'un combat à l\'autre, actions non jouées = repos au crépuscule. Avant : PR #13 et #14 fusionnées (279 tests) : Roublard, Clerc, Rôdeur et Occultiste jouables (base), soins, renforts de concentration, sorts en action bonus, recettes de [02] chargées. Avant : PR #12 fusionnée (273 tests) : compagnons à la solde ou à la part (préférence tirée à l\'auberge, part = 10 % de l\'or des butins et des ventes d\'objets uniques, changement de statut 1 action par mois), sources du trésor sur 5 types. Avant : PR #10 et #11 fusionnées (268 tests) : écrans Inventaire et Dons de palier (bouclier et seconde main partagent la main), 35 objets de base de [05] au marchand, armures avec Dex max et Force requise, trésor V1 (individuel, amas, vente des gemmes et des objets magiques à 50 % avec tour de mage ou académie), option objets plutôt qu\'or éteinte. Avant : PR #9 fusionnée (261 tests) : inventaire R11 (équipement porté, sac, coffre de ville, charge, butin, harmonisation) et dons de palier ; file suivante : écrans Inventaire et Choix du don, puis inventaire et dons de [03], sorts V1 de [02], voyage et saisons de [01], ville V1 de [05] (bâtiments, fabrication, raids, commerce) ; l\'estrade attend le relief (V1) ; relief et nage reportés à la V1',url:'https://claude.ai/artifact/7QSaTPcPxJs3i7CpPrXGWW'}]},
 {n:'Mécaniques (code)',etat:'avenir',d:'Coder les systèmes du jeu dans Godot 4.',
  t:[{n:'Carte et déplacements (prototype fusionné dans main le 1er décembre)',ok:1},{n:'Tranche jouable J1 (carte 30×30, un héros, un donjon, une quête, sauvegarde)',ok:0,url:'https://claude.ai/artifact/PugfctUAQ7wnxeGPpZPeKz'},{n:'Combat au tour par tour',wip:1,w:'moteur et écran minimal faits ; sorts du joueur, décor et animations à venir'},{n:'Personnages et inventaire',ok:0},{n:'Ville et base',ok:0},{n:'IA des monstres',ok:0}]},
 {n:'Contenu',etat:'avenir',d:'Saisir les données du jeu à partir des fiches : espèces, classes, monstres, objets, biomes.'},
 {n:'Graphismes et son',etat:'avenir',d:'Sprites, tuiles, interface, musique et effets sonores.'},
 {n:'Modes de jeu',etat:'avenir',d:'D\'abord le mode solo avec quêtes, puis le 1 contre 1.',t:[{n:'Mode solo avec quêtes',ok:0},{n:'Mode 1 contre 1',ok:0}]},
 {n:'Tests, équilibrage et sortie',etat:'avenir',d:'Tester, régler les valeurs, sortir le jeu, puis le suivre avec des patchs.'}];
const ETAT={fait:'Terminé',encours:'En cours',avenir:'À venir'};
function stepPct(s){if(s.etat==='fait')return 100;if(!s.t||s.etat==='avenir')return 0;const c=counts(items),tr=(items.length-c.none)/items.length;return Math.round(s.t.reduce((a,x)=>a+(x.tri?tr:x.ok?1:x.wip?0.5:0),0)/s.t.length*100)}
function projPct(){return Math.round(STEPS.reduce((a,s)=>a+stepPct(s),0)/STEPS.length)}
function headerOld(){
  const c=counts(items),tot=items.length,inCat=st.tab!=='projet'&&st.tab!=='fiches'&&st.tab!=='regles';
  if(st.tab==='projet'){const p=projPct();$('gbar').innerHTML=`<i style="width:${p}%;background:#fff"></i>`;$('glegend').innerHTML=`<span>Projet avancé à <b>${p} %</b></span><span>Phase ${STEPS.findIndex(x=>x.etat!=='fait')+1} sur ${STEPS.length} : <b>${esc(STEPS.find(x=>x.etat!=='fait').n)}</b></span>`}
  else if(st.tab==='regles'){const r=rgCounts(),n=r.v+r.d+r.p+r.a,col={v:'var(--v1)',d:'var(--srd)',p:'var(--patch)',a:'var(--wotc)'};$('gbar').innerHTML=Object.keys(RST).map(k=>`<i style="width:${r[k]/n*100}%;background:${col[k]}"></i>`).join('');$('glegend').innerHTML=Object.keys(RST).map(k=>`<span><i class="dot" style="background:${col[k]}"></i>${RST[k]} <b>${r[k]}</b></span>`).join('')+`<span>${n} règles</span>`}
  else{$('gbar').innerHTML=barHTML(c,tot);
  $('glegend').innerHTML=['v1','patch','ecarte'].map(k=>`<span><i class="dot" style="background:var(--${k})"></i>${TRI[k]} <b>${c[k]}</b></span>`).join('')+`<span>Non trié <b>${c.none}</b> sur ${tot}</span>`}
  const tabs=[{k:'projet',n:'Avancement'},{k:'regles',n:'Règles'},{k:'apercu',n:'Catalogue',on:inCat},{k:'fiches',n:'Fiches'}];
  $('nav').innerHTML=tabs.map(t=>`<a href="#${t.k}" ${(t.on||st.tab===t.k)?'aria-current="page"':''}>${t.n}</a>`).join('');
}
function subnav(){
  const tabs=[{k:'apercu',n:'Vue d\'ensemble'},...CATS];
  return `<nav class="sub scroll" aria-label="Catégories du catalogue">${tabs.map(t=>{const n=CAT[t.k]?items.filter(i=>i.cat===t.k).length:'';return `<a href="#${t.k}" ${st.tab===t.k?'aria-current="page"':''}>${t.n}${n?`<span>${n}</span>`:''}</a>`}).join('')}</nav>`;
}
function renderProjet(){
  const c=counts(items),done=items.length-c.none;
  const cur=STEPS.findIndex(x=>x.etat!=='fait');
  let h=`<div class="proj"><ol class="steps">${STEPS.map((s,k)=>{const p=stepPct(s);return `<li class="step s-${s.etat}"><div class="num">${k+1}</div><div class="sb"><div class="sh"><h2>${esc(s.n)}</h2><span class="etat">${ETAT[s.etat]}${s.t?` · ${s.t.filter(x=>x.ok).length} tâches cochées sur ${s.t.length}`:''}</span></div><p>${esc(s.d)}</p>${s.r?`<div class="rules"><b>Règles validées</b><ul>${s.r.map(x=>`<li>${esc(x)}</li>`).join('')}</ul>${s.q?`<b>Restent à décider</b><ul>${s.q.map(x=>`<li>${esc(x)}</li>`).join('')}</ul>`:''}${s.docs?`<b>Documents</b><ul>${s.docs.map(([n,u])=>`<li><a href="${u}" target="_blank" rel="noopener">${esc(n)}</a></li>`).join('')}</ul>`:''}</div>`:''}${s.t?`<ul class="tasks">${s.t.map(x=>{const ok=x.tri?done===items.length:x.ok;const lab=x.tri?`${esc(x.n)} <span class="hint">(${done} sur ${items.length} triés : ${c.v1} en V1, ${c.patch} en patch, ${c.ecarte} écartés)</span>`:esc(x.n);return `<li class="${ok?'ok':x.wip?'wip':''}"><span class="ck" aria-hidden="true">${ok?'✓':x.wip?'…':''}</span><span>${lab}${x.wip&&!ok?` <span class="tag">${esc(x.w||'en cours')}</span>`:''}</span>${x.go?`<button class="btn" data-go="${x.go}">Ouvrir</button>`:x.url?`<a class="btn" style="display:inline-flex;align-items:center;text-decoration:none" href="${x.url}" target="_blank" rel="noopener">Voir le document</a>`:''}</li>`}).join('')}</ul>`:''}</div></li>`}).join('')}</ol>
  <aside class="side"><div class="box"><h2>En ce moment</h2><p class="hint">Texte du 30 novembre, ancien : remplacé par la Synthèse le 14 décembre et gardé pour l'historique.</p><p style="opacity:.7">Phase ${cur+1} : <b>${esc(STEPS[cur].n)}</b>. Les fiches de base sont remplies avec les valeurs de D&D et les règles de combat sont validées. Le contenu des classes, la mana, l'énergie, l'économie et les liens sont posés, et la Version 1 est triée : du classique (6 biomes, 6 espèces, 6 classes, 71 monstres) avec une touche spéciale. Reste à valider la progression, puis à cocher les 47 points de la liste prioritaire de la V1 (voir l\'analyse critique) avant de coder une V1 graphique. En parallèle, le prototype de carte attend le Push.</p><button class="btn primary" data-go="apercu">Trier le catalogue</button></div>
  <div class="box"><h2>Repères</h2><dl><dt>Moteur</dt><dd>Godot 4</dd><dt>Données</dt><dd>Fiches JSON chargées dans des Resources</dd><dt>Contenu</dt><dd>${items.length} éléments au catalogue</dd><dt>Mis à jour</dt><dd>${MAJ}</dd></dl><p class="hint">Cette page est actualisée au fil du projet : chaque phase terminée y passe en vert, et ses livrables s'ajoutent ici.</p><div id="install"></div></div></aside></div>`;
  return h;
}
function triBtns(i,cls='tri'){const v=tri[i.id]||'';return `<span class="${cls}" data-id="${i.id}">${['v1','patch','ecarte'].map(k=>`<button data-t="${k}" aria-pressed="${v===k}" aria-label="${TRI[k]}" title="${TRI[k]}">${TS[k]}</button>`).join('')}</span>`}
function summary(i){
  const f=i.f;
  return f['Effet']||f['Ce qu\'il est']||f['Concept']||f['Variantes / lignées connues']||f['Origine du concept']||f['Rôle en combat']||f['Éléments']||f['Effet habituel dans D&D']||f['Rôle possible dans le jeu']||f['Famille']||f['Dégâts (catégorie)']||(f['École']?'École : '+f['École']:'')||(f['Classe']?'Classe : '+f['Classe']:'')||'';
}
function card(i){
  const s=summary(i);
  return `<article class="card" tabindex="0" data-open="${i.id}" data-v="${tri[i.id]||''}"><h3>${esc(i.nom)}</h3>${i.alt?`<div class="alt">→ ${esc(i.alt)}</div>`:''}${s&&s!=='—'?`<div class="sum">${esc(s)}</div>`:''}<div class="meta"><span class="badge b-${i.lic}">${LIC[i.lic]}</span>${FSET.has(i.id)?'<span class="badge b-fiche" title="Fiche remplie">Fiche</span>':''}${triBtns(i)}</div></article>`;
}
function filtered(cat){
  const q=norm(st.q.trim());
  return items.filter(i=>(!cat||i.cat===cat)&&(!q||i.hay.includes(q))&&(!st.lic||i.lic===st.lic)&&(st.t==='*'||(tri[i.id]||'none')===st.t));
}
function chips(label,key,opts){return `<div class="flabel">${label}</div><div class="chips">${opts.map(o=>`<button class="chip" data-f="${key}" data-v="${esc(o.v)}" aria-pressed="${st[key]===o.v}">${esc(o.n)}${o.c!=null?`<small>${o.c}</small>`:''}</button>`).join('')}</div>`}
function toolbar(cat){
  return `<div class="tools"><input class="search" id="q" type="search" placeholder="${cat?'Chercher dans '+CAT[cat].n.toLowerCase():'Chercher dans tout le catalogue'}" value="${esc(st.q)}" aria-label="Recherche">
  ${cat==='monstres'?`<div class="seg" role="group" aria-label="Classement">${[['type','Par type'],['biome','Par biome']].map(([v,n])=>`<button data-mode="${v}" aria-pressed="${st.mode===v}">${n}</button>`).join('')}</div>`:''}
  <div class="seg" role="group" aria-label="Affichage">${[['grille','Cartes'],['liste','Liste']].map(([v,n])=>`<button data-view="${v}" aria-pressed="${st.view===v}">${n}</button>`).join('')}</div></div>`;
}
function renderCat(cat){
  const all=items.filter(i=>i.cat===cat);
  let h=toolbar(cat);
  const notes=(D.notes[cat]||[]);
  if(notes.length||PENDING[cat])h+=`<details class="notes"${cat==='particularites'?' open':''}><summary>${cat==='particularites'?'Règle de variation et anomalies':'Notes du catalogue sur cette catégorie'}</summary>${PENDING[cat]?`<p><b>${esc(PENDING[cat])}</b></p>`:''}${notes.map(n=>`<p>${esc(n)}</p>`).join('')}${cat==='monstres'?`<p>Noms de Tolkien à éviter : ${esc(D.tolkien.join(' '))}</p>`:''}</details>`;
  const groupsAll=[...new Set(all.map(i=>i.sub))];
  if(cat==='monstres'&&st.mode==='biome'){
    h+=chips('Biome','biome',[{v:'',n:'Tous'},...D.biomes.map(b=>({v:b.nom,n:b.nom}))]);
  }else if(groupsAll.length>1){
    h+=chips(cat==='monstres'?'Type':'Groupe','sub',[{v:'',n:'Tous',c:all.length},...groupsAll.map(g=>({v:g,n:g,c:all.filter(i=>i.sub===g).length}))]);
  }
  const lics=[...new Set(all.map(i=>i.lic))];
  const c=counts(all);
  h+=`<div style="display:flex;flex-wrap:wrap;gap:0 28px"><div>${chips('Tri','t',[{v:'*',n:'Tous'},{v:'none',n:'Non trié',c:c.none},{v:'v1',n:'Version 1',c:c.v1},{v:'patch',n:'Patch',c:c.patch},{v:'ecarte',n:'Écarté',c:c.ecarte}])}</div>${lics.length>1?`<div>${chips('Licence','lic',[{v:'',n:'Toutes'},...lics.map(l=>({v:l,n:LIC[l]}))])}</div>`:''}</div>`;
  let res=filtered(cat);
  if(cat==='monstres'&&st.mode==='biome'){
    if(st.biome)res=res.filter(i=>(i.biomes||[]).includes(st.biome));
  }else if(st.sub)res=res.filter(i=>i.sub===st.sub);
  list=res;
  h+=`<div class="bulk">${cat==='monstres'&&st.mode==='biome'&&!st.biome?'<span>Choisis un biome pour voir et trier ses monstres en lot.</span>':`<span>${res.length} élément${res.length>1?'s':''} affiché${res.length>1?'s':''}.</span>`}${res.length&&!(cat==='monstres'&&st.mode==='biome'&&!st.biome)?`<span>Trier tout l'affichage :</span>${['v1','patch','ecarte'].map(k=>`<button data-bulk="${k}">${TRI[k]}</button>`).join('')}<button data-bulk="">Retirer le tri</button>`:''}<span id="bulkmsg"></span></div>`;
  h+=`<div class="${st.view==='liste'?'list':''}">`;
  if(cat==='monstres'&&st.mode==='biome'){
    const bs=D.biomes.filter(b=>!st.biome||b.nom===st.biome);
    h+=`<p class="hint">Le tri en haut de chaque biome décide s'il sera sur la carte de la Version 1. Chaque biome liste ses monstres typiques et, en gras, ses monstres rares ou boss. Les noms soulignés d'un cadre ouvrent leur fiche ; les autres ne sont pas encore dans le catalogue par type.</p><div class="over">${bs.map(b=>`<div class="biome" data-v="${tri[b.id]||''}"><div style="display:flex;gap:8px;align-items:start"><h3 style="flex:1">${esc(b.nom)}</h3>${triBtns(byId[b.id])}</div><button class="btn" data-open="${b.id}" style="margin-bottom:6px">Fiche du biome</button><div class="k">Typiques</div>${b.typ.map(m=>mchip(m)).join('')}<div class="k">Rares ou boss</div>${b.rare.map(m=>mchip(m,1)).join('')}</div>`).join('')}</div>`;
    if(st.biome)h+=`<div class="group"><h2>Fiches liées à ${esc(st.biome)}</h2><span>${res.length}</span></div><div class="grid">${res.map(card).join('')}</div>`;
  }else{
    const groups=[...new Set(res.map(i=>i.sub))];
    if(!res.length)h+=`<div class="empty">Aucun élément ne correspond à ces filtres.</div>`;
    for(const g of groups){const r=res.filter(i=>i.sub===g);h+=`<div class="group"><h2>${esc(g)}</h2><span>${r.length}</span></div><div class="grid">${r.map(card).join('')}</div>`}
  }
  return h+'</div>';
}
function findMonster(name){
  const n=norm(name.replace(/\(.*?\)/g,'')).trim();
  return items.find(i=>i.cat==='monstres'&&(i.biomes||[]).length&&(norm(i.nom.replace(/\(.*?\)/g,'')).trim()===n||n.startsWith(norm(i.nom.replace(/\(.*?\)/g,'')).trim()+' ')));
}
function mchip(m,rare){const it=findMonster(m);return it?`<button class="mchip${rare?' rare':''}" data-open="${it.id}">${esc(m)}</button>`:`<span class="mchip${rare?' rare':''}">${esc(m)}</span>`}
function renderOverview(){
  let h=toolbar(null);
  if(st.q.trim()){
    const r=filtered(null);list=r;
    h+=`<p class="hint">${r.length} résultat${r.length>1?'s':''} dans tout le catalogue.</p>`;
    for(const c of [...CATS,CAT.biomes]){const x=r.filter(i=>i.cat===c.k);if(x.length)h+=`<div class="group"><h2>${c.n}</h2><span>${x.length}</span></div><div class="grid">${x.map(card).join('')}</div>`}
    return h+(r.length?'':`<div class="empty">Rien ne correspond à « ${esc(st.q)} ».</div>`);
  }
  h+=`<div class="over">${CATS.map(c=>{const a=items.filter(i=>i.cat===c.k),k=counts(a);return `<button class="tile" data-go="${c.k}"><h2>${c.n}</h2><div class="n">${a.length}</div><div class="bar">${barHTML(k,a.length)}</div><p>${k.v1} en V1 · ${k.patch} en patch · ${k.ecarte} écartés · ${k.none} à trier</p><p>Fiche modèle : ${c.tpl||(c.todo?c.todo+' (pas encore écrite)':'aucune')}</p></button>`}).join('')}${(()=>{const a=items.filter(i=>i.cat==='biomes'),k=counts(a);return `<button class="tile" data-go="monstres" data-biomes="1"><h2>Biomes de la carte</h2><div class="n">${a.length}</div><div class="bar">${barHTML(k,a.length)}</div><p>${k.v1} en V1 · ${k.patch} en patch · ${k.ecarte} écartés · ${k.none} à trier</p><p>Fiche modèle : Environnement</p></button>`})()}</div>`;
  h+=`<div class="box"><h2>Lire les marqueurs de licence</h2><table><thead><tr><th>Marqueur</th><th>Signification</th><th>Utilisable tel quel ?</th></tr></thead><tbody>${D.legend.map(r=>`<tr><td><b>${esc(r[0])}</b></td><td>${esc(r[1])}</td><td>${esc(r[2])}</td></tr>`).join('')}</tbody></table>${D.legendNotes.map(n=>`<p class="hint">${esc(n)}</p>`).join('')}</div>`;
  return h;
}
function inl(t){return esc(t).replace(/\b([a-z]+(?:_[a-z0-9]+)+)\b/g,'<code>$1</code>')}
function para(t){const m=t.match(/^([^.:]{3,60}[.:])\s(.*)$/s);return m&&/^(Bloc|Fiche|Exemple|Format|Définition|Champs|Les 6|Stats|Pourcentages|Types|Résistances|États|Emplacements|Calcul|Rangement|Comment|Points|Recommandation|Pour un)/.test(m[1])?`<p><b>${esc(m[1])}</b> ${inl(m[2])}</p>`:`<p>${inl(t)}</p>`}
function renderTpl(){
  const S=D.tpl,i=Math.min(st.tsec,S.length-1),sec=S[i];let ci=0;
  let h=`<div class="chips" role="tablist">${S.map((x,k)=>`<button class="chip" data-tsec-sel="${k}" aria-pressed="${k===i}">${esc(x.h.replace(/^\d+\.\s*/,''))}</button>`).join('')}</div><div class="box"><h2>${esc(sec.h)}</h2>`;
  for(const b of sec.b){
    if(b.k==='p')h+=para(b.t);
    else if(b.k==='list')h+=`<ul>${b.items.map(x=>`<li>${inl(x)}</li>`).join('')}</ul>`;
    else if(b.k==='table')h+=`<div class="scroll"><table class="stack"><thead><tr>${b.head.map(x=>`<th>${esc(x)}</th>`).join('')}</tr></thead><tbody>${b.rows.map(r=>`<tr>${r.map((x,j)=>`<td>${j===0?`<code>${esc(x)}</code>`:esc(x)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
    else if(b.k==='code'){const big=b.t.split('\n').length>14;h+=`${big?`<details><summary class="btn" style="display:inline-flex;align-items:center;margin:6px 0">Voir l'exemple complet (${b.t.split('\n').length} lignes)</summary>`:''}<div style="display:flex;justify-content:flex-end"><button class="btn" data-copy="${ci++}">Copier</button></div><pre data-c>${esc(b.t)}</pre>${big?'</details>':''}`}
  }
  const used=Object.entries(TSEC).filter(([,v])=>v===i).map(([k])=>k);
  if(used.length)h+=`<p class="hint">Utilisée dans l'interface pour : ${[...CATS,CAT.biomes].filter(c=>used.includes(c.tpl)).map(c=>c.n).join(', ')}. Ouvre un élément de ces onglets pour voir son squelette pré-rempli.</p>`;
  return h+'</div>';
}
/* ===== Atelier de fiches ===== */
const DM=['contondant','perforant','tranchant','feu','froid','foudre','acide','poison','necrotique','radiant','psychique','force','tonnerre'];
const CARS=[['force','Force'],['dexterite','Dextérité'],['constitution','Constitution'],['intelligence','Intelligence'],['sagesse','Sagesse'],['charisme','Charisme']];
const LICO=['srd','generique','renomme'],VERO=['','v1','patch','ecarte'];
const N=(k,l,min,max,d=0,st=1,u='')=>({k,l,t:'n',min,max,d,st,u});
const S=(k,l)=>({k,l,t:'s'}),A=(k,l)=>({k,l,t:'a'}),O=(k,l,o)=>({k,l,t:'o',o}),R=(k,l,ty)=>({k,l,t:'r',ty}),B=(k,l)=>({k,l,t:'b'});
const L=(k,l,cols,add)=>({k,l,t:'l',cols,add});
const ID=[S('nom','Nom'),S('id','Identifiant'),A('description','Description')];
const META=[O('licence','Licence',LICO),O('version','Tri',VERO)];
const CARF=d=>CARS.map(([k,l])=>N('caracteristiques.'+k,l,1,30,d));
const FT={
 sort:{n:'Sort',pl:'Sorts',base:1,cat:'sorts',s:[
  {h:'Identité',f:[...ID,O('ecole','École',['abjuration','divination','enchantement','evocation','illusion','invocation','necromancie','transmutation']),S('classes','Classes qui l\'apprennent'),...META]},
  {h:'Lancement',c:1,f:[N('niveau','Niveau du sort',0,9,1),N('cout_energie','Coût en mana',0,13,2),N('portee','Portée',0,60,6,1,'cases'),N('zone','Zone (rayon)',0,20,0,1,'cases'),N('duree','Durée',0,600,0,1,'tours'),O('cible','Cible',['une_creature','soi','plusieurs','zone']),B('concentration','Concentration'),B('rituel','Rituel')]},
  {h:'Effet',c:1,f:[O('resolution','Comment il touche',['attaque','sauvegarde','automatique']),O('sauvegarde_stat','Sauvegarde de la cible',['',...CARS.map(c=>c[0])]),O('degats_type','Type d\'effet',['',...DM,'soin']),N('des.nombre','Nombre de dés',0,40,1),N('des.faces','Faces du dé',0,12,6,2),N('des.bonus','Bonus fixe',-10,40,0),N('par_niveau_sup','Dés en plus par niveau au-dessus',0,5,0),B('moitie_si_reussite','Moitié des dégâts si la cible résiste'),S('etat_inflige','État infligé (identifiant)')]}]},
 capacite:{n:'Capacité de classe',pl:'Capacités de classe',base:1,cat:'capacites',s:[
  {h:'Identité',f:[...ID,S('classe','Classe(s)'),O('type','Type',['passive','action','action_bonus','reaction']),...META]},
  {h:'Utilisation',c:1,f:[N('niveau_obtention','Niveau obtenu',1,20,1),O('recharge','Recharge',['illimitee','par_combat','repos_court','repos_moyen','repos_long','par_jour']),N('utilisations','Utilisations',0,20,1),N('cout_energie','Coût en énergie',0,100,0),N('duree','Durée',0,100,0,1,'tours')]},
  {h:'Effet',c:1,f:[N('bonus_attaque','Bonus d\'attaque',-5,10,0,1,'+'),N('bonus_degats','Dégâts en plus',-5,40,0),N('bonus_ca','Bonus de CA',-5,10,0),N('bonus_deplacement','Déplacement',-3,10,0,1,'cases'),N('pv_soignes','PV soignés',0,200,0),N('resistance_pct','Dégâts subis réduits',0,100,0,25,'%'),O('avantage','Avantage ou désavantage',['','avantage_attaque','desavantage_ennemis']),S('effet','Effet spécial')]}]},
 don:{n:'Don',pl:'Dons',base:1,cat:'dons',s:[
  {h:'Identité',f:[...ID,O('categorie','Catégorie',['general','origine','style_de_combat','faveur_epique','espece']),N('niveau_min','Niveau minimum',1,20,4),S('prerequis','Prérequis'),...META]},
  {h:'Bonus de caractéristiques',c:1,f:CARS.map(([k,l])=>N('bonus.'+k,l,-2,2))},
  {h:'Bonus de combat',c:1,f:[N('bonus.attaque','Bonus d\'attaque',-5,5,0),N('bonus.degats','Dégâts en plus',-5,10,0),N('bonus.ca','Bonus de CA',-5,5,0),N('bonus.initiative','Initiative',-5,10,0),N('bonus.pv_par_niveau','PV par niveau',-2,5,0),N('bonus.deplacement','Déplacement',-3,5,0,1,'cases'),N('competences','Compétences en plus',0,5,0)]},
  {h:'Effet',f:[A('effet','Effet spécial')]}]},
 etat:{n:'État ou malus',pl:'États et malus',base:1,cat:'etats',s:[
  {h:'Identité',f:[...ID,O('famille','Famille',['etat','malediction','maladie','blessure_durable','environnement','objet_maudit']),...META]},
  {h:'Effet en combat',c:1,f:[O('attaques_faites','Ses attaques',['normal','desavantage','avantage','impossible']),O('attaques_subies','Attaques contre lui',['normal','avantage','desavantage']),N('modif_attaque','Bonus d\'attaque',-10,10,0),N('modif_ca','CA',-10,10,0),N('modif_deplacement_pct','Déplacement',-100,100,0,25,'%'),N('degats_par_tour','Dégâts par tour',0,50,0),N('perte_tour_pct','Risque de perdre son tour',0,100,0,10,'%')]},
  {h:'Durée et fin',c:1,f:[N('duree','Durée',0,1000,0,1,'tours'),O('fin','Comment il se termine',['fin_de_duree','jet_de_sauvegarde','soin','levee_de_malediction','repos_long','permanent']),O('sauvegarde_stat','Sauvegarde',['',...CARS.map(c=>c[0])]),N('sauvegarde_dd','Difficulté (DD)',0,30,12)]}]},
 particularite:{n:'Particularité',pl:'Particularités',base:1,cat:'particularites',s:[
  {h:'Identité',f:[...ID,O('type','Type',['bonus','malus','mixte','biome','objet']),O('cible','S\'applique à',['personnage','monstre','biome','objet','toutes']),O('origine','Vient de',['anomalie_compensee','anomalie_benie','les_deux']),...META]},
  {h:'Caractéristiques',c:1,f:CARS.map(([k,l])=>N('bonus.'+k,l,-10,10))},
  {h:'Effet',c:1,f:[N('modif_pv_pct','PV max',-75,200,0,25,'%'),N('modif_chance','Chance de réussite',-50,50,0,5,'%'),N('modif_degats_pct','Dégâts',-75,200,0,25,'%'),N('modif_ca','CA',-10,10,0),N('modif_initiative','Initiative',-10,20,0),N('modif_deplacement','Déplacement',-5,10,0,1,'cases'),N('poids','Poids au tirage',0,100,10,5),S('effet','Effet spécial')]}]},

 faction:{n:'Faction',pl:'Factions',base:1,cat:'factions',s:[
  {h:'Identité',f:[...ID,O('type','Type',['royaume','peuple','guilde','ordre_religieux','ordre_militaire','cercle_druidique','academie_magie','societe_secrete','culte','mercenaires','tribu','cour_feerique','puissance_planaire','vol_de_dragons']),O('alignement','Alignement',['loyal_bon','neutre_bon','chaotique_bon','loyal_neutre','neutre','chaotique_neutre','loyal_mauvais','neutre_mauvais','chaotique_mauvais','sans_alignement']),S('inspire_de','Inspiré de (D&D)'),...META]},
  {h:'Membres et territoire',c:1,f:[S('especes','Espèces'),S('classes','Classes courantes'),S('chef','Chef'),R('base','Base principale','structure'),S('biomes','Biomes'),N('taille','Taille',0,1000000,1000,100,'membres'),N('puissance','Puissance',1,10,5)]},
  {h:'Objectifs',f:[A('objectifs','Objectifs'),A('ideaux','Idéaux')]},
  {h:'Le joueur et la faction',c:1,f:[B('rejoignable','Le joueur peut la rejoindre'),B('jouable_1v1','Faction de départ en 1 contre 1'),O('attitude_depart','Attitude envers un inconnu',['hostile','indifferent','amical']),N('reputation_depart','Réputation au départ',-50,50,0),N('gain_mission','Gain par mission',0,10,1),N('perte_trahison','Perte en cas de trahison',0,50,10)]},
  {h:'Rangs',f:[L('rangs','Rangs',[S('nom','Nom du rang'),N('seuil','Réputation',-50,50,1),S('avantage','Ce qu\'il rapporte')],{nom:'Nouveau rang',seuil:1,avantage:''})]},
  {h:'Relations avec les autres factions',f:[L('relations','Relations',[R('faction','Faction','faction'),O('relation','Relation',['guerre','hostilite','mefiance','neutralite','paix','alliance','vassal','suzerain'])],{faction:'',relation:'neutralite'})]},
  {h:'Dans le monde (villes PNJ)',c:1,f:[N('villes_depart','Villes au départ',0,20,1),N('expansion','Expansion',0,10,5),N('agressivite','Agressivité',0,10,5),N('diplomatie','Diplomatie',0,10,5)]},
  {h:'Avantages',c:1,f:[N('remise_max_pct','Remise au plus haut rang',0,50,10,5,'%'),S('services','Services'),S('recrutables','Recrutables'),S('liens_monstres','Monstres liés')]}]},
 lien:{n:'Lien',pl:'Liens',base:1,cat:'liens',s:[
  {h:'Identité',f:[...ID,O('famille','Famille',['attitude','relation_faction','reputation','lien_monstre','lien_personnage','cohesion','lien_groupe']),S('cibles','Cibles (types séparés par des virgules)'),S('inspire_de','Inspiré de (D&D)'),...META]},
  {h:'Créer le lien',c:1,f:[O('methode','Méthode',['automatique','persuasion','dressage','sort','capacite','paiement','evenement']),O('stat_utilisee','Stat utilisée',['',...CARS.map(c=>c[0])]),N('difficulte','Difficulté (DD)',0,30,0),N('difficulte_par_fp','Difficulté en plus par FP',0,5,0),N('int_max_cible','Intelligence max de la cible (0 = aucune)',0,30,0),N('niveau_min','Niveau minimum',1,20,1),S('sort_requis','Sort requis'),S('classe_requise','Classe requise'),N('cout_or','Coût',0,100000,0,10,'or')]},
  {h:'Effets',c:1,f:[O('controle','Contrôle',['aucun','conseil','ordres','total']),N('loyaute_initiale','Loyauté de départ',0,100,50,5),N('seuil_trahison','Seuil de trahison',0,100,0,5),N('duree','Durée',0,1000,0),O('duree_unite','Unité de durée',['permanent','tours','heures','jours']),N('nombre_max','Nombre maximum',0,50,1),O('avantage','Pour le persuader',['','avantage','desavantage']),N('modif_prix_pct','Prix chez ses marchands',-50,100,0,5,'%'),B('combat_possible','Attaque à vue')]},
  {h:'Effets sur le groupe',c:1,f:[N('cohesion_min','Affinité ou cohésion min',-100,100,0,5),N('cohesion_max','Affinité ou cohésion max',-100,100,100,5),N('bonus_reussite_pct','Chance de réussite',-50,50,0,5,'%'),N('bonus_degats_pct','Dégâts',-50,50,0,5,'%'),N('bonus_ca','CA',-5,5,0),N('bonus_initiative','Initiative',-5,5,0),N('xp_bonus_pct','Expérience',-50,50,0,5,'%'),N('portee_cases','Distance max entre eux (0 = partout)',0,20,0,1,'cases'),N('chance_depart_pct','Chance de quitter le groupe',0,100,0,5,'%/semaine')]},
  {h:'Ce qui fait bouger l\'affinité',f:[L('evenements','Événements',[S('evenement','Événement'),N('points','Points',-50,50,2)],{evenement:'',points:2}),L('depart','Affinité de départ',[S('evenement','Situation'),N('points','Points',-50,50,10)],{evenement:'',points:10})]},
  {h:'Ce qui change la chance',f:[L('modificateurs','Modificateurs',[O('source','Source',['classe','espece','particularite','faction','reputation','sort','objet','etat_monstre','lieu','attitude','alignement','lien_existant']),S('condition','Condition'),N('valeur','Effet',-99,99,10,5,'%')],{source:'classe',condition:'',valeur:10})]},
  {h:'Fin du lien',c:1,f:[O('rupture','Rupture',['jamais','fin_de_duree','loyaute_zero','sauvegarde','mort_du_maitre','trahison','paiement_arrete','evenement']),N('entretien_or','Entretien',0,1000,0,0.05,'or/jour'),A('effet','Effet spécial')]}]},

 evenement:{n:'Événement',pl:'Événements',base:1,cat:'evenements',s:[
  {h:'Identité',f:[S('nom','Nom'),S('id','Identifiant'),A('description','Description'),O('famille','Famille',['guerre','diplomatie','politique','monstres','catastrophe','magie','economie','religion','peuplement','aventuriers']),S('inspire_de','Inspiré de (D&D)'),...META]},
  {h:'Qui y prend part',c:1,f:[O('acteurs','Acteurs',['villes','village','factions','especes','monstres','tout_le_monde']),N('nombre_camps','Nombre de camps',0,6,2,1,''),S('factions','Factions possibles'),S('especes','Espèces possibles'),S('monstres','Monstres concernés')]},
  {h:'Où et quand',c:1,f:[S('biomes','Biomes'),O('lieu','Lieu',['ville','village','case_sauvage','structure','route','region','carte_entiere']),N('rayon','Rayon touché',0,50,0,1,'cases'),N('mois_min','À partir du mois',0,240,1,1,''),N('mois_max','Au plus tard au mois (0 = jamais)',0,240,0,1,''),N('preparation_mois','Mois de préparation',0,120,0,1,'mois')]},
  {h:'Tirage par la seed',c:1,f:[O('rarete','Rareté',['commun','peu_commun','rare','tres_rare','legendaire']),N('chance_pct','Chance d\'être dans la partie',0,100,50,5,'%'),N('max_par_partie','Maximum par partie',0,20,1,1,''),B('recurrent','Peut revenir'),N('intervalle_mois','Écart entre deux fois',0,120,0,1,'mois'),O('equite_1v1','En 1 contre 1',['symetrique','neutre','solo_seulement'])]},
  {h:'Déclencheur',f:[O('declencheur','Déclenché par',['date_tiree','condition','date_et_condition']),A('condition','Cause (condition)'),B('evitable','Le joueur peut l\'empêcher'),S('comment_eviter','Comment l\'empêcher')]},
  {h:'Résolution',c:1,f:[O('resolution','Comment il se règle',['calcul','plan_si_joueur','quete','automatique']),S('facteurs','Ce qui décide du résultat'),N('duree_mois','Durée',0,60,1,1,'mois')]},
  {h:'Ce qu\'il change',c:1,f:[A('effets_carte','Sur la carte'),N('modif_prix_pct','Prix dans la zone',-50,200,0,5,'%'),N('modif_population_pct','Habitants ou monstres touchés',-100,100,0,5,'%'),S('monstres_apparus','Monstres qui apparaissent'),S('structure_creee','Structure créée'),S('quete','Quête proposée'),S('factions_changees','Relations ou factions changées')]}]},
 village:{n:'Village',pl:'Villages',base:1,cat:'villages',s:[
  {h:'Identité',f:[S('nom','Nom'),S('id','Identifiant'),A('description','Description'),O('type','Type',['hameau','village','bourg','camp','tribu','repaire','comptoir','forteresse']),S('inspire_de','Inspiré de (D&D)'),...META]},
  {h:'Habitants',f:[L('especes','Espèces et leur part',[S('espece','Espèce'),N('part_pct','Part',0,100,100,5,'%')],{espece:'',part_pct:0}),N('population_min','Habitants au départ (min)',0,100000,50,10,''),N('population_max','Habitants au départ (max)',0,100000,200,10,''),N('croissance','Croissance',0,10,5,1,'')]},
  {h:'Lieu',c:1,f:[S('biomes','Biomes'),S('placement','Placement'),N('par_carte_max','Maximum par carte',0,50,3,1,''),N('distance_min','Distance du joueur (min)',0,100,6,1,'cases'),O('equite_1v1','En 1 contre 1',['symetrique','neutre','solo_seulement'])]},
  {h:'Faction et attitude',c:1,f:[R('faction','Faction','faction'),O('attitude_depart','Attitude envers le joueur',['hostile','indifferent','amical']),B('commerce','Commerce possible'),B('recrutement','Recrutement possible')]},
  {h:'Bâtiments et défense',c:1,f:[S('batiments','Bâtiments au départ'),N('defense','Défense',0,10,2,1,''),N('soldats','Combattants',0,10000,10,5,''),N('richesse','Trésor',0,100000,100,10,'or')]},
  {h:'Dans le monde vivant',c:1,f:[N('expansion','Expansion',0,10,3,1,''),N('agressivite','Agressivité',0,10,3,1,''),S('evenements','Événements possibles'),A('apport','Ce qu\'il apporte au joueur')]}]},
 histoire:{n:'Histoire',pl:'Histoires',base:1,cat:'histoires',s:[
  {h:'Identité',f:[S('nom','Nom'),S('id','Identifiant'),A('description','Résumé (avec les {RÔLES})'),O('theme','Thème',['guerre','intrigue','invasion','monstres','catastrophe','economie','quete','mystere','peuplement','religion']),S('inspire_de','Inspiré de (D&D)'),...META]},
  {h:'Rôles que la seed remplit',f:[L('roles','Rôles',[S('role','Rôle (ex. DRAGON)'),O('type','Type',['monstre','faction','ville','village','pnj','lieu','objet','espece','biome']),S('filtre','Filtre (mot du catalogue)')],{role:'NOUVEAU',type:'monstre',filtre:''})]},
  {h:'Étapes',f:[L('etapes','Étapes',[R('evenement','Événement','evenement'),N('delai_mois','Mois après le début',0,120,0),S('texte','Ce qui se passe'),S('si_joueur','Ce que le joueur peut faire')],{evenement:'',delai_mois:0,texte:'',si_joueur:''})]},
  {h:'Fins possibles',f:[L('fins','Fins',[S('fin','Fin'),S('condition','Quand'),S('consequence','Conséquence')],{fin:'',condition:'',consequence:''})]},
  {h:'Tirage par la seed',c:1,f:[O('rarete','Rareté',['commun','peu_commun','rare','tres_rare','legendaire']),N('chance_pct','Chance d\'être dans la partie',0,100,50,5,'%'),N('max_par_partie','Maximum par partie',0,10,1),N('mois_min','À partir du mois',0,240,1),O('equite_1v1','En 1 contre 1',['symetrique','neutre','solo_seulement']),N('seed_essai','Seed d\'essai',1,9999,1)]}]},
 personnage:{n:'Personnage',pl:'Personnages',base:1,s:[
  {h:'Identité',f:[...ID,O('role','Rôle',['heros','compagnon']),R('espece','Espèce','espece'),S('lignee','Lignée'),R('classe','Classe','classe'),O('ia_par_defaut','IA par défaut',['offensif','defensif','soutien','prudent']),...META]},
  {h:'Progression',c:1,f:[O('tirage','Tirage des caractéristiques',['4d6_3_meilleurs','3d6','fixe']),N('niveau','Niveau',1,20,1),N('xp','Expérience',0,999999,0,100),N('points_a_repartir','Points à répartir',0,30),N('gain_par_niveau.pv_max','PV par niveau sans classe',1,20,5,1,'+ Con')]},
  {h:'Caractéristiques',c:1,f:CARF(10)},
  {h:'Compétences',c:1,f:['discretion','dressage','persuasion','perception','artisanat','survie','soins','connaissances'].map(k=>N('competences.'+k,k[0].toUpperCase()+k.slice(1),0,20))},
  {h:'Équipement',f:[R('equipement.main_principale','Arme principale','arme'),R('equipement.main_secondaire','Main secondaire (arme)','arme'),R('equipement.bouclier','Main secondaire (bouclier)','accessoire'),R('equipement.tete','Tête','accessoire'),R('equipement.torse','Torse','accessoire'),R('equipement.cou','Cou','accessoire'),R('equipement.anneau_1','Anneau 1','accessoire'),R('equipement.anneau_2','Anneau 2','accessoire')]},
  {h:'Compagnon seulement',c:1,f:[N('recrutement.cout_or','Coût de recrutement',0,5000,0,10,'or'),N('recrutement.entretien_par_tour','Entretien par tour',0,100,0,1,'or'),N('loyaute','Loyauté',0,100,60,5)]}]},
 monstre:{n:'Monstre',pl:'Monstres',base:1,cat:'monstres',s:[
  {h:'Identité',f:[...ID,O('type_creature','Type',['aberration','bete','celeste','artificiel','dragon','elementaire','fee','fielon','geant','humanoide','monstruosite','vase','plante','mort_vivant']),O('rang','Rang',['commun','elite','rare','boss']),O('comportement','Comportement',['agressif','territorial','passif','fuyard','meute','embuscade']),R('variante_de','Variante de','monstre'),R('variante','Variante appliquée','variante'),...META]},
  {h:'Expérience et groupe',c:1,f:[N('xp_donnee','XP donnée',0,50000,50,25),N('taille','Taille',1,3,1,1,'cases'),N('groupe.min','Groupe min',1,20,1),N('groupe.max','Groupe max',1,20,1)]},
  {h:'Caractéristiques',c:1,f:[O('tirage','Variation des caractéristiques',['plus_moins_2','fixe']),...CARF(10)]},
  {h:'Stats de combat',c:1,f:[O('fp','Facteur de puissance (FP)',['0','1/8','1/4','1/2',...Array.from({length:30},(_,k)=>String(k+1))]),S('stats_combat.des_de_vie','Dés de vie (ex. 2d8+2)'),N('stats_combat.pv_max','PV moyens',1,2000,10),N('stats_combat.ca','Classe d\'armure (CA)',1,30,12),N('stats_combat.bonus_attaque','Bonus d\'attaque',-5,20,3,1,'+'),N('stats_combat.initiative','Initiative',-5,15,0,1,'+'),N('stats_combat.energie_max','Mana (si lanceur de sorts)',0,200,0,1)]},
  {h:'Mouvement et sens',c:1,f:[N('mouvement.marche','Marche',0,24,6,1,'cases'),N('mouvement.vol','Vol',0,20,0,1,'cases'),N('mouvement.nage','Nage',0,20,0,1,'cases'),N('mouvement.fouissement','Fouissement',0,20,0,1,'cases'),N('sens.vision','Vision',0,20,6,1,'cases'),N('sens.vision_nuit','Vision de nuit',0,20,0,1,'cases'),N('sens.odorat','Odorat',0,20,0,1,'cases')]},
  {h:'Résistances (%)',c:1,f:DM.map(k=>N('resistances.'+k,k[0].toUpperCase()+k.slice(1),-100,100,0,25,'%'))},
  {h:'Attaques',f:[L('attaques','Attaques',[S('nom','Nom'),O('type_degats','Dégâts',DM),N('min','Dégâts min',0,500,1),N('max','Dégâts max',0,500,4),N('portee','Portée',1,20,1,1,'cases')],{nom:'Attaque',type_degats:'contondant',min:1,max:4,portee:1})]},
  {h:'Lien (apprivoiser ou pacte)',c:1,f:[B('lien.possible','Lien possible'),O('lien.methode','Méthode',['apprivoiser','pacte']),O('lien.stat_utilisee','Stat utilisée',CARS.map(c=>c[0])),N('lien.chance_base','Chance de base',1,99,40,5,'%'),N('lien.loyaute_initiale','Loyauté initiale',0,100,40,5),N('lien.seuil_trahison','Seuil de trahison',0,100,10,5)]}]},
 biome:{n:'Biome',pl:'Biomes',base:1,cat:'biomes',s:[
  {h:'Identité',f:[...ID,O('famille','Famille',['terrestre','aquatique','souterrain','plan']),...META]},
  {h:'Génération de la carte',c:1,f:[N('generation.temperature.min','Température min',0,100,30,5),N('generation.temperature.max','Température max',0,100,70,5),N('generation.humidite.min','Humidité min',0,100,40,5),N('generation.humidite.max','Humidité max',0,100,80,5),N('generation.altitude.min','Altitude min',0,100,10,5),N('generation.altitude.max','Altitude max',0,100,60,5),N('generation.part_carte_pct','Part de la carte',0,100,10,5,'%')]},
  {h:'Types de cases',f:[L('cases','Cases',[S('nom','Nom'),N('proportion_pct','Part',0,100,50,5,'%'),N('cout_deplacement','Coût',0,5,1),N('bonus_ca','Couvert (CA)',0,5,0),N('modif_vision','Vision',-5,5),N('nourriture','Nourr.',0,10,1),N('production','Prod.',0,10,1),N('or','Or',0,10),N('mana','Mana',0,10)],{nom:'Nouvelle case',proportion_pct:10,cout_deplacement:1,bonus_ca:0,modif_vision:0,nourriture:1,production:1,or:0,mana:0})]},
  {h:'Ressources',f:[L('ressources','Ressources',[R('id','Ressource','ressource'),N('frequence_pct','Fréquence',0,100,10,1,'%'),N('rendement','Rendement',0,20,1)],{id:'',frequence_pct:10,rendement:1})]},
  {h:'Rencontres',f:[L('rencontres','Rencontres',[R('monstre','Monstre','monstre'),N('poids','Poids',0,100,10),N('niveau_min','Niv. min',1,30,1),N('niveau_max','Niv. max',1,30,3),N('groupe_min','Groupe min',1,20,1),N('groupe_max','Groupe max',1,20,3),O('moment','Moment',['toujours','jour','nuit']),O('rang','Rang',['commun','elite','rare','boss'])],{monstre:'',poids:10,niveau_min:1,niveau_max:3,groupe_min:1,groupe_max:3,moment:'toujours',rang:'commun'})]}]},
 arme:{n:'Arme',pl:'Armes',base:1,cat:'armes',s:[
  {h:'Identité',f:[...ID,O('categorie','Catégorie',['simple','guerre','exotique']),O('famille','Famille',['epee','hache','masse','lance','hast','arc','arbalete','jet','baton','focaliseur']),O('mains','Mains',['une','deux','polyvalente']),O('stat_attaque','Stat d\'attaque',['force','dexterite','au_choix']),O('maitrise_arme','Maîtrise',['','affaiblissement','renversement','ralentissement','repousser','entaille','saignement','coup_bas']),O('rarete','Rareté',['commune','peu_commune','rare','tres_rare','legendaire']),...META]},
  {h:'Combat',c:1,f:[O('qualite','Qualité',['ordinaire','mediocre','superieure']),O('degats_type','Type de dégâts',DM),N('degats_max','Dégâts max (D&D)',1,40,8),N('degats_deux_mains.max','Max à deux mains',0,40,0),N('bonus_precision','Bonus d\'attaque (enchantement)',0,3,0,1,'+'),N('critique.chance','Coup critique',1,50,5,1,'%'),N('portee.min','Portée min',1,20,1,1,'cases'),N('portee.max','Portée max',1,20,1,1,'cases'),N('portee_lancer','Portée de lancer',0,20,0,1,'cases')]},
  {h:'Usage et économie',c:1,f:[N('prerequis.force_min','Force minimum',0,30),N('poids','Poids',0,50,1,0.1,'kg'),N('prix','Prix',0,100000,10,5,'or')]},
  {h:'Ce qui la fait varier',f:[R('materiau','Matériau','materiau'),R('amelioration','Amélioration','amelioration')]}]},
 espece:{n:'Espèce',pl:'Espèces',base:1,cat:'especes',s:[
  {h:'Identité',f:[...ID,B('jouable','Jouable'),...META]},
  {h:'Corps',c:1,f:[N('taille','Taille',1,3,1,1,'cases'),N('deplacement','Déplacement',1,12,6,1,'cases'),N('nage','Nage',0,10,0,1,'cases'),N('vol','Vol',0,10,0,1,'cases'),N('vision_nuit','Vision de nuit',0,20,0,1,'cases'),N('duree_vie','Durée de vie',10,1000,80,10,'ans'),N('age_adulte','Âge adulte',5,200,18,1,'ans')]},
  {h:'Bonus de caractéristiques',c:1,f:CARS.map(([k,l])=>N('bonus.'+k,l,-5,5))},
  {h:'Résistances (%)',c:1,f:DM.map(k=>N('resistances.'+k,k[0].toUpperCase()+k.slice(1),-100,100,0,25,'%'))},
  {h:'Traits, lignées et monde',f:[S('competences_depart','Compétences de départ'),S('maitrises_depart','Maîtrises de départ'),A('traits','Traits propres à l\'espèce'),S('lignees','Lignées disponibles'),S('environnements','Environnements d\'origine'),S('langues','Langues'),S('relations','Espèces alliées ou ennemies')]}]},
 accessoire:{n:'Accessoire',pl:'Accessoires',base:1,cat:'equipement',s:[
  {h:'Identité',f:[...ID,O('categorie','Catégorie',['armure','bouclier','bijou','focaliseur','instrument','outil','consommable','harnachement','objet_magique','objet_lie_aux_monstres']),O('rarete','Rareté',['commune','peu_commune','rare','tres_rare','legendaire']),O('emplacement','Emplacement',['tete','cou','cape','torse','mains','poignets','ceinture','pieds','anneau','main_secondaire','monture','sac']),O('type_armure','Type d\'armure',['','legere','intermediaire','lourde']),S('prerequis','Prérequis'),...META]},
  {h:'Effets quand on le porte',c:1,f:[N('ca','CA de base (armure) ou bonus de CA',0,20,0),...CARS.map(([k,l])=>N('bonus.'+k,l,-5,5)),N('penalites.deplacement','Déplacement',-3,3,0,1,'cases'),N('penalites.discretion','Discrétion',-10,10)]},
  {h:'Effets à l\'usage',c:1,f:[S('effet','Effet (soin, bonus, état…)'),N('duree','Durée',0,50,0,1,'tours'),N('charges','Charges',0,50,0),B('rechargeable','Se recharge'),S('competence','Compétence associée')]},
  {h:'Matériau, enchantement et économie',c:1,f:[R('materiau','Matériau','materiau'),N('enchantement','Enchantement',0,3,0,1,'+'),N('poids','Poids',0,100,1,0.5,'kg'),N('prix','Prix',0,100000,10,5,'or'),N('empilable','Empilable',1,99,1)]}]},
 structure:{n:'Structure',pl:'Structures',base:1,cat:'structures',s:[
  {h:'Identité',f:[...ID,O('famille','Famille',['donjon','batiment_de_ville','lieu_magique']),O('version','Tri',VERO),S('environnements','Environnements possibles'),S('cases','Cases autorisées')]},
  {h:'Placement et taille',c:1,f:[N('taille','Taille',1,9,1,1,'cases'),N('frequence','Fréquence sur la carte',0,100,5,1,'%')]},
  {h:'Construction (bâtiments de ville)',c:1,f:[N('cout.or','Coût en or',0,100000,100,10,'or'),S('cout.materiaux','Matériaux nécessaires'),N('duree','Durée',0,50,3,1,'tours'),N('entretien','Entretien',0,500,1,1,'or/tour'),S('prerequis','Prérequis'),N('niveaux','Niveaux d\'amélioration',1,5,1)]},
  {h:'Fonctionnement',c:1,f:[N('production.nourriture','Nourriture',0,50,0,1,'/tour'),N('production.production','Production',0,50,0,1,'/tour'),N('production.or','Or',0,500,0,1,'/tour'),N('production.mana','Mana',0,50,0,1,'/tour'),S('services','Services'),S('recrutables','Unités recrutables'),S('fabricables','Objets fabricables'),S('effets_zone','Effets sur la zone')]},
  {h:'Défense (1 contre 1)',c:1,f:[N('points_structure','Points de structure',0,10000,100,10),N('armure','Classe d\'armure',0,30,15),N('defenseurs','Défenseurs',0,20),B('objectif_victoire','Objectif de victoire')]},
  {h:'Exploration (donjons)',c:1,f:[N('salles','Salles ou étages',0,50,0),N('niveau_min','Niveau des monstres min',1,30,1),N('niveau_max','Niveau des monstres max',1,30,3),R('boss','Boss','monstre'),N('pieges_detection','Détection des pièges',0,100,50,5,'%'),N('reapparition','Réapparition',0,100,0,1,'tours')]}]},
 classe:{n:'Classe',pl:'Classes',mod:'personnage',cat:'classes',s:[
  {h:'Identité',f:[...ID,S('role_combat','Rôle en combat'),O('stat_principale','Stat principale',CARS.map(c=>c[0])),S('maitrises','Maîtrises (armes, armures)'),...META]},
  {h:'Points de vie',c:1,f:[O('type','Type',['complete','simplifiee']),N('pv_depart','PV au niveau 1',1,20,10,1,'+ Con'),N('pv_par_niveau','PV par niveau',1,20,6,1,'+ Con')]},
  {h:'Bonus de caractéristiques',c:1,f:CARS.map(([k,l])=>N('bonus.'+k,l,-5,10))},
  {h:'Bonus de combat',c:1,f:[N('bonus.attaque','Bonus d\'attaque',-5,10),N('bonus.ca','Bonus de CA',-5,10),N('bonus.initiative','Initiative',-5,10),N('bonus.critique','Coup critique en plus',0,20,0,5,'%'),N('bonus.deplacement','Déplacement',-3,5,0,1,'cases')]},
  {h:'Magie et ressources',f:[O('incantation.type','Magie',['aucune','complete','demi','pacte']),O('incantation.carac','Carac. de lancement',['',...CARS.map(c=>c[0])]),O('incantation.sorts','Sorts',['','connus','prepares','grimoire']),S('ressource.nom','Énergie (nom)'),S('ressource.max','Énergie (maximum)'),O('ressource.recharge','Énergie revient au',['','repos_court','repos_moyen','repos_long']),S('sauvegardes','Sauvegardes maîtrisées'),S('sous_classe','Sous-classe libre')]},
  {h:'Capacités par niveau',f:[L('progression','Niveaux',[N('niveau','Niveau',1,20,1),S('capacites','Capacités')],{niveau:1,capacites:''})]}]},
 amelioration:{n:'Amélioration d\'arme',pl:'Améliorations d\'arme',mod:'arme',s:[
  {h:'Identité',f:[...ID,O('rarete','Rareté',['commune','peu_commune','rare','tres_rare','legendaire'])]},
  {h:'Effet sur l\'arme',c:1,f:[N('niveau','Niveau (+1 à +3)',0,5,1),N('degats_min','Dégâts min',-10,50,1),N('degats_max','Dégâts max',-10,50,1),N('bonus_precision','Bonus d\'attaque',-5,5,1,1,'+'),N('critique_chance','Coup critique',-10,30,0,1,'%'),N('portee_max','Portée max',-5,10,0,1,'cases')]},
  {h:'Coût de l\'amélioration',c:1,f:[N('cout.or','Or',0,100000,100,10,'or'),N('cout.tours','Tours de forge',0,50,2),S('cout.materiaux','Matériaux nécessaires')]}]},
 variante:{n:'Variante de monstre',pl:'Variantes de monstre',mod:'monstre',s:[
  {h:'Identité',f:[...ID]},
  {h:'Effet sur le monstre',c:1,f:[N('pv_pct','PV',-50,500,25,10,'%'),N('ca','CA',-5,10,1),N('bonus_attaque','Bonus d\'attaque',-5,10,1),N('initiative','Initiative',-5,10,0),N('xp_pct','XP donnée',-50,500,50,10,'%'),N('taille','Taille',-2,2,0,1,'cases')]}]},
 materiau:{n:'Matériau',pl:'Matériaux',mod:'arme',cat:'materiaux',s:[
  {h:'Identité',f:[...ID,O('famille','Famille',['metal_commun','metal_precieux','metal_special','metal_legendaire','metal_planaire','bois','bois_special','matiere_animale','matiere_monstrueuse','composante','textile','gemme','mineral','vegetal','matiere_planaire','matiere_necrotique','matiere_celeste']),...META]},
  {h:'Effet sur les objets',c:1,f:[N('modif_degats_pct','Dégâts des armes',-50,100,0,5,'%'),N('modif_armure_pct','Armure des armures',-50,100,0,5,'%'),N('modif_durabilite_pct','Durabilité',-50,100,0,5,'%'),N('multiplicateur_prix','Prix',0.5,50,1,0.5,'×'),N('multiplicateur_poids','Poids',0.1,5,1,0.1,'×')]},
  {h:'Bonus contre certaines cibles',f:[L('effets','Bonus',[S('condition','Condition (ex. cible_tag:lycanthrope)'),N('valeur','Dégâts en plus',-100,300,25,5,'%')],{condition:'cible_type:',valeur:25})]},
  {h:'Récolte',f:[S('recolte.batiment','Bâtiment'),S('recolte.environnements','Biomes (séparés par des virgules)')]}]},
 ressource:{n:'Ressource',pl:'Ressources',mod:'biome',s:[
  {h:'Identité',f:[...ID,O('type','Type',['materiau','nourriture','luxe','magique']),R('materiau','Matériau obtenu','materiau'),S('requiert','Condition (ex. batiment:scierie)')]},
  {h:'Valeurs',c:1,f:[N('rendement','Rendement par tour',0,20,1),N('frequence_pct','Fréquence de base',0,100,10,1,'%')]}]}
};
const FORDER=['sort','capacite','don','etat','particularite','personnage','espece','monstre','arme','accessoire','structure','biome','classe','materiau','amelioration','variante','ressource','faction','lien','evenement','village','histoire'];
const CAT2T={batiments:'structure',histoires:'histoire',evenements:'evenement',villages:'village',factions:'faction',liens:'lien',sorts:'sort',capacites:'capacite',dons:'don',etats:'etat',particularites:'particularite',monstres:'monstre',biomes:'biome',environnements:'biome',armes:'arme',classes:'classe',materiaux:'materiau',especes:'espece',equipement:'accessoire',structures:'structure'};
let F={};try{F=JSON.parse(localStorage.getItem('fiches-jeu')||'{}')}catch(e){}
const saveF=()=>{try{localStorage.setItem('fiches-jeu',JSON.stringify(F))}catch(e){}};
const gp=(o,p)=>p.split('.').reduce((a,k)=>a==null?undefined:a[k],o);
const sp=(o,p,v)=>{const ks=p.split('.');let a=o;for(const k of ks.slice(0,-1)){if(typeof a[k]!=='object'||a[k]===null)a[k]={};a=a[k]}a[ks.at(-1)]=v};
const allF=t=>Object.entries(F).filter(([,f])=>f.type===t).sort((a,b)=>String(a[1].data.nom).localeCompare(String(b[1].data.nom),'fr'));
const byRef=(t,id)=>{if(!id)return null;const e=Object.values(F).find(f=>f.type===t&&f.data.id===id);return e?e.data:null};
const mod=c=>Math.floor((c-10)/2);
const sg=v=>(v>0?'+':'')+v;
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
function blankData(t){const d={};for(const s of FT[t].s)for(const f of s.f){if(f.t==='n')sp(d,f.k,f.d);else if(f.t==='l')sp(d,f.k,[]);else if(f.t==='b')sp(d,f.k,false);else if(f.t==='o')sp(d,f.k,f.o[0]);else sp(d,f.k,'')}return d}
const pend={};
function saveFiche(id){F[id].t=Date.now();saveF();clearTimeout(pend[id]);pend[id]=setTimeout(async()=>{if(!db)return;try{setSave('Enregistrement de la fiche…');const f=F[id];if(f)await db.collection('fiches').doc(id).set(JSON.parse(JSON.stringify(f)));delete pend[id];setSave('Fiche enregistrée en ligne.')}catch(e){setSave('Échec de l\'enregistrement de la fiche ('+(e&&e.code||'erreur')+'). Elle reste gardée dans ce navigateur.')}},700)}
function newId(){return 'f'+Date.now().toString(36)+Math.random().toString(36).slice(2,6)}
function createFiche(t,data,from){const id=newId();F[id]={type:t,data:Object.assign(blankData(t),data||{}),from:from||'',t:Date.now()};saveFiche(id);return id}
/* ----- calculs ----- */
function row(l,v,det,u=''){return {l,v,det,u}}
const MANA={complete:[4,6,14,17,27,32,38,44,57,64,73,73,83,83,94,94,107,114,123,133],demi:[0,4,6,6,14,14,17,17,27,27,32,32,38,38,44,44,57,57,64,64],pacte:[2,4,6,6,10,10,12,12,14,14,21,21,21,21,21,21,28,28,28,28]};
function manaDe(cl,nv){const t=MANA[(cl.incantation||{}).type];return t?t[Math.min(20,Math.max(1,nv))-1]:0}
function energieDe(cl,nv){return (cl.ressource||{}).nom&&nv>=2?nv:0}
const REPOS={repos_court:'repos court',repos_moyen:'repos moyen',repos_long:'repos long'};
const pmB=nv=>2+Math.floor(((nv||1)-1)/4);
const chance=(def,b)=>clamp((21-def+b)*5,1,99);
const FPXP={'0':10,'1/8':25,'1/4':50,'1/2':100,'1':200,'2':450,'3':700,'4':1100,'5':1800,'6':2300,'7':2900,'8':3900,'9':5000,'10':5900,'11':7200,'12':8400,'13':10000,'14':11500,'15':13000,'16':15000,'17':18000,'18':20000,'19':22000,'20':25000,'21':33000,'22':41000,'23':50000,'24':62000,'25':75000,'26':90000,'27':105000,'28':120000,'29':135000,'30':155000};
function lienBase(m){const cb=gp(m,'lien.chance_base');if(cb)return clamp(cb,1,99);const dd=gp(m,'lien.difficulte');if(dd)return clamp((21-dd)*5,1,99);const fp=String(m.fp||'0');return clamp(55-5*(fp.includes('/')?0:+fp),1,99)}
function lienDe(m){return byRef('lien',gp(m,'lien.methode')==='pacte'?'pacte':'apprivoisement')}
const CALC={
 faction(d){const rel=d.relations||[];const c=ks=>rel.filter(r=>ks.includes(r.relation)).length;
  const p=chance(15,5),adv=x=>clamp(Math.round(100-(100-x)*(100-x)/100),1,99),dis=x=>clamp(Math.round(x*x/100),1,99);
  const AT={hostile:'Hostile',indifferent:'Indifférent',amical:'Amical'};
  const o=[row('Alliés',c(['alliance','vassal','suzerain']),'alliance, vassal ou suzerain'),row('En paix ou neutres',c(['paix','neutralite']),''),row('Méfiants',c(['mefiance']),''),row('Ennemis',c(['hostilite','guerre']),`dont ${c(['guerre'])} en guerre ouverte`),
   row('Attitude envers un inconnu',AT[d.attitude_depart]||'—',`réputation de départ ${sg(d.reputation_depart||0)}`),
   row('Persuader un membre',`${dis(p)} / ${p} / ${adv(p)}`,'s\'il est hostile / indifférent / amical, avec Charisme +3 et maîtrise +2 contre une difficulté de 15','%')];
  if(d.villes_depart!=null)o.push(row('Dans le monde',`${d.villes_depart||0} ville${(d.villes_depart||0)>1?'s':''}`,`expansion ${d.expansion||0}/10, agressivité ${d.agressivite||0}/10 (chance de déclarer une guerre à chaque tour), diplomatie ${d.diplomatie||0}/10`));
  const rg=(d.rangs||[]).slice().sort((a,b)=>(a.seuil||0)-(b.seuil||0));
  for(const r of rg)o.push(row('Rang : '+(r.nom||'sans nom'),sg(r.seuil||0),(r.avantage||'')+(d.gain_mission&&r.seuil>0?` · environ ${Math.ceil(r.seuil/d.gain_mission)} mission${Math.ceil(r.seuil/d.gain_mission)>1?"s":""}`:'')));
  const inc=[];for(const r of rel){const f2=byRef('faction',r.faction);if(!f2)continue;const back=(f2.relations||[]).find(x=>x.faction===d.id);const exp={vassal:'suzerain',suzerain:'vassal'}[r.relation]||r.relation;if(!back||back.relation!==exp)inc.push(f2.nom)}
  o.push(row('Relations à vérifier',inc.length,inc.length?inc.join(', ')+' : la relation n\'est pas la même dans les deux fiches':'toutes les relations sont réciproques'));
  return o},
 lien(d){const o=[];if(d.famille==='cohesion'||d.famille==='lien_groupe'){const pl=x=>`de ${sg(x.cohesion_min??-100)} à ${sg(x.cohesion_max??100)}`;
  if(d.id==='cohesion_du_groupe'){const P=allF('lien').map(([,f])=>f.data).filter(x=>x.famille==='cohesion'&&x.id!==d.id).sort((a,b)=>(b.cohesion_min||0)-(a.cohesion_min||0));for(const x of P)o.push(row(x.nom,(x.bonus_reussite_pct?sg(x.bonus_reussite_pct)+' %':'±0'),pl(x)+(x.chance_depart_pct?`, ${x.chance_depart_pct} % de départs par semaine`:'')));const ex=[60,60,20,0,-20,40];const m=Math.round(ex.reduce((a,b)=>a+b,0)/ex.length);const pal=P.find(x=>m>=(x.cohesion_min??-100)&&m<=(x.cohesion_max??100));o.push(row('Exemple : héros principal + 3 secondaires',sg(m),`6 paires à ${ex.map(sg).join(', ')} → ${pal?pal.nom.toLowerCase():'?'}`))}
  else{o.push(row('S\'applique',pl(d),d.famille==='cohesion'?'cohésion du groupe':'affinité entre les deux membres du groupe'));if(d.bonus_reussite_pct)o.push(row('Chance de réussite',sg(d.bonus_reussite_pct)+' %',d.portee_cases?`si les deux sont à ${d.portee_cases} case${d.portee_cases>1?'s':''} ou moins`:'pour tout le groupe'));if(d.bonus_degats_pct)o.push(row('Dégâts',sg(d.bonus_degats_pct)+' %',''));if(d.bonus_ca)o.push(row('CA',sg(d.bonus_ca),''));if(d.bonus_initiative)o.push(row('Initiative',sg(d.bonus_initiative),''));if(d.xp_bonus_pct)o.push(row('Expérience',sg(d.xp_bonus_pct)+' %',''));if(d.chance_depart_pct)o.push(row('Départ d\'un membre',d.chance_depart_pct,'par semaine','%'));if(d.bonus_reussite_pct)o.push(row('Héros de base (55 %)',`${clamp(55+(d.bonus_reussite_pct||0),1,99)} %`,'chance de toucher une CA 15 avec ce lien'))}
  for(const e of (d.depart||[]))o.push(row('Départ : '+e.evenement,sg(e.points||0),''));for(const e of (d.evenements||[]))o.push(row(e.evenement,sg(e.points||0),'affinité'));return o}const adv=x=>clamp(Math.round(100-(100-x)*(100-x)/100),1,99),dis=x=>clamp(Math.round(x*x/100),1,99);const ap=x=>d.avantage==='avantage'?adv(x):d.avantage==='desavantage'?dis(x):x;
  if(d.stat_utilisee&&d.difficulte){const fp=[0,1,5,10,17].map(f=>ap(chance((d.difficulte||0)+(d.difficulte_par_fp||0)*f,5)));o.push(row('Réussite du héros de base',fp.join(' / '),d.difficulte_par_fp?'contre un monstre de FP 0 / 1 / 5 / 10 / 17, avec un bonus de +5':'avec un bonus de +5','%'))}
  else o.push(row('Réussite',{sort:'automatique',capacite:'automatique',paiement:'en payant',automatique:'automatique'}[d.methode]||'selon les événements',d.methode==='sort'?'si la cible rate sa résistance, quand le sort en a une':''));
  const CT={aucun:'Aucun',conseil:'Il t\'aide',ordres:'Il obéit',total:'Tu le joues'};
  o.push(row('Contrôle',CT[d.controle]||'—',''));
  o.push(row('Durée',d.duree_unite==='permanent'||!d.duree?'permanent':`${d.duree} ${d.duree_unite}`,''));
  if(d.famille==='lien_monstre'||d.famille==='lien_personnage')o.push(row('Loyauté de départ',d.loyaute_initiale||0,`trahison possible sous ${d.seuil_trahison||0}, il part à 0`));
  if(d.modif_prix_pct)o.push(row('Prix chez ses marchands',sg(d.modif_prix_pct)+' %',''));
  if(d.entretien_or)o.push(row('Entretien',d.entretien_or,'','or/jour'));
  const md=d.modificateurs||[];if(md.length){const SN={classe:'Classe',espece:'Espèce',particularite:'Particularité',faction:'Faction',reputation:'Réputation',sort:'Sort',objet:'Objet',etat_monstre:'État du monstre',lieu:'Lieu',attitude:'Attitude',alignement:'Alignement',lien_existant:'Lien existant'};for(const x of md)o.push(row(SN[x.source]||x.source,(x.valeur>=99?'auto':sg(x.valeur||0)+' %'),x.condition||''));const ex=allF('monstre').map(([,f])=>f.data).find(m=>gp(m,'lien.possible')&&lienDe(m)&&lienDe(m).id===d.id);if(ex){const b=lienBase(ex);o.push(row('Exemple : '+ex.nom,`${b} → ${clamp(b+25,1,99)}`,'chance de base, puis avec un héros de niveau 1 (+25 %), avant les bonus et malus','%'))}}
  const cb=String(d.cibles||'').split(/[,\s]+/).filter(Boolean);if(d.famille==='lien_monstre'&&cb.length){const m=allF('monstre').filter(([,f])=>(cb.includes('toutes')||cb.includes(f.data.type_creature))&&(!d.int_max_cible||(gp(f.data,'caracteristiques.intelligence')||10)<=d.int_max_cible));o.push(row('Monstres en fiche concernés',m.length,m.slice(0,6).map(([,f])=>f.data.nom).join(', ')))}
  return o},
 evenement(d){const o=[];const R={commun:'Commun',peu_commun:'Peu commun',rare:'Rare',tres_rare:'Très rare',legendaire:'Légendaire'};
  o.push(row('Dans la partie',(d.chance_pct||0)+' %',`${R[d.rarete]||'—'}, au plus ${d.max_par_partie||0} fois par partie${d.recurrent&&d.intervalle_mois?`, peut revenir tous les ${d.intervalle_mois} mois`:''}`));
  const a=d.mois_min||0,b=d.mois_max||0;o.push(row('Quand',b?`mois ${a} à ${b}`:`dès le mois ${a}`,`dès le tour ${Math.max(1,a*30)} en solo, le tour ${Math.max(1,a*4)} en 1 contre 1 (1 mois = 30 tours en solo, 4 en 1 contre 1)`));
  if(d.preparation_mois)o.push(row('Préparation',`${d.preparation_mois} mois`,'les camps se développent avant : le résultat change d\'une seed à l\'autre'));
  const RS={calcul:'Par le calcul',plan_si_joueur:'Calcul, ou plan si le joueur est là',quete:'Par une quête',automatique:'Tout seul'};o.push(row('Comment il se règle',RS[d.resolution]||'—',d.facteurs||''));
  const ch=[d.effets_carte&&'carte',d.modif_prix_pct&&'prix',d.modif_population_pct&&'habitants',d.monstres_apparus&&'monstres',d.structure_creee&&'structure',d.quete&&'quête',d.factions_changees&&'factions'].filter(Boolean);
  o.push(row('Garde-fou',ch.length?'OK':'À revoir',ch.length?'il change : '+ch.join(', '):'il ne change rien au jeu : Patch ou Écarté'));
  if(d.modif_prix_pct)o.push(row('Prix dans la zone',sg(d.modif_prix_pct)+' %',d.rayon?`sur ${d.rayon} cases autour`:''));
  if(d.modif_population_pct)o.push(row('Habitants ou monstres touchés',sg(d.modif_population_pct)+' %',''));
  const EQ={symetrique:'Placé pour chaque joueur, à la même distance',neutre:'Entre villes PNJ, à égale distance des joueurs',solo_seulement:'Seulement en solo'};o.push(row('En 1 contre 1',EQ[d.equite_1v1]||'—',''));
  o.push(row('Le joueur peut l\'empêcher',d.evitable?'oui':'non',d.evitable?(d.comment_eviter||''):''));
  return o},
 village(d){const o=[];const es=d.especes||[];const tot=es.reduce((a,e)=>a+(+e.part_pct||0),0);
  o.push(row('Espèces',es.length>1?`${es.length} espèces`:es.length?'1 espèce':'aucune',es.map(e=>`${e.espece} ${e.part_pct} %`).join(', ')+(tot!==100?` · total ${tot} % : il faut 100 %`:'')));
  const mn=d.population_min||0,mx=d.population_max||0;o.push(row('Habitants au départ',`${mn}–${mx}`,'tiré par la seed, puis il grandit avec les règles de la ville'));
  const p=Math.round((d.soldats||0)*(1+(d.defense||0)/10));o.push(row('Puissance en guerre',`${Math.round(p*.9)}–${Math.round(p*1.1)}`,`${d.soldats||0} combattants × (1 + défense ${d.defense||0} ÷ 10), ±10 % (provisoire)`));
  const fa=byRef('faction',d.faction);const AT={hostile:'Hostile',indifferent:'Indifférent',amical:'Amical'};
  o.push(row('Faction',fa?fa.nom:(d.faction?d.faction+' (fiche absente)':'indépendant'),`attitude envers le joueur : ${AT[d.attitude_depart]||'—'}`));
  const ap=[d.commerce&&'commerce',d.recrutement&&'recrues',d.apport&&'autres atouts'].filter(Boolean);
  o.push(row('Garde-fou',ap.length||d.attitude_depart==='hostile'?'OK':'À revoir',ap.length?'il apporte : '+ap.join(', '):d.attitude_depart==='hostile'?'ennemi : butin et réputation':'il n\'apporte rien au joueur'));
  return o},
 histoire(d){const o=[];const R={commun:'Commun',peu_commun:'Peu commun',rare:'Rare',tres_rare:'Très rare',legendaire:'Légendaire'};
  const et=(d.etapes||[]).slice().sort((a,b)=>(a.delai_mois||0)-(b.delai_mois||0)),rl=d.roles||[],fins=d.fins||[];
  o.push(row('Dans la partie',(d.chance_pct||0)+' %',`${R[d.rarete]||'—'}, au plus ${d.max_par_partie||0} fois, dès le mois ${d.mois_min||0}`));
  const last=et.length?(et[et.length-1].delai_mois||0):0;o.push(row('Durée',`${last} mois`,`${et.length} étapes, ${fins.length} fins possibles`));
  const miss=et.filter(e=>!byRef('evenement',e.evenement)).length;
  const txt=[d.description,...et.map(e=>e.texte+' '+e.si_joueur),...fins.map(f=>f.fin+' '+f.condition+' '+f.consequence)].join(' ');
  const used=[...new Set((txt.match(/\{[A-Z_0-9]+\}/g)||[]).map(x=>x.slice(1,-1)))],decl=rl.map(r=>r.role),und=used.filter(x=>!decl.includes(x));
  const ok=et.length>=2&&fins.length>=2&&!miss&&!und.length;
  o.push(row('Garde-fou',ok?'OK':'À revoir',[miss?`${miss} étape(s) sans événement du catalogue`:'chaque étape est un événement du catalogue',und.length?`rôles non déclarés : ${und.join(', ')}`:'tous les rôles sont déclarés',fins.length<2?'il faut au moins 2 fins':''].filter(Boolean).join(' · ')));
  let s=(+d.seed_essai||1)>>>0;const rnd=()=>{s=(s+0x6D2B79F5)>>>0;let t=s;t=Math.imul(t^t>>>15,t|1);t^=t+Math.imul(t^t>>>7,t|61);return((t^t>>>14)>>>0)/4294967296};
  const nm=i=>(i.lic==='wotc'&&i.alt?i.alt.split(/[,(]/)[0]:i.nom).replace(/\s*\(.*?\)/g,'').split(/,| et /)[0].trim();
  const CATR={monstre:'monstres',faction:'factions',ville:'villages',village:'villages',lieu:'structures',objet:'equipement',espece:'especes'};
  const NOMS=['Aldric','Brunhild','Cassian','Dariel','Elowen','Faramond','Gwenaël','Hildur','Isolde','Jorund','Kaelen','Liriel','Maëlis','Norwen','Orsolya','Perrin','Quentil','Ragna','Séverin','Tamsin','Ulric','Véra','Wendel','Yseult'];
  const pick=a=>a[Math.floor(rnd()*a.length)];const usedV=new Set(),val={};
  for(const r of rl){const f=norm(r.filtre||'');let a;
   if(r.type==='pnj'){const cl=items.filter(i=>i.cat==='classes'&&i.sub==='Classes de base');const nn=pick(NOMS);val[r.role]=`${nn} (${r.filtre?r.filtre:cl.length?pick(cl).nom.split(' (')[0].toLowerCase():'aventurier'})`;continue}
   if(r.type==='biome'){a=D.biomes.map(b=>b.nom).filter(n=>!f||norm(n).includes(f)).map(x=>'« '+x.toLowerCase()+' »')}
   else{let b=items.filter(i=>i.cat===CATR[r.type]);const fb=b.filter(i=>!f||norm(i.nom+' '+i.sub+' '+(i.alt||'')).includes(f));b=fb.length?fb:b;const v=b.filter(i=>tri[i.id]==='v1');a=(v.length?v:b).map(nm);if(r.type==='lieu')a=a.map(x=>'« '+x.toLowerCase()+' »')}
   if(!a.length)a=['?'];const free=a.filter(x=>!usedV.has(x));const x=pick(free.length?free:a);usedV.add(x);val[r.role]=x}
  const fill=t=>String(t||'').replace(/\{([A-Z_0-9]+)\}/g,(m,k)=>val[k]||m);
  o.push(row(`Essai avec la seed ${d.seed_essai||1}`,'',fill(d.description)));
  if(rl.length)o.push(row('Rôles tirés','',rl.map(r=>`${r.role} = ${val[r.role]}`).join(' · ')));
  for(const e of et){const ev=byRef('evenement',e.evenement);o.push(row(`Mois ${e.delai_mois||0} · ${ev?ev.nom:'événement absent'}`,'',fill(e.texte)+(e.si_joueur&&e.si_joueur!=='—'?` Le joueur peut : ${fill(e.si_joueur)}`:'')))}
  for(const f of fins)o.push(row(`Fin : ${fill(f.fin)}`,'',`${fill(f.condition)} → ${fill(f.consequence)}`));
  return o},
 sort(d){const o=[];const p=d.des||{};const n=p.nombre||0,f=p.faces||0,k=p.bonus||0;
  if(n&&f){const mn=n+k,mx=n*f+k,moy=Math.floor(n*(f+1)/2+k);o.push(row(d.degats_type==='soin'?'Soins':'Dégâts',`${Math.max(0,mn)}–${mx}`,`${n}d${f}${k?sg(k):''}, moyenne ${moy}${d.par_niveau_sup?`, +${d.par_niveau_sup}d${f} par niveau au-dessus`:''}`))}
  const res=d.resolution||'attaque';
  if(res==='attaque')o.push(row('Chance de toucher',chance(13,5)+' %','contre CA 13, lanceur niveau 1 avec carac 16 (+2 maîtrise +3)'));
  if(res==='sauvegarde'){const r=clamp((21-13+1)*5,1,99);o.push(row('La cible résiste',r+' %',`DD 13 (8 + 2 maîtrise + 3), cible avec ${d.sauvegarde_stat||'sa carac'} à +1${d.moitie_si_reussite?' ; moitié des dégâts si elle résiste':''}`))}
  if(res==='automatique')o.push(row('Touche','toujours','pas de jet'));
  if(d.etat_inflige){const sid=String(d.etat_inflige).replace(/^etats-/,'').replace(/_/g,'-');const it=byId['etats-'+sid];const ef=Object.values(F).find(f=>f.from==='etats-'+sid);o.push(row('État infligé',it?it.nom:d.etat_inflige,ef?(ef.data.description||''):it?(it.f.Effet||''):'état absent du catalogue'))}
  o.push(row('Coût',d.niveau?`${d.cout_energie||0} mana`:'gratuit',d.niveau?`sort de niveau ${d.niveau}, points de sort de D&D${d.niveau>=6?', 1 fois par repos long':''}`:'tour de magie, à volonté'));
  o.push(row('Portée',`${d.portee||0} cases`,`${((d.portee||0)*1.5).toLocaleString('fr')} m${d.zone?`, zone de ${d.zone} cases`:''}`));
  if(d.duree)o.push(row('Durée',`${d.duree} tours`,d.concentration?'concentration':''));
  return o},
 capacite(d){const o=[];const rec={illimitee:'sans limite',par_combat:'par combat',repos_court:'par repos court',repos_long:'par repos long',par_jour:'par jour'}[d.recharge||'illimitee'];
  o.push(row('Utilisations',d.recharge==='illimitee'?'illimitées':`${d.utilisations||0} ${rec}`,`dès le niveau ${d.niveau_obtention||1}${d.cout_energie?`, ${d.cout_energie} énergie`:''}`));
  const b=d.bonus_attaque||0,base=chance(13,5);let p=chance(13,5+b);
  if(d.avantage==='avantage_attaque')p=Math.round(100-(100-p)*(100-p)/100);
  if(b||d.avantage==='avantage_attaque')o.push(row('Chance de toucher',p+' %',`héros de base contre CA 13 : ${base} % sans la capacité`));
  if(d.bonus_degats)o.push(row('Dégâts en plus',sg(d.bonus_degats),'par coup'));
  if(d.bonus_ca)o.push(row('CA',sg(d.bonus_ca),`un loup touche à ${chance(13+d.bonus_ca,4)} % au lieu de ${chance(13,4)} %`));
  if(d.resistance_pct)o.push(row('Dégâts subis',`−${d.resistance_pct} %`,''));
  if(d.pv_soignes)o.push(row('PV soignés',d.pv_soignes,''));
  if(d.bonus_deplacement)o.push(row('Déplacement',sg(d.bonus_deplacement)+' cases',''));
  return o},
 don(d){const b=d.bonus||{};const o=[];const cs=CARS.map(([k,l])=>b[k]?`${l.slice(0,3)} ${sg(b[k])}`:'').filter(Boolean);
  o.push(row('Caractéristiques',cs.join(', ')||'aucune',''));
  if(b.attaque)o.push(row('Chance de toucher',chance(13,5+b.attaque)+' %',`héros de base contre CA 13 : ${chance(13,5)} % sans le don`));
  if(b.ca)o.push(row('CA',sg(b.ca),`un loup touche à ${chance(13+b.ca,4)} % au lieu de ${chance(13,4)} %`));
  if(b.pv_par_niveau)o.push(row('PV au niveau 20',sg(b.pv_par_niveau*20),`${sg(b.pv_par_niveau)} par niveau`));
  for(const [k,l] of [['degats','Dégâts en plus'],['initiative','Initiative'],['deplacement','Déplacement']])if(b[k])o.push(row(l,sg(b[k]),''));
  o.push(row('Disponible',`niveau ${d.niveau_min||1}`,d.prerequis||''));
  return o},
 etat(d){const o=[];const adj=(p,m)=>m==='avantage'?Math.round(100-(100-p)*(100-p)/100):m==='desavantage'?Math.round(p*p/100):m==='impossible'?0:p;
  const a=adj(chance(13,5+(d.modif_attaque||0)),d.attaques_faites);o.push(row('Ses attaques',a+' %',`héros de base contre CA 13 : ${chance(13,5)} % normalement`));
  const s=adj(chance(13+(d.modif_ca||0),4),d.attaques_subies);o.push(row('Un loup le touche à',s+' %',`${chance(13,4)} % normalement`));
  if(d.degats_par_tour)o.push(row('Dégâts par tour',d.degats_par_tour,d.duree?`${d.degats_par_tour*d.duree} au total sur ${d.duree} tours`:''));
  if(d.modif_deplacement_pct)o.push(row('Déplacement',`${Math.max(0,Math.round(6*(1+d.modif_deplacement_pct/100)))} cases`,'au lieu de 6'));
  if(d.perte_tour_pct)o.push(row('Perd son tour',d.perte_tour_pct+' %','à chaque tour'));
  if(d.fin==='jet_de_sauvegarde')o.push(row('S\'en libère',clamp((21-(d.sauvegarde_dd||0)+1)*5,1,99)+' %',`par tour, DD ${d.sauvegarde_dd||0}, sauvegarde à +1`));
  else o.push(row('Fin',{fin_de_duree:d.duree?`après ${d.duree} tours`:'à la fin de l\'effet',soin:'avec un soin',levee_de_malediction:'levée de malédiction',repos_long:'repos long',permanent:'permanent'}[d.fin||'fin_de_duree']||'',''));
  return o},
 particularite(d){const b=d.bonus||{};const o=[];const cs=CARS.map(([k,l])=>b[k]?`${l.slice(0,3)} ${sg(b[k])}`:'').filter(Boolean);
  if(cs.length)o.push(row('Caractéristiques',cs.join(', '),''));
  if(d.modif_pv_pct)o.push(row('PV du héros de base',Math.max(1,Math.round(10*(1+d.modif_pv_pct/100))),`10 normalement (${sg(d.modif_pv_pct)} %)`));
  if(d.modif_chance)o.push(row('Chance de toucher',clamp(chance(13,5)+d.modif_chance,1,99)+' %',`${chance(13,5)} % normalement`));
  if(d.modif_degats_pct)o.push(row('Dégâts de l\'épée longue',`${Math.max(1,Math.round(3*(1+d.modif_degats_pct/100)))}–${Math.max(1,Math.round(8*(1+d.modif_degats_pct/100)))}`,'3–8 normalement'));
  if(d.modif_ca)o.push(row('CA',sg(d.modif_ca),`un loup touche à ${chance(13+d.modif_ca,4)} % au lieu de ${chance(13,4)} %`));
  const same=allF('particularite').filter(([,f])=>f.data.origine===d.origine||f.data.origine==='les_deux'||d.origine==='les_deux');const tot=same.reduce((a,[,f])=>a+(f.data.poids||0),0)||1;
  o.push(row('Chance d\'être tirée',`${Math.round((d.poids||0)/tot*1000)/10} %`,`parmi les ${same.length} particularités de même origine (poids ${d.poids||0} sur ${tot})`));
  const per=d.origine==='anomalie_benie'?'1 entité sur 1 000':'1 % des entités';o.push(row('Apparaît sur',per,d.origine==='anomalie_benie'?'anomalie bénie':'anomalie avec contrepartie'));
  return o},

 personnage(d){const cl=byRef('classe',d.classe)||{};const b=cl.bonus||{};const es=byRef('espece',d.espece)||{};const eb=es.bonus||{};const out=[];const car={};
  const accs=['bouclier','tete','cou','anneau_1','anneau_2'].map(k=>byRef('accessoire',gp(d,'equipement.'+k))).filter(Boolean);
  const torse=byRef('accessoire',gp(d,'equipement.torse'));
  for(const [k] of CARS){car[k]=(gp(d,'caracteristiques.'+k)||0)+(b[k]||0)+(eb[k]||0)+[torse,...accs].filter(Boolean).reduce((s,a)=>s+(gp(a,'bonus.'+k)||0),0)}
  const nv=d.niveau||1,pm=pmB(nv),mC=mod(car.constitution),mD=mod(car.dexterite);
  const pv=Math.max(1,(cl.pv_depart||8)+mC+(nv-1)*((cl.pv_par_niveau||gp(d,'gain_par_niveau.pv_max')||5)+mC));
  out.push(row('Points de vie',pv,`niv. 1 : ${cl.pv_depart||8}${cl.nom?' ('+cl.nom+')':''} ${sg(mC)} Con${nv>1?`, puis ${nv-1} × (${cl.pv_par_niveau||gp(d,'gain_par_niveau.pv_max')||5} ${sg(mC)})`:''}`));
  let ca,cad;
  if(torse&&torse.categorie==='armure'&&torse.ca){const base=CALC.accessoire(torse,true).ca;const dx=torse.type_armure==='lourde'?0:torse.type_armure==='intermediaire'?Math.min(2,mD):mD;ca=base+dx;cad=`${torse.nom} ${base} ${sg(dx)} Dex`}else{ca=10+mD;cad=`10 ${sg(mD)} Dex, sans armure`}
  const accCA=accs.reduce((s,a)=>s+CALC.accessoire(a,true).ca,0);ca+=accCA+(b.ca||0);if(accCA)cad+=`, équipement ${sg(accCA)}`;if(b.ca)cad+=`, classe ${sg(b.ca)}`;
  out.push(row('Classe d\'armure',ca,cad));
  out.push(row('Bonus de maîtrise',sg(pm),`niveau ${nv}`));
  const arme=byRef('arme',gp(d,'equipement.main_principale'));const ac=arme?CALC.arme(arme,true):null;
  const st=arme&&arme.stat_attaque==='dexterite'?'dexterite':arme&&arme.stat_attaque==='au_choix'?(car.dexterite>car.force?'dexterite':'force'):'force';const mS=mod(car[st]);
  const atk=mS+pm+(ac?ac.bonus:0)+(b.attaque||0);
  out.push(row('Bonus d\'attaque',sg(atk),`${st==='force'?'For':'Dex'} ${sg(mS)}, maîtrise ${sg(pm)}${ac&&ac.bonus?', arme '+sg(ac.bonus):''}${b.attaque?', classe '+sg(b.attaque):''}`));
  out.push(row('Toucher une CA 13',chance(13,atk),'(21 − 13 + bonus) × 5 %, ex. un loup','%'));
  out.push(row('Toucher une CA 15',chance(15,atk),'ex. un troll','%'));
  if(ac){out.push(row('Dégâts',`${ac.min+mS}–${ac.max+mS}`,`${arme.nom} ${ac.min}–${ac.max} ${sg(mS)} ${st==='force'?'For':'Dex'}, ${arme.degats_type||''}`));
   out.push(row('Coup critique',`${2*ac.min+mS}–${2*ac.max+mS}`,`${ac.crit+(b.critique||0)} % des coups qui touchent, dégâts de l'arme doublés`))}
  out.push(row('Initiative',sg(mD+(b.initiative||0)),'modificateur de Dextérité'));
  out.push(row('Déplacement',(es.deplacement||6)+(b.deplacement||0)+[torse,...accs].filter(Boolean).reduce((s,a)=>s+(gp(a,'penalites.deplacement')||0),0),`${es.nom||'base'} ${es.deplacement||6}`,'cases'));
  if(es.vision_nuit)out.push(row('Vision de nuit',es.vision_nuit,es.nom,'cases'));
  out.push(row('Résister à une difficulté 11',chance(11,mC),'exemple avec la Constitution (poison)','%'));
  out.push(row('Charge maximale',15*car.force,`15 × Force, environ ${Math.round(15*car.force*0.45)} kg`,'livres'));
  {const mn=manaDe(cl,nv),en=energieDe(cl,nv),rs=cl.ressource||{},inc=cl.incantation||{};
  out.push(row('Mana',mn,mn?`${cl.nom}, niveau ${nv} : points de sort de D&D, revient au ${inc.type==='pacte'?'repos court':'repos long'}`:(cl.nom?`${cl.nom} : pas de sorts`:'sans classe')));
  if(rs.nom)out.push(row('Énergie',en,`${rs.nom} = niveau dès le niveau 2, revient au ${REPOS[rs.recharge]||'repos'}`));}
  out.push({car,label:'Caractéristiques finales'+([es.nom,cl.nom].filter(Boolean).length?' (avec '+[es.nom,cl.nom].filter(Boolean).join(' et ')+')':'')});
  return out},
 monstre(d){const v=byRef('variante',d.variante)||{};const s=d.stats_combat||{};const out=[];
  const pv=Math.round((s.pv_max||0)*(1+(v.pv_pct||0)/100));const ca=(s.ca||10)+(v.ca||0);const atk=(s.bonus_attaque||0)+(v.bonus_attaque||0);
  out.push(row('Facteur de puissance',d.fp||'0',v.nom?`variante ${v.nom}`:''));
  out.push(row('Points de vie',pv,v.nom&&v.pv_pct?`${s.pv_max} ${sg(v.pv_pct)} % (${v.nom})`:'valeur de base'));
  out.push(row('Classe d\'armure',ca,v.ca?`${s.ca} ${sg(v.ca)} (${v.nom})`:''));
  out.push(row('Bonus d\'attaque',sg(atk),v.bonus_attaque?`${sg(s.bonus_attaque||0)} ${sg(v.bonus_attaque)} (${v.nom})`:''));
  out.push(row('Touche le héros de base',chance(13,atk),'héros en armure de cuir, CA 13','%'));
  out.push(row('Le héros de base le touche',chance(ca,5),'héros avec +5 d\'attaque','%'));
  out.push(row('Initiative',sg((s.initiative||0)+(v.initiative||0)),''));
  out.push(row('XP donnée',Math.round((d.xp_donnee||0)*(1+(v.xp_pct||0)/100)),`D&D pour FP ${d.fp||'0'} : ${FPXP[d.fp||'0']}`));
  out.push(row('Taille',clamp((d.taille||1)+(v.taille||0),1,5),'','cases'));
  for(const a of (d.attaques||[]))out.push(row(a.nom||'Attaque',`${a.min}–${a.max}`,`${a.type_degats}, portée ${a.portee||1}, critique ${2*a.min}–${2*a.max}`));
  if(gp(d,'lien.possible')){const b=lienBase(d),stt=gp(d,'lien.stat_utilisee')||(gp(d,'lien.methode')==='pacte'?'charisme':'sagesse');out.push(row('Chance de base de le lier',b,`propre à ce monstre (${gp(d,'lien.methode')||'apprivoiser'})`,'%'));out.push(row('Avec un héros de niveau 1',clamp(b+25,1,99),`${stt} +3 et maîtrise +2 : +25 %`,'%'));const lf=lienDe(d);const md=(lf&&lf.modificateurs)||[];if(md.length){const pos=md.filter(x=>x.valeur>0&&x.valeur<99).sort((a,b)=>b.valeur-a.valeur).slice(0,3),neg=md.filter(x=>x.valeur<0).sort((a,b)=>a.valeur-b.valeur).slice(0,3);out.push(row('Bonus et malus des entités',md.length,[...pos,...neg].map(x=>`${x.condition} ${sg(x.valeur)} %`).join(' · ')+` (fiche ${lf.nom})`))}}
  const res=Object.entries(d.resistances||{}).filter(([,x])=>x);if(res.length)out.push(row('Résistances',res.length,res.map(([k,x])=>`${k} ${sg(x)} %`).join(', ')));
  return out},
 arme(d,raw){const m=byRef('materiau',d.materiau)||{};const a=byRef('amelioration',d.amelioration)||{};const pct=m.modif_degats_pct||0;
  const qmin=(mx,q)=>q==='mediocre'?1:q==='superieure'?Math.floor(mx/2)+1:Math.max(1,Math.floor(mx/2)-1);
  const f=x=>Math.max(0,Math.round(x*(1+pct/100)));const mx0=d.degats_max||1;
  const min=f(qmin(mx0,d.qualite)+(a.degats_min||0)),max=Math.max(min,f(mx0+(a.degats_max||0)));
  const bonus=(d.bonus_precision||0)+(a.bonus_precision||0);const crit=(gp(d,'critique.chance')||5)+(a.critique_chance||0);
  if(raw)return {min,max,bonus,crit};
  const Q={mediocre:'médiocre',ordinaire:'ordinaire',superieure:'supérieure'};const out=[];
  out.push(row('Dégâts de l\'arme',`${min}–${max}`,`${Q[d.qualite]||'ordinaire'} : minimum ${qmin(mx0,d.qualite)} sur ${mx0}${a.nom?`, ${a.nom}`:''}${pct?`, ${m.nom} ${sg(pct)} %`:''} · ${d.degats_type||''}`));
  const m2=gp(d,'degats_deux_mains.max');if(m2)out.push(row('À deux mains',`${f(qmin(m2,d.qualite)+(a.degats_min||0))}–${f(m2+(a.degats_max||0))}`,''));
  out.push(row('Avec Force +3',`${min+3}–${max+3}`,'exemple : le héros de base'));
  out.push(row('Coup critique',`${2*min+3}–${2*max+3}`,`${crit} % des coups qui touchent, avec Force +3`));
  out.push(row('Bonus d\'attaque',sg(bonus),a.bonus_precision?`dont ${sg(a.bonus_precision)} par ${a.nom}`:'enchantement'));
  out.push(row('Portée',`${gp(d,'portee.min')||1}–${(gp(d,'portee.max')||1)+(a.portee_max||0)}`,'','cases'));
  out.push(row('Prix',Math.round((d.prix||0)*(m.multiplicateur_prix||1)+(gp(a,'cout.or')||0)),[m.multiplicateur_prix&&m.multiplicateur_prix!==1&&`× ${m.multiplicateur_prix} (${m.nom})`,gp(a,'cout.or')&&`+ ${gp(a,'cout.or')} (amélioration)`].filter(Boolean).join(' ')||'','or'));
  out.push(row('Poids',+((d.poids||0)*(m.multiplicateur_poids||1)).toFixed(2),'','kg'));
  for(const e of (m.effets||[]))out.push(row('Bonus '+(e.condition||''),sg(e.valeur),`dégâts, apporté par ${m.nom}`,'%'));
  return out},
 biome(d){const cs=d.cases||[];const out=[];const tot=cs.reduce((a,c)=>a+(c.proportion_pct||0),0);const w=k=>tot?(cs.reduce((a,c)=>a+(c[k]||0)*(c.proportion_pct||0),0)/tot):0;
  out.push(row('Total des cases',tot,tot===100?'les parts font bien 100 %':'⚠ les parts devraient faire 100 %','%'));
  out.push(row('Coût de déplacement moyen',w('cout_deplacement').toFixed(2),'2 = terrain difficile'));
  out.push(row('Production moyenne par case',`${w('nourriture').toFixed(1)} / ${w('production').toFixed(1)} / ${w('or').toFixed(1)} / ${w('mana').toFixed(1)}`,'nourriture / production / or / mana'));
  out.push(row('Couvert moyen',`+${w('bonus_ca').toFixed(1)}`,'bonus de CA moyen sur le terrain'));
  const rc=d.rencontres||[];const pw=rc.reduce((a,r)=>a+(r.poids||0),0);
  if(rc.length)out.push({list:rc.map(r=>[r.monstre||'(monstre)',pw?Math.round((r.poids||0)/pw*100):0,r.moment,r.rang]),label:'Chance de chaque rencontre'});
  return out},
 espece(d){const b=d.bonus||{};return [row('Bonus de caractéristiques',CARS.map(([k,l])=>b[k]?`${l.slice(0,3)} ${sg(b[k])}`:'').filter(Boolean).join(', ')||'aucun',''),row('Déplacement',d.deplacement||0,[d.nage&&'nage '+d.nage,d.vol&&'vol '+d.vol].filter(Boolean).join(', '),'cases'),row('Vision de nuit',d.vision_nuit||0,'','cases'),row('Résistances',Object.entries(d.resistances||{}).filter(([,x])=>x).map(([k,x])=>`${k} ${sg(x)} %`).join(', ')||'aucune',''),row('Personnages de cette espèce',allF('personnage').filter(([,f])=>f.data.espece===d.id).length,'')]},
 accessoire(d,raw){const m=byRef('materiau',d.materiau)||{};const ca=Math.round((d.ca||0)*(1+(m.modif_armure_pct||0)/100))+(d.ca?(d.enchantement||0):0);if(raw)return {ca};
  return [row(d.categorie==='armure'?'CA de l\'armure':'Bonus de CA',d.categorie==='armure'?ca:sg(ca),d.categorie==='armure'?(d.type_armure==='lourde'?'sans Dextérité':d.type_armure==='intermediaire'?'+ Dextérité, au plus +2':'+ Dextérité, sans limite'):''),row('Bonus de caractéristiques',CARS.map(([k,l])=>gp(d,'bonus.'+k)?`${l.slice(0,3)} ${sg(gp(d,'bonus.'+k))}`:'').filter(Boolean).join(', ')||'aucun',''),row('Prix',Math.round((d.prix||0)*(m.multiplicateur_prix||1)),m.nom?`× ${m.multiplicateur_prix||1} (${m.nom})`:'','or'),row('Poids',+((d.poids||0)*(m.multiplicateur_poids||1)).toFixed(2),'','kg'),row('Portés par',allF('personnage').filter(([,f])=>Object.values(f.data.equipement||{}).includes(d.id)).length,'personnages')]},
 structure(d){const p=d.production||{};const net=(p.or||0)-(d.entretien||0);const c=gp(d,'cout.or')||0;
  return [row('Production par tour',`${p.nourriture||0} / ${p.production||0} / ${p.or||0} / ${p.mana||0}`,'nourriture / production / or / mana'),row('Or net par tour',sg(net),`${p.or||0} produits − ${d.entretien||0} d'entretien`,'or'),row('Rentabilisée en',net>0?Math.ceil(c/net):'—',net>0?`${c} or ÷ ${net} par tour`:'ne rapporte pas d\'or directement','tours'),row('Construction',d.duree||0,`${c} or${gp(d,'cout.materiaux')?', '+gp(d,'cout.materiaux'):''}`,'tours'),row('Défense',d.points_structure||0,`CA ${d.armure||0}, ${d.defenseurs||0} défenseurs${d.objectif_victoire?', objectif de victoire':''}`,'PS'),row('Le héros de base la touche',chance(d.armure||10,5),'avec +5 d\'attaque','%')]},
 classe(d){const b=d.bonus||{};const mt=MANA[(d.incantation||{}).type],rs=d.ressource||{};return [...(mt?[row('Mana au niveau 1',mt[0],d.incantation.type==='demi'?'demi-lanceur : sorts dès le niveau 2':''),row('Mana au niveau 5',mt[4],''),row('Mana au niveau 20',mt[19],'points de sort de D&D')]:[row('Mana','aucune','classe sans sorts')]),...(rs.nom?[row('Énergie',`${rs.nom} = niveau`,`dès le niveau 2, revient au ${REPOS[rs.recharge]||'repos'}`)]:[]),row('Niveaux remplis',(d.progression||[]).length,'sur 20'),row('PV au niveau 1',`${d.pv_depart||0} + Con`,''),row('PV au niveau 20 (Con +2)',(d.pv_depart||0)+2+19*((d.pv_par_niveau||0)+2),''),row('Bonus de caractéristiques',CARS.map(([k,l])=>b[k]?`${l.slice(0,3)} ${sg(b[k])}`:'').filter(Boolean).join(', ')||'aucun',''),row('Personnages qui l\'utilisent',allF('personnage').filter(([,f])=>f.data.classe===d.id).length,'')]},
 amelioration(d){return [row('Dégâts en plus',`${sg(d.degats_min||0)} / ${sg(d.degats_max||0)}`,'min / max'),row('Bonus d\'attaque',sg(d.bonus_precision||0),''),row('Armes qui l\'utilisent',allF('arme').filter(([,f])=>f.data.amelioration===d.id).length,'')]},
 variante(d){return [row('Monstres qui l\'utilisent',allF('monstre').filter(([,f])=>f.data.variante===d.id).length,'')]},
 materiau(d){return [row('Armes faites dans ce matériau',allF('arme').filter(([,f])=>f.data.materiau===d.id).length,''),row('Objets faits dans ce matériau',allF('accessoire').filter(([,f])=>f.data.materiau===d.id).length,'')]},
 ressource(d){return [row('Biomes où on la trouve',allF('biome').filter(([,f])=>(f.data.ressources||[]).some(r=>r.id===d.id)).length,'')]}
};
/* ----- rendu ----- */
const fid=k=>'f-'+k.replace(/\./g,'__');
function refOpts(ty){if(ty==='@especes')return items.filter(i=>i.cat==='especes').map(i=>[slugId(i),i.nom]);const o=allF(ty).map(([,f])=>[f.data.id,f.data.nom]);if(ty==='espece')for(const i of items.filter(i=>i.cat==='especes'))if(!o.some(x=>x[0]===slugId(i)))o.push([slugId(i),i.nom+' (catalogue)']);if(ty==='monstre')for(const i of items.filter(i=>i.cat==='monstres'))if(!o.some(x=>x[0]===slugId(i)))o.push([slugId(i),i.nom+' (catalogue)']);return o}
function counter(id,v,f,extra=''){return `<span class="ctr"><button type="button" data-step="-1" data-for="${id}" aria-label="Moins">−</button><input id="${id}" type="number" inputmode="decimal" value="${esc(v)}" min="${f.min}" max="${f.max}" step="${f.st}" ${extra}><button type="button" data-step="1" data-for="${id}" aria-label="Plus">+</button>${f.u?`<em>${esc(f.u)}</em>`:''}</span>`}
function fieldHTML(f,d){const v=gp(d,f.k),id=fid(f.k);
 if(f.t==='n')return `<div class="fld n"><label for="${id}">${esc(f.l)}</label>${counter(id,v??f.d,f,`data-k="${f.k}"`)}</div>`;
 if(f.t==='o')return `<div class="fld"><label for="${id}">${esc(f.l)}</label><select id="${id}" data-k="${f.k}">${f.o.map(o=>`<option value="${esc(o)}" ${o===v?'selected':''}>${o===''?'—':esc(o)}</option>`).join('')}</select></div>`;
 if(f.t==='b')return `<div class="fld"><label><input type="checkbox" id="${id}" data-k="${f.k}" ${v?'checked':''}> ${esc(f.l)}</label></div>`;
 if(f.t==='a')return `<div class="fld wide"><label for="${id}">${esc(f.l)}</label><textarea id="${id}" data-k="${f.k}" rows="2">${esc(v)}</textarea></div>`;
 if(f.t==='r'){const o=refOpts(f.ty);const known=!v||o.some(x=>x[0]===v);return `<div class="fld"><label for="${id}">${esc(f.l)}</label><select id="${id}" data-k="${f.k}"><option value="">— aucun —</option>${o.map(([a,b])=>`<option value="${esc(a)}" ${a===v?'selected':''}>${esc(b)}</option>`).join('')}${known?'':`<option value="${esc(v)}" selected>${esc(v)} (fiche absente)</option>`}</select></div>`}
 if(f.t==='l'){const rows=v||[];return `<div class="lst">${rows.map((r,i)=>`<div class="lrow">${f.cols.map(c=>{const cid=`l-${f.k}-${i}-${c.k}`,cv=r[c.k];const da=`data-l="${f.k}" data-i="${i}" data-c="${c.k}"`;let inp;
   if(c.t==='n')inp=counter(cid,cv??c.d,c,da);
   else if(c.t==='o')inp=`<select id="${cid}" ${da}>${c.o.map(o=>`<option ${o===cv?'selected':''}>${esc(o)}</option>`).join('')}</select>`;
   else if(c.t==='r'){const o=refOpts(c.ty);inp=`<select id="${cid}" ${da}><option value="">—</option>${o.map(([a,b])=>`<option value="${esc(a)}" ${a===cv?'selected':''}>${esc(b)}</option>`).join('')}${cv&&!o.some(x=>x[0]===cv)?`<option selected value="${esc(cv)}">${esc(cv)}</option>`:''}</select>`}
   else inp=`<input id="${cid}" ${da} value="${esc(cv)}">`;
   return `<div class="fld ${c.t==='n'?'n':'lw'}"><label for="${cid}">${esc(c.l)}</label>${inp}</div>`}).join('')}<button class="btn lrm" data-lrm="${f.k}" data-i="${i}" aria-label="Retirer cette ligne">Retirer</button></div>`).join('')}<button class="btn" data-ladd="${f.k}">Ajouter une ligne</button></div>`}
 return `<div class="fld"><label for="${id}">${esc(f.l)}</label><input id="${id}" data-k="${f.k}" value="${esc(v)}"></div>`}
const rnd=a=>a[Math.floor(Math.random()*a.length)];
const pct10=v=>Math.round(v*(0.9+Math.random()*0.2));
const d6=()=>1+Math.floor(Math.random()*6);
const roll3=()=>d6()+d6()+d6();
const roll4k3=()=>{const r=[d6(),d6(),d6(),d6()].sort((x,y)=>y-x);return r[0]+r[1]+r[2]};
const parseDice=s=>{const m=String(s||'').replace(/\s/g,'').match(/^(\d+)d(\d+)([+-]\d+)?$/i);return m?{n:+m[1],f:+m[2],k:+(m[3]||0)}:null};
const rollDice=p=>{let t=p.k;for(let i=0;i<p.n;i++)t+=1+Math.floor(Math.random()*p.f);return Math.max(1,t)};
const tirageOf=(t,d)=>t==='personnage'?(d.tirage||(d.role==='compagnon'?'3d6':'4d6_3_meilleurs')):(d.tirage||'plus_moins_2');
const TIRL={'4d6_3_meilleurs':'4d6, 3 meilleurs (3 à 18, moyenne ≈ 12,2)','3d6':'3d6 (3 à 18, moyenne 10,5)','fixe':'fixes, valeurs de la fiche','plus_moins_2':'valeurs D&D ±2, le plus souvent proches de la base'};
const pm2=()=>[0,0,0,0].reduce(a=>a+(Math.random()<.5?1:0),0)-2;
let lastDraw=null;
function varHTML(t,d){
 if(!['personnage','monstre','arme','accessoire','structure','biome'].includes(t))return '';
 let rg='';
 if(t==='personnage'||t==='monstre'){const ti=tirageOf(t,d);rg='Caractéristiques : '+TIRL[ti];if(ti==='plus_moins_2')rg+=' ('+CARS.map(([k,l])=>{const b=gp(d,'caracteristiques.'+k)||10;return `${l.slice(0,3)} ${Math.max(1,b-2)}–${Math.min(30,b+2)}`}).join(', ')+')';if(t==='personnage'){const eb=(byRef('espece',d.espece)||{}).bonus;if(eb&&Object.values(eb).some(x=>x))rg+=', puis bonus d\'espèce';const cl=byRef('classe',d.classe);rg+=cl&&cl.pv_depart?` · PV : ${cl.pv_depart} au niveau 1 (dé au maximum), puis 1d${cl.pv_depart} par niveau, plus Con`:' · PV : dé de vie au maximum au niveau 1, puis un tirage par niveau'}if(t==='monstre'){const ca=gp(d,'stats_combat.ca')||0;rg+=` · CA ${Math.round(ca*.9)}–${Math.round(ca*1.1)} (±10 %)`;const p=parseDice(gp(d,'stats_combat.des_de_vie'));rg+=p?` · PV ${p.n+p.k}–${p.n*p.f+p.k} (${gp(d,'stats_combat.des_de_vie')}, moyenne ${Math.floor(p.n*(p.f+1)/2+p.k)})`:' · PV fixes (indique les dés de vie pour les faire varier)'}}
 if(t==='arme'){const r=CALC.arme(d,true);rg=`Dégâts ${r.min}–${r.max} à chaque coup · prix ${Math.round((d.prix||0)*.9)}–${Math.round((d.prix||0)*1.1)} or (±10 %)`}
 if(t==='accessoire')rg=`Prix ${Math.round((d.prix||0)*.9)}–${Math.round((d.prix||0)*1.1)} or, poids ±10 %`;
 if(t==='structure')rg=`Coût ${Math.round((gp(d,'cout.or')||0)*.9)}–${Math.round((gp(d,'cout.or')||0)*1.1)} or, production ±10 %`;
 if(t==='biome')rg='Parts des cases, fréquences et quantités ±10 %';
 let dr='';if(lastDraw&&lastDraw.id===curFiche())dr=`<div class="draw">${esc(lastDraw.txt)}</div>`;
 return `<div class="cbk"><div class="clab">Variation</div><div class="cdet" style="opacity:.85">${esc(rg)}</div>${['personnage','monstre','arme'].includes(t)?`<button class="btn" id="fdraw" style="margin-top:8px">Tirer un exemplaire</button>`:''}${dr}<div class="cdet">Anomalies : 1 % avec contrepartie, 1 sur 1 000 anomalie bénie</div></div>`}
function drawOne(t,d){
 const r=Math.random();let txt='';
 if(t==='personnage'||t==='monstre'){const ti=tirageOf(t,d);const eb=t==='personnage'?((byRef('espece',d.espece)||{}).bonus||{}):{};const cv={};
  for(const [k] of CARS){const b=gp(d,'caracteristiques.'+k)||10;cv[k]=(ti==='fixe'?b:ti==='plus_moins_2'?clamp(b+pm2(),1,30):ti==='3d6'?roll3():roll4k3())+(ti==='fixe'?0:(eb[k]||0))}
  txt=CARS.map(([k,l])=>`${l.slice(0,3)} ${cv[k]}`).join(', ');
  if(t==='monstre'){const p=parseDice(gp(d,'stats_combat.des_de_vie'));txt+=`, PV ${p?rollDice(p):gp(d,'stats_combat.pv_max')||0}, CA ${pct10(gp(d,'stats_combat.ca')||0)}`}
  if(t==='personnage'){const cl=byRef('classe',d.classe)||{};const hd=cl.pv_depart||8,mc=mod(cv.constitution),nv=d.niveau||1;let pv=hd+mc;for(let n=2;n<=nv;n++)pv+=Math.max(1,1+Math.floor(Math.random()*hd)+mc);if(d.role==='compagnon'){pv=0;for(let n=1;n<=nv;n++)pv+=Math.max(1,1+Math.floor(Math.random()*hd)+mc)}txt+=`, PV ${Math.max(1,pv)}`}}
 if(t==='arme')txt=`Prix ${pct10(d.prix||0)} or, poids ${(+(d.poids||0)*(0.9+Math.random()*.2)).toFixed(1)} kg`;
 if(r<0.001)txt+=' · ANOMALIE BÉNIE (1 sur 1 000) : une valeur dépasse les limites, sans contrepartie';
 else if(r<0.011)txt+=' · ANOMALIE (1 %) : une valeur sort des limites, avec une contrepartie obligatoire (malédiction si plus fort, don si plus faible)';
 return txt}
function calcHTML(t,d){const r=CALC[t](d);return varHTML(t,d)+r.map(x=>{
 if(x.car)return `<div class="cbk"><div class="clab">${esc(x.label)}</div><div class="cars">${CARS.map(([k,l])=>`<div><b>${x.car[k]}</b><span>${l.slice(0,3)} ${sg(mod(x.car[k]))}</span></div>`).join('')}</div></div>`;
 if(x.list)return `<div class="cbk"><div class="clab">${esc(x.label)}</div>${x.list.map(([n,p,m,rg])=>`<div class="rl"><span>${esc(n)} <small>${esc(m)} · ${esc(rg)}</small></span><span class="rb"><i style="width:${p}%"></i></span><b>${p} %</b></div>`).join('')}</div>`;
 return `<div class="cst"><span class="clab">${esc(x.l)}</span><b>${esc(x.v)}${x.u?`<small> ${esc(x.u)}</small>`:''}</b>${x.det?`<span class="cdet">${esc(x.det)}</span>`:''}</div>`}).join('')}
function exportJSON(f){const d=JSON.parse(JSON.stringify(f.data));return JSON.stringify(d,null,2)}
const V2T={'Sort':'sort','Capacité':'capacite','Don ':'don','État':'etat','Particularité':'particularite','Personnage':'personnage','Espèce':'espece','Classe':'classe','Monstre':'monstre','Arme':'arme','Accessoire':'accessoire','Matériau':'materiau','Structure':'structure','Environnement':'biome','Faction':'faction','Lien':'lien','Événement':'evenement','Village':'village','Histoire':'histoire'};
const vkey=v=>Object.keys(V2T).find(k=>v.n.includes(k));
function renderVierges(){const V=D.vierges;const i=Math.min(st.vi||0,V.length-1),v=V[i],ty=V2T[vkey(v)];
 let h=`<div class="chips">${V.map((x,k)=>`<button class="chip" data-vi="${k}" aria-pressed="${k===i}">${esc(vkey(x))}</button>`).join('')}</div>`;
 h+=`<article class="vierge"><header class="vh"><div><div class="hint" style="color:inherit;opacity:.8">Matrice vierge</div><h2>${esc(v.n)}</h2></div><button class="btn" data-gotab="${T2TAB[ty]}"${ty==='biome'?' data-gomode="biome"':''}>Remplir depuis le Catalogue</button></header>${v.intro.map(p=>`<p class="vintro">${esc(p)}</p>`).join('')}<div class="vsecs">${v.s.map(s=>s.note?`<p class="vnote">${esc(s.note)}</p>`:`<section class="vsec"><h3>${esc(s.h)}</h3>${s.i.map(([l,d])=>`<div class="vcase"><div class="vl">${esc(l)}</div><div class="vd">${esc(d)}</div><div class="vline" aria-hidden="true"></div></div>`).join('')}</section>`).join('')}</div></article>`;
 return h}
function renderRemplies(){const R=D.remplies,V=R.types;const i=Math.min(st.ri||0,V.length-1),v=V[i];const nm=v.n.replace(/^Fiche de base\s*/,'');const key=Object.keys(V2T).find(k=>nm.startsWith(k));
 let h=`<details class="box rbox"><summary><b>Règles validées</b> (cliquer pour voir le détail et les tableaux)</summary>${R.rules.blocks.map(b=>b.k==='li'?`<p class="rli">${esc(b.t)}</p>`:b.k==='table'?`<div class="scroll"><table><thead><tr>${b.head.map(x=>`<th>${esc(x)}</th>`).join('')}</tr></thead><tbody>${b.rows.map(r=>`<tr>${r.map(x=>`<td>${esc(x)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`:`<p${b.k==='h'?' class="rh"':''}>${esc(b.t)}</p>`).join('')}</details>`;
 h+=`<div class="chips">${V.map((x,k)=>`<button class="chip" data-ri="${k}" aria-pressed="${k===i}">${esc(x.n.replace(/^Fiche de base\s*/,'').split(' :')[0])}</button>`).join('')}</div>`;
 h+=`<article class="vierge"><header class="vh"><div><div class="hint" style="color:inherit;opacity:.8">Fiche de base remplie, valeurs D&amp;D</div><h2>${esc(nm)}</h2></div>${key?`<button class="btn" data-vfill="${V2T[key]}">Ouvrir avec les compteurs</button>`:''}</header>${v.intro.map(p=>`<p class="vintro">${esc(p)}</p>`).join('')}<div class="vsecs">${v.s.map(s=>s.note?`<p class="vnote">${esc(s.note)}</p>`:`<section class="vsec">${s.h?`<h3>${esc(s.h)}</h3>`:''}${s.i.map(([l,d])=>`<div class="vcase filled"><div class="vl">${esc(l)}</div><div class="vv">${esc(d)}</div></div>`).join('')}</section>`).join('')}</div></article>`;
 return h}
const T2TAB={histoire:'histoires',evenement:'evenements',village:'villages',faction:'factions',lien:'liens',sort:'sorts',capacite:'capacites',don:'dons',etat:'etats',particularite:'particularites',personnage:'especes',espece:'especes',classe:'classes',monstre:'monstres',arme:'armes',accessoire:'equipement',materiau:'materiaux',structure:'structures',biome:'monstres'};
const CATADD={batiments:['structure'],histoires:['histoire'],evenements:['evenement'],villages:['village'],factions:['faction'],liens:['lien'],sorts:['sort'],capacites:['capacite'],dons:['don'],etats:['etat'],particularites:['particularite'],monstres:['monstre','variante'],armes:['arme','amelioration'],especes:['espece','personnage'],biomes:['biome','ressource'],environnements:['biome','ressource'],materiaux:['materiau','ressource'],classes:['classe','personnage'],equipement:['accessoire'],structures:['structure']};
const tabOf=i=>i.cat==='biomes'?'monstres':i.cat;
const fichesOf=iid=>Object.entries(F).filter(([,f])=>f.from===iid).sort((a,b)=>FORDER.indexOf(a[1].type)-FORDER.indexOf(b[1].type)||String(a[1].data.nom).localeCompare(String(b[1].data.nom),'fr'));
const edOpen=()=>!SUTABS.includes(st.tab)&&!!st.fiche&&!!F[st.fiche];
function renderAtelier(){
 const orph=Object.entries(F).filter(([,f])=>!(f.from&&byId[f.from]));
 return `<p class="hint" style="margin:0 0 12px">Ici, seulement les templates : la matrice vierge de chaque catégorie et le sens de chaque case. Les fiches remplies sont dans le Catalogue, sur leur élément : ouvre un élément puis « Créer sa fiche », il passe en Version 1.</p>`+renderVierges()+(orph.length?`<div class="box" style="margin-top:16px"><b>Fiches pas encore rattachées à un élément du catalogue</b><div class="chips" style="margin-top:8px">${orph.map(([id,f])=>`<button class="chip" data-fgo="${id}">${esc(f.data.nom||'Sans nom')}<small>${esc(FT[f.type].n)}</small></button>`).join('')}</div></div>`:'')}
function openFiche(id){const f=F[id];if(!f)return;const i=byId[f.from];const tab=i?tabOf(i):'fiches';
 if(tab!==st.tab){st.tab=tab;st.sub='';st.biome='';st.lic='';st.t='*';st.q=''}
 if(i&&i.cat==='biomes'){st.mode='biome';saveUI()}
 st.fiche=id;lastDraw=null;if(location.hash.slice(1)!==tab)location.hash=tab;render();window.scrollTo(0,0)}
function addFiche(i,t){const base=Object.values(F).find(f=>f.from===i.id&&f.type===CAT2T[i.cat]);const bid=base?base.data.id:slugId(i);
 const d={nom:`Nouvelle fiche ${FT[t].n.toLowerCase()}`,id:`${bid}_${t}_${Date.now().toString(36)}`,version:'v1'};
 if(t==='personnage'){d.nom=`Héros ${i.nom.toLowerCase()}`;d.role='heros';if(i.cat==='especes')d.espece=bid;if(i.cat==='classes')d.classe=bid}
 if(t==='variante'){d.nom=`Variante de ${i.nom.toLowerCase()}`}
 if(t==='amelioration'){d.nom=`Amélioration de ${i.nom.toLowerCase()}`}
 if(t==='ressource'){d.nom=`Ressource : ${i.nom.toLowerCase()}`}
 if(!tri[i.id])setTri(i.id,'v1');return createFiche(t,d,i.id)}
function renderFicheEditor(){
 const cur=st.fiche,f=F[cur],t=f.type,d=f.data,i=byId[f.from]||null;
 const sib=i?fichesOf(i.id):[[cur,f]];
 let h=`<div class="fbar"><button class="btn" data-fback="1">← ${i?'Retour au catalogue':'Retour aux templates'}</button><div class="fbar-t"><div class="hint">${i?esc(CAT[i.cat].n)+' · '+esc(i.sub):'Fiche sans élément du catalogue'}</div><h2>${esc(i?i.nom:(d.nom||'Sans nom'))}</h2></div>${i?`<span class="fbar-tri"><span class="hint">Tri</span>${triBtns(i)}</span>`:''}</div>`;
 h+=`<div class="chips">${sib.map(([id,x])=>`<button class="chip" data-fopen="${id}" aria-pressed="${id===cur}">${esc(x.data.nom||'Sans nom')}<small>${esc(FT[x.type].n)}</small></button>`).join('')}${i?(CATADD[i.cat]||[]).filter(k=>k!==CAT2T[i.cat]||!sib.some(([,x])=>x.type===k)).map(k=>`<button class="chip add" data-fadd="${k}" data-item="${i.id}">+ ${esc(FT[k].n)}</button>`).join(''):''}</div>`;
 h+=`<div class="atl one"><div class="fed"><div class="fed-h"><h2 id="fname">${esc(d.nom||'Sans nom')}</h2><span class="hint">Fiche ${esc(FT[t].n.toLowerCase())}</span><span class="fact"><button class="btn" data-fdup="${cur}">Dupliquer</button><button class="btn" data-fdel="${cur}">Supprimer</button></span></div>
 ${FT[t].mod?`<p class="hint">Cette fiche s'applique aux fiches ${esc(FT[FT[t].mod].pl.toLowerCase())} qui la choisissent ; ses valeurs s'ajoutent à leur base.</p>`:''}
 ${FT[t].s.map(s=>`<section class="fsec"><h3>${esc(s.h)}</h3><div class="${s.c?'fgrid c':'fgrid'}">${s.f.map(x=>fieldHTML(x,d)).join('')}</div></section>`).join('')}
 <details class="fsec"><summary class="btn">Voir le JSON pour Godot</summary><div style="display:flex;justify-content:flex-end;margin-top:8px"><button class="btn" id="fcopy">Copier</button></div><pre id="fjson">${esc(exportJSON(f))}</pre></details></div>
 <aside class="fcalc"><h3>Résultat en jeu</h3><div id="calc">${calcHTML(t,d)}</div><p class="hint">Règles validées : modificateur = (carac − 10) ÷ 2 arrondi en dessous ; réussite = (21 − défense + bonus) × 5 %, entre 1 et 99 % ; critique 5 %, dégâts de l'arme doublés. Mana = points de sort de D&amp;D ; énergie = ki ou sorcellerie (= niveau).</p></aside></div>`;
 return h}
function refreshCalc(){const f=F[st.fiche];if(!f)return;const c=$('calc');if(c)c.innerHTML=calcHTML(f.type,f.data);const j=$('fjson');if(j)j.textContent=exportJSON(f);const n=$('fname');if(n)n.textContent=f.data.nom||'Sans nom'}
function curFiche(){return st.fiche}
function setField(el){const id=curFiche();const f=F[id];if(!f)return;let v;
 const num=el.type==='number';v=el.type==='checkbox'?el.checked:num?(el.value===''?0:+el.value):el.value;
 if(el.dataset.k){sp(f.data,el.dataset.k,v)}else if(el.dataset.l){const arr=gp(f.data,el.dataset.l)||[];arr[+el.dataset.i][el.dataset.c]=v}
 saveFiche(id);refreshCalc();if(el.dataset.k==='nom'){const b=document.querySelector(`.fitem[data-fopen="${id}"] b`);if(b)b.textContent=v||'Sans nom'}}
function fromCatalogue(i){const t=CAT2T[i.cat];const sl=x=>norm(x).replace(/\(.*?\)/g,'').replace(/[^a-z0-9]+/g,'_').replace(/^_|_$/g,'');
 const d={nom:i.alt?i.alt.split(/[:,(]/)[0].trim():i.nom,id:slugId(i),licence:i.lic==='wotc'?'renomme':i.lic==='nouveau'?'generique':i.lic,version:'v1',description:summary(i)};
 if(t==='monstre'){d.type_creature=TYPES[i.sub]||'aberration'}
 if(t==='arme'){const k=i.f['Catégorie']||'';d.categorie=/^Simple/.test(k)?'simple':/^De guerre/.test(k)?'guerre':'exotique';const dg=sl((i.f['Dégâts']||'').split(/[,(]/)[0]);if(DM.includes(dg))d.degats_type=dg;if(/hast/.test(k)||/2 cases/.test(i.f['Portée']||''))d.portee={min:1,max:2}}
 if(t==='materiau'){d.famille=sl(i.f.Famille||'')}
 const ESC={Abjuration:'abjuration',Divination:'divination',Enchantement:'enchantement','Évocation':'evocation',Illusion:'illusion',Invocation:'invocation','Nécromancie':'necromancie',Transmutation:'transmutation'};
 if(t==='sort'){d.niveau=+(i.f.Niveau||0);d.ecole=ESC[i.f['École']]||'evocation';d.cout_energie=[0,2,3,5,6,7,9,10,11,13][d.niveau]||0;d.description=''}
 if(t==='capacite'){d.classe=i.f.Classe||'';d.description=''}
 if(t==='don'){d.effet=i.f.Effet||'';d.description=i.f.Effet||'';d.categorie=/[ée]pique/i.test(i.nom)?'faveur_epique':/esp[eè]ce/i.test(i.nom)?'espece':'general'}
 if(t==='etat'){d.famille={'État':'etat','Malédiction':'malediction','Maladie':'maladie','Blessure durable':'blessure_durable','Environnement':'environnement','Objet maudit':'objet_maudit'}[i.sub]||'etat';d.description=i.f.Effet||''}
 if(t==='particularite'){d.type={Bonus:'bonus',Malus:'malus',Mixte:'mixte',Biome:'biome',Objet:'objet'}[i.sub]||'mixte';d.origine=d.type==='bonus'?'anomalie_benie':'anomalie_compensee';d.cible=d.type==='biome'?'biome':d.type==='objet'?'objet':'toutes';d.effet=i.f.Effet||'';d.description=i.f.Effet||''}
 if(t==='classe'){d.role_combat=i.f['Rôle en combat']||i.f.Concept||''}
 if(t==='faction'){d.inspire_de=i.f['Inspiré de (D&D)']||i.f['Univers']||'';d.especes=i.f.Membres||'';d.description=i.f.Concept||'';d.gain_mission=1;d.perte_trahison=10;d.attitude_depart='indifferent';d.rangs=[[1,'Ami'],[3,'Membre'],[10,'Officier'],[25,'Haut gradé'],[50,'Dirigeant']].map(([x,n])=>({nom:n,seuil:x,avantage:''}))}
 if(t==='lien'){d.inspire_de=i.f['Inspiré de (D&D)']||'';d.description=i.f.Effet||'';d.famille={'Attitude des PNJ (D&D)':'attitude','Relations entre factions':'relation_faction','Réputation':'reputation','Liens avec les monstres':'lien_monstre','Liens entre personnages':'lien_personnage','Liens du groupe (cohésion)':'lien_groupe'}[i.sub]||'lien_personnage'}
 if(t==='espece'){d.jouable=true;d.lignees=i.f['Variantes / lignées connues']||''}
 if(t==='accessoire'){const k=norm(i.nom);d.categorie=/armure/.test(k)?'armure':/bouclier/.test(k)?'bouclier':/bijou/.test(k)?'bijou':/focaliseur/.test(k)?'focaliseur':/instrument/.test(k)?'instrument':/outil/.test(k)?'outil':/consommable/.test(k)?'consommable':/monture/.test(k)?'harnachement':/magique/.test(k)?'objet_magique':'objet_lie_aux_monstres';d.description=i.f['Éléments']||''}
 if(t==='structure'){const k=i.f.Famille||'';d.famille=/Donjon/.test(k)?'donjon':/ville/.test(k)?'batiment_de_ville':'lieu_magique';d.description=i.f['Rôle possible dans le jeu']||''}
 if(t==='biome'&&i.cat==='biomes'){const b=D.biomes.find(x=>x.id===i.id);d.rencontres=[...b.typ.map(m=>({monstre:sl(m),poids:10,niveau_min:1,niveau_max:3,groupe_min:1,groupe_max:3,moment:'toujours',rang:'commun'})),...b.rare.map(m=>({monstre:sl(m),poids:2,niveau_min:5,niveau_max:8,groupe_min:1,groupe_max:1,moment:'toujours',rang:'rare'}))]}
 return createFiche(t,d,i.id)}
const BASE_IDS=[['espece','humain'],['classe','guerrier'],['materiau','acier'],['accessoire','armure_cuir'],['arme','epee_longue'],['personnage','heros_base'],['monstre','loup'],['structure','forge'],['biome','foret_temperee']];
const BASE_FROM={humain:'especes-humain',guerrier:'classes-guerrier',acier:'materiaux-fer-acier',armure_cuir:'equipement-armures-legeres',epee_longue:'armes-epee-longue',heros_base:'especes-humain',loup:'monstres-loup',forge:'structures-forge-arsenal',foret_temperee:'biomes-foret-temperee',bois_chene:'materiaux-bois-communs-chene-frene-if-hetre',gibier:'biomes-foret-temperee',herbes_medicinales:'materiaux-herbes-champignons-plantes-rares',bois_de_fer:'materiaux-bois-de-fer-bois-sombre-bois-de-sylvanien',alpha:'monstres-loup',affutage_1:'armes-epee-longue'};
const hasBase=(t,id)=>byRef(t,id)||(BASE_FROM[id]&&Object.values(F).some(f=>f.type===t&&f.from===BASE_FROM[id]&&(t!=='personnage'||f.data.id===id)));
const missingBase=()=>BASE_IDS.filter(([t,id])=>!hasBase(t,id));
function linkFiches(){const linked=[];for(const [id,f] of Object.entries(F)){if(f.from&&byId[f.from])continue;const to=BASE_FROM[f.data.id]||(items.find(i=>CAT2T[i.cat]===f.type&&slugId(i)===f.data.id)||{}).id;if(to){f.from=to;saveFiche(id);linked.push(to)}}return linked}
function ensureBase(){const before=new Set(Object.values(F).map(f=>f.from));seedExamples();const now=[...linkFiches(),...Object.values(F).map(f=>f.from).filter(x=>x&&!before.has(x))];for(const iid of new Set(now))if(byId[iid]&&!tri[iid])setTri(iid,'v1')}
function seedExamples(){
 const C=(f,s,c,i,w,h)=>({force:f,dexterite:s,constitution:c,intelligence:i,sagesse:w,charisme:h});
 const L={licence:'srd',version:'v1'};
 const S={
  espece:{nom:'Humain',id:'humain',description:'Le peuple le plus répandu, ambitieux et adaptable, qui vit peu longtemps mais bâtit vite.',jouable:true,...L,taille:1,deplacement:6,nage:0,vol:0,vision_nuit:0,duree_vie:90,age_adulte:18,bonus:C(1,1,1,1,1,1),competences_depart:'une compétence au choix maîtrisée',maitrises_depart:'aucune',traits:'Ingénieux : une fois par jour de repos, un avantage sur une action au choix.',lignees:'aucune dans le SRD (à créer par région)',environnements:'plaines, collines, côtes, rivières',langues:'Commun et une langue au choix',relations:'neutres avec toutes les espèces'},
  classe:{nom:'Guerrier',id:'guerrier',description:'Combattant polyvalent, à l\'aise avec toutes les armes et armures.',...L,role_combat:'encaisseur et dégâts',stat_principale:'force',maitrises:'toutes les armures, boucliers, armes simples et de guerre',type:'complete',pv_depart:10,pv_par_niveau:6,bonus:{force:0,dexterite:0,constitution:0,intelligence:0,sagesse:0,charisme:0,attaque:0,ca:0,initiative:0,critique:0,deplacement:0}},
  materiau:{nom:'Acier',id:'acier',description:'Fer affiné par le forgeron, la base de presque toutes les armes et armures. Matériau de référence : tout est neutre.',licence:'generique',version:'v1',famille:'metal_commun',modif_degats_pct:0,modif_armure_pct:0,modif_durabilite_pct:0,multiplicateur_prix:1,multiplicateur_poids:1,effets:[],recolte:{batiment:'mine, puis forge',environnements:'montagnes, collines'}},
  accessoire:{nom:'Armure de cuir',id:'armure_cuir',description:'Plastron et épaulières de cuir durci, souple et silencieux.',...L,categorie:'armure',rarete:'commune',emplacement:'torse',type_armure:'legere',prerequis:'maîtrise des armures légères',ca:11,poids:4.5,prix:10,empilable:1,enchantement:0},
  arme:{nom:'Épée longue',id:'epee_longue',description:'Lame droite à double tranchant, l\'arme du chevalier.',...L,categorie:'guerre',famille:'epee',mains:'polyvalente',stat_attaque:'force',maitrise_arme:'affaiblissement',rarete:'commune',qualite:'ordinaire',degats_type:'tranchant',degats_max:8,degats_deux_mains:{max:10},bonus_precision:0,critique:{chance:5},portee:{min:1,max:1},portee_lancer:0,prerequis:{force_min:0},poids:1.4,prix:15,materiau:'acier',amelioration:''},
  personnage:{nom:'Héros de base',id:'heros_base',description:'Modèle de départ pour créer un héros : humain niveau 1 sans classe.',role:'heros',tirage:'4d6_3_meilleurs',espece:'humain',lignee:'',classe:'',...L,licence:'generique',niveau:1,xp:0,points_a_repartir:0,gain_par_niveau:{pv_max:5},caracteristiques:C(15,14,13,12,10,8),competences:{discretion:0,dressage:0,persuasion:0,perception:0,artisanat:0,survie:0,soins:0,connaissances:0},equipement:{main_principale:'epee_longue',torse:'armure_cuir'}},
  monstre:{nom:'Loup',id:'loup',description:'Prédateur qui chasse en meute et encercle ses proies.',...L,type_creature:'bete',rang:'commun',comportement:'meute',variante_de:'',variante:'',fp:'1/4',xp_donnee:50,taille:1,groupe:{min:2,max:6},caracteristiques:C(12,15,12,3,12,6),tirage:'plus_moins_2',stats_combat:{des_de_vie:'2d8+2',pv_max:11,ca:13,bonus_attaque:4,initiative:2,energie_max:0},mouvement:{marche:8,vol:0,nage:0,fouissement:0},sens:{vision:12,vision_nuit:0,odorat:12},attaques:[{nom:'Morsure',type_degats:'perforant',min:4,max:10,portee:1}],lien:{possible:true,methode:'apprivoiser',stat_utilisee:'sagesse',difficulte:13,loyaute_initiale:40,seuil_trahison:10}},
  structure:{nom:'Forge',id:'forge',description:'Atelier de forgeron où l\'on fabrique et répare armes et armures.',version:'v1',famille:'batiment_de_ville',environnements:'toutes les zones constructibles',cases:'case de ville ou voisine d\'une mine',taille:1,frequence:0,cout:{or:100,materiaux:'10 pierres, 5 bois'},duree:4,entretien:2,prerequis:'hôtel de ville',niveaux:3,production:{nourriture:0,production:2,or:0,mana:0},services:'fabriquer, réparer, acheter et vendre armes et armures',recrutables:'forgeron (compagnon artisan)',fabricables:'armes et armures',effets_zone:'aucun',points_structure:50,armure:15,defenseurs:0,objectif_victoire:false},
  biome:{nom:'Forêt tempérée',id:'foret_temperee',description:'Chênes et hêtres serrés, sentiers de chasse et clairières.',...L,famille:'terrestre',generation:{temperature:{min:30,max:70},humidite:{min:50,max:90},altitude:{min:10,max:60},part_carte_pct:20},
   cases:[{nom:'Forêt dense',proportion_pct:60,cout_deplacement:2,bonus_ca:2,modif_vision:-2,nourriture:1,production:2,or:0,mana:0},{nom:'Clairière',proportion_pct:30,cout_deplacement:1,bonus_ca:0,modif_vision:0,nourriture:2,production:1,or:0,mana:0},{nom:'Ruisseau',proportion_pct:10,cout_deplacement:2,bonus_ca:0,modif_vision:0,nourriture:2,production:0,or:1,mana:0}],
   ressources:[{id:'bois_chene',frequence_pct:40,rendement:2},{id:'gibier',frequence_pct:25,rendement:2},{id:'herbes_medicinales',frequence_pct:15,rendement:1},{id:'bois_de_fer',frequence_pct:3,rendement:1}],
   rencontres:[['loup',30,1,1,2,6,'toujours','commun'],['gobelin',25,1,1,3,8,'toujours','commun'],['araignee_geante',15,1,1,1,3,'nuit','commun'],['ours_brun',10,1,1,1,1,'jour','elite'],['loup_sanguinaire',8,1,1,2,5,'nuit','rare'],['loup_garou',2,3,3,1,1,'nuit','rare'],['dragon_vert_jeune',1,8,8,1,1,'toujours','boss']].map(([monstre,poids,niveau_min,niveau_max,groupe_min,groupe_max,moment,rang])=>({monstre,poids,niveau_min,niveau_max,groupe_min,groupe_max,moment,rang}))}
 };
 for(const [t,id] of BASE_IDS)if(!hasBase(t,id))createFiche(t,S[t],BASE_FROM[id]);
 for(const r of [['bois_chene','Bois de chêne','materiau','',2,40,'batiment:scierie'],['gibier','Gibier','nourriture','',2,25,'batiment:camp_de_chasse'],['herbes_medicinales','Herbes médicinales','materiau','',1,15,'competence:survie'],['bois_de_fer','Bois de fer','magique','',1,3,'batiment:scierie']])if(!byRef('ressource',r[0]))createFiche('ressource',{id:r[0],nom:r[1],type:r[2],materiau:r[3],rendement:r[4],frequence_pct:r[5],requiert:r[6]},BASE_FROM[r[0]]);
 if(!byRef('variante','alpha'))createFiche('variante',{nom:'Alpha de meute',id:'alpha',description:'Le chef du groupe, plus coriace. Valeurs d\'exemple.',pv_pct:50,ca:1,bonus_attaque:1,initiative:1,xp_pct:100,taille:0},BASE_FROM.alpha);
 if(!byRef('amelioration','affutage_1'))createFiche('amelioration',{nom:'Affûtage +1',id:'affutage_1',description:'Valeurs d\'exemple, à régler.',rarete:'peu_commune',niveau:1,degats_min:1,degats_max:1,bonus_precision:1,critique_chance:0,portee_max:0,cout:{or:100,tours:2,materiaux:'pierre à aiguiser'}},BASE_FROM.affutage_1);
}
document.addEventListener('click',e=>{const t=e.target.closest('button');if(!t)return;
 if(t.dataset.ft){st.ft=t.dataset.ft;st.fiche='';render();return}
 if(t.dataset.fmode){st.fmode=t.dataset.fmode;render();return}
 if(t.dataset.vi){st.vi=+t.dataset.vi;render();return}
 if(t.dataset.ri){st.ri=+t.dataset.ri;render();return}
 if(t.dataset.gotab){if(t.dataset.gomode){st.mode=t.dataset.gomode;saveUI()}st.fiche='';location.hash=t.dataset.gotab;return}
 if(t.dataset.fback){st.fiche='';lastDraw=null;render();return}
 if(t.dataset.hseed){HSEED[t.dataset.hseed]=1+Math.floor(Math.random()*9999);if(cur)openItem(cur.id);return}
  if(t.dataset.fopen){st.fiche=t.dataset.fopen;lastDraw=null;render();return}
 if(t.dataset.fadd){const id=addFiche(byId[t.dataset.item],t.dataset.fadd);st.fiche=id;render();return}
 if(t.dataset.fdup){const o=F[t.dataset.fdup];const id=createFiche(o.type,{...JSON.parse(JSON.stringify(o.data)),nom:o.data.nom+' (copie)',id:o.data.id+'_copie'},o.from);st.fiche=id;render();return}
 if(t.dataset.fdel){if(t.dataset.confirm!=='1'){t.dataset.confirm='1';t.textContent='Confirmer la suppression';return}const id=t.dataset.fdel;const fr=F[id].from;delete F[id];saveF();clearTimeout(pend[id]);delete pend[id];if(db)db.collection('fiches').doc(id).delete().catch(()=>{});const sb=fr?fichesOf(fr):[];st.fiche=sb[0]?sb[0][0]:'';render();return}
 if(t.dataset.step){const el=$(t.dataset.for);if(!el)return;const st_=+el.step||1;let v=(+el.value||0)+(+t.dataset.step)*st_;v=Math.round(v*100)/100;v=clamp(v,+el.min,+el.max);el.value=v;setField(el);return}
 if(t.dataset.ladd){const f=F[curFiche()];const fd=FT[f.type].s.flatMap(s=>s.f).find(x=>x.k===t.dataset.ladd);const arr=gp(f.data,fd.k)||[];arr.push({...fd.add});sp(f.data,fd.k,arr);saveFiche(st.fiche);render();return}
 if(t.dataset.lrm){const f=F[curFiche()];const arr=gp(f.data,t.dataset.lrm)||[];arr.splice(+t.dataset.i,1);saveFiche(st.fiche);render();return}
 if(t.id==='fdraw'){curFiche();const f=F[st.fiche];if(f){lastDraw={id:st.fiche,txt:drawOne(f.type,f.data)};refreshCalc()}return}
 if(t.id==='fcopy'){navigator.clipboard.writeText($('fjson').textContent).then(()=>t.textContent='Copié',()=>t.textContent='Copie refusée');return}
 if(t.dataset.fcreate){const i=byId[t.dataset.fcreate];if(tri[i.id]!=='v1')setTri(i.id,'v1');const id=fromCatalogue(i);closeItem();openFiche(id);return}
 if(t.dataset.fgo){closeItem();openFiche(t.dataset.fgo);return}
 if(t.dataset.dsheet){dsel[t.dataset.item]=t.dataset.dsheet;openItem(t.dataset.item);return}
});
document.addEventListener('input',e=>{const el=e.target;if(edOpen()&&(el.dataset.k||el.dataset.l))setField(el)});
document.addEventListener('change',e=>{const el=e.target;if(edOpen()&&(el.dataset.k||el.dataset.l)&&el.tagName!=='INPUT')setField(el)});
let seedDone=false;
function seedOnce(already){if(seedDone)return;seedDone=true;if(already){if(linkFiches().length)saveF();return}ensureBase();if(db)db.collection('fiches').doc('_seed').set({type:'meta',t:Date.now()}).catch(()=>{});else try{localStorage.setItem('fiches-seed','1')}catch(e){}}
function startFichesSync(){
 const timer=setTimeout(()=>{},10000);let first=true;
 db.collection('fiches').onSnapshot(snap=>{clearTimeout(timer);
  if(first&&snap.empty&&!snap.metadata.fromCache&&Object.keys(F).length){first=false;for(const id of Object.keys(F))saveFiche(id);seedOnce(false);rerenderKeepFocus();return}
  if(snap.metadata.fromCache&&!snap.size)return;first=false;
  const nf={};for(const d of snap.docs){const x=d.data();if(x&&FT[x.type]&&x.data)nf[d.id]=JSON.parse(JSON.stringify(x))}
  for(const id in pend)if(F[id])nf[id]=F[id];
  F=nf;saveF();
  if(!snap.metadata.fromCache)seedOnce(snap.docs.some(d=>d.id==='_seed'));
  const a=document.activeElement;if(!(a&&(a.dataset.k||a.dataset.l))){rerenderKeepFocus();if(cur)openItem(cur.id)}
 },err=>setSave('Sauvegarde des fiches coupée ('+err.code+').'));
}

function renderOld(){
  header();
  const m=$('main');
  FSET=new Set(Object.values(F).map(f=>f.from));
  m.innerHTML=st.tab==='projet'?renderProjet():st.tab==='regles'?renderRegles():edOpen()?(st.tab==='fiches'?'':subnav())+renderFicheEditor():st.tab==='fiches'?renderAtelier():subnav()+(st.tab==='apercu'?renderOverview():renderCat(st.tab));if(st.tab==='projet')installBtn();
}
function rerenderKeepFocus(){const a=document.activeElement,id=a&&a.id,pos=a&&a.selectionStart;render();if(id){const e=$(id);if(e){e.focus();try{e.setSelectionRange(pos,pos)}catch(x){}}}}
const RG=window.__RGOLD;
const RST={v:'Validé',d:'D&D',p:'Proposé',a:'À décider'};
function rgCounts(){const c={v:0,d:0,p:0,a:0};for(const s of RG.s)for(const r of s.r)c[r[1]]++;return c}
function renderRegles(){
  const c=rgCounts();
  let h=`<div class="box"><h2>Règles du jeu</h2><p>La référence du jeu : une règle qui n'est pas ici n'existe pas, et un contenu qui ne s'appuie sur aucune de ces règles n'entre pas dans le jeu. Quand rien d'autre n'est écrit, on applique D&D 5e.</p><p><a class="btn primary" style="display:inline-flex;align-items:center;text-decoration:none;margin-right:8px" href="${RG.doc}" target="_blank" rel="noopener">Ouvrir le document complet</a> <span class="hint">Copie du ${esc(RG.maj)}. Le document fait foi et se modifie en ligne.</span></p>
  <p>${Object.keys(RST).map(k=>`<span class="rs rs-${k}">${RST[k]} ${c[k]}</span>`).join(' ')}</p><p class="hint">Validé : décidé par Alexandre. D&D : règle de D&D appliquée par défaut. Proposé : en attente de réponse. À décider : aucun contenu ne doit en dépendre.</p>
  <nav class="rg-toc" aria-label="Parties des règles">${RG.s.map((s,i)=>`<a href="#regles" data-rg="${i}">${esc(s.t)}</a>`).join('')}<a href="#regles" data-rg="test">Test du garde-fou</a><a href="#regles" data-rg="liens">Autres fils</a><a href="#regles" data-rg="q">Questions tranchées</a></nav></div>`;
  h+=RG.s.map((s,i)=>`<section class="box rg-sec" id="rg-${i}"><h2>${esc(s.t)}</h2><p class="rg-lead">${esc(s.l)}${s.doc?` Détail : <a href="${s.doc[1]}" target="_blank" rel="noopener">${esc(s.doc[0])}</a>.`:''}</p>${s.loop?`<ol class="rg-loop">${s.loop.map(x=>`<li>${esc(x)}</li>`).join('')}</ol>`:''}<table><thead><tr><th>Règle</th><th>Statut</th></tr></thead><tbody>${s.r.map(r=>`<tr><td>${esc(r[0])}</td><td><span class="rs rs-${r[1]}">${RST[r[1]]}${r[2]?` <small>(${esc(r[2])})</small>`:''}</span></td></tr>`).join('')}</tbody></table></section>`).join('');
  h+=`<section class="box" id="rg-test"><h2>Le test du garde-fou</h2><p class="rg-lead">Avant d'ajouter un contenu au catalogue, on répond à ces 7 questions. S'il en manque une, il passe en Patch plus tard ou Écarté.</p><ol>${RG.test.map(x=>`<li>${esc(x)}</li>`).join('')}</ol></section>`;
  h+=`<section class="box" id="rg-liens"><h2>Liens avec les autres fils</h2><table><thead><tr><th>Fil</th><th>Ce qu'il décide</th><th>Point à accorder</th></tr></thead><tbody>${RG.links.map(l=>`<tr><td>${l[1]?`<a href="${l[1]}" target="_blank" rel="noopener">${esc(l[0])}</a>`:esc(l[0])}</td><td>${esc(l[2])}</td><td>${esc(l[3])}</td></tr>`).join('')}</tbody></table></section>`;
  h+=`<section class="box" id="rg-q"><h2>Questions tranchées</h2><p class="rg-lead">Toutes tranchées par Alexandre le 30 novembre.</p><ol>${RG.q.map(q=>`<li><b>${esc(q[0])}</b> Réponse : ${esc(q[1])}</li>`).join('')}</ol></section>`;
  return h;
}
function routeOld(){
  const h=location.hash.slice(1);
  const ok=['projet','regles','apercu','fiches',...CATS.map(c=>c.k)];
  const t=ok.includes(h)?h:'projet';
  if(t!==st.tab){st.tab=t;st.sub='';st.biome='';st.lic='';st.t='*';st.q='';st.fiche=''}
  render();
}
function slugId(i){return i.nom.normalize('NFD').replace(/[̀-ͯ]/g,'').toLowerCase().replace(/\(.*?\)/g,'').replace(/[^a-z0-9]+/g,'_').replace(/^_|_$/g,'')}

const fr=v=>String(Math.round(v*10)/10).replace('.',',');
const OPTL={plus_moins_2:'valeurs D&D ±2','4d6_3_meilleurs':'4d6, 3 meilleurs dés','3d6':'3d6',fixe:'fixe'};
const FMT=v=>typeof v==='boolean'?(v?'oui':'non'):v===''||v==null?'—':typeof v==='number'?fr(v):OPTL[v]||String(v).replace(/_/g,' ');
const PCT10=/(^|\.)(prix|or|nourriture|production|mana|rendement|frequence_pct|proportion_pct|entretien|part_carte_pct|poids)$/;
function rangeOf(t,k,v,d){
 if(typeof v!=='number')return null;
 if(k.startsWith('caracteristiques.')){const ti=tirageOf(t,d);
  if(t==='monstre'&&ti==='plus_moins_2')return {m:v,a:Math.max(1,v-2),b:Math.min(30,v+2)};
  if(t==='personnage'&&ti!=='fixe'){const eb=((byRef('espece',d.espece)||{}).bonus||{})[k.split('.')[1]]||0;return {m:(ti==='3d6'?10.5:12.2)+eb,a:3+eb,b:18+eb,n:ti==='3d6'?'3d6':'4d6, 3 meilleurs'+(eb?`, ${sg(eb)} d'espèce`:''),tire:1}}
  return null}
 if(t==='monstre'&&k==='stats_combat.pv_max'){const p=parseDice(gp(d,'stats_combat.des_de_vie'));return p?{m:Math.floor(p.n*(p.f+1)/2+p.k),a:Math.max(1,p.n+p.k),b:p.n*p.f+p.k,n:gp(d,'stats_combat.des_de_vie')}:null}
 if(t==='arme'&&k==='degats_max'){const r=CALC.arme(d,true);return {m:(r.min+r.max)/2,a:r.min,b:r.max,n:`dé de D&D : 1d${v}, qualité ${d.qualite||'ordinaire'}`}}
 if((t==='monstre'&&k==='stats_combat.ca')||(PCT10.test(k)&&v)){const ip=Number.isInteger(v)&&v>=5,a=ip?Math.round(v*.9):Math.round(v*.9*10)/10,b=ip?Math.round(v*1.1):Math.round(v*1.1*10)/10;return a===b?null:{m:v,a,b,n:'±10 %'}}
 return null}
const HSEED={};
function hEssai(id){const f=F[id];const d=Object.assign({},f.data,{seed_essai:HSEED[id]||f.data.seed_essai||1});const r=CALC.histoire(d);const k=r.findIndex(x=>x.l.startsWith('Essai'));const g=r.find(x=>x.l==='Garde-fou');return `<section class="vsec"><h3>Essai avec la seed ${d.seed_essai}</h3>${r.slice(k).map(x=>`<div class="vcase filled"><div class="vl">${esc(x.l.startsWith('Essai')?'Résumé':x.l)}</div><div class="vv">${esc(x.det||x.v)}</div></div>`).join('')}<div class="vcase filled"><div class="vl">Garde-fou</div><div class="vv"><b>${esc(g.v)}</b> <span class="rg">${esc(g.det)}</span></div></div><p style="margin:10px 0 0"><button class="btn" data-hseed="${id}">Tirer une autre seed</button></p></section>`}
function sheetHTML(id){const f=F[id],t=f.type,d=f.data;
 const one=(l,val,r)=>`<div class="vcase filled"><div class="vl">${esc(l.replace(/\s*\(ex\.[^)]*\)/,''))}</div><div class="vv">${r?`<b>${esc(fr(r.m))}</b> <span class="rg">de ${esc(fr(r.a))} à ${esc(fr(r.b))}${r.n?` · ${esc(r.n)}`:''}</span>`:`<b>${esc(val)}</b>`}</div></div>`;
 const secs=FT[t].s.map(s=>{const rows=s.f.filter(x=>!['nom','id','description','version'].includes(x.k)).map(x=>{const v=gp(d,x.k);
   if(x.t==='l'){const arr=v||[];if(!arr.length)return '';return `<div class="vcase filled shl-w"><div class="vl">${esc(x.l)}</div><div class="vv">${arr.map(r=>`<div class="shl">${x.cols.map(c=>r[c.k]===''||r[c.k]==null?'':`<span><small>${esc(c.l)}</small> ${esc(c.t==='r'?((refOpts(c.ty).find(o=>o[0]===r[c.k])||[0,r[c.k]])[1]):FMT(r[c.k]))}</span>`).join('')}</div>`).join('')}</div></div>`}
   if(x.t==='r'){if(!v)return '';const ref=refOpts(x.ty).find(o=>o[0]===v);return one(x.l,ref?ref[1]:FMT(v))}
   if(x.t==='n'){const n=v??x.d;const r=rangeOf(t,x.k,n,d);if(!r&&!n&&!x.k.startsWith('caracteristiques.'))return '';return one(t==='arme'&&x.k==='degats_max'?'Dégâts par coup':x.l,x.u==='+'?sg(n):FMT(n)+(x.u?' '+x.u:''),r)}
   if(x.t==='b')return v?one(x.l,'oui'):'';
   if(v===''||v==null)return '';return one(x.l,FMT(v))}).join('');
  return rows?`<section class="vsec"><h3>${esc(s.h)}</h3>${rows}</section>`:''}).join('');
 return `<article class="vierge sheet"><header class="vh"><div><div class="hint" style="color:inherit;opacity:.8">Fiche ${esc(FT[t].n.toLowerCase())}</div><h2>${esc(d.nom||'Sans nom')}</h2></div></header>${d.description?`<p class="vintro">${esc(d.description)}</p>`:''}<div class="vsecs">${t==='histoire'?hEssai(id):''}${secs||'<p class="hint">Aucune valeur.</p>'}</div><p class="hint" style="padding:0 22px 16px">En gras, la valeur moyenne ; à côté, la fourchette d'un exemplaire tiré en jeu. Une valeur sans fourchette est fixe.</p></article>`}
let dsel={};
function openItem(id){
  const i=byId[id];if(!i)return;cur=i;
  const c=CAT[i.cat],v=tri[i.id]||'';
  const idx=list.findIndex(x=>x.id===id);
  const f=Object.entries(i.f).filter(([k,x])=>x&&x!=='—'&&!(k==='Statut'));
  const chipsOf=(t,arr)=>arr&&arr.length?`<div class="sec">${t}</div><div>${arr.map(s=>`<span class="mchip">${esc(s)}</span>`).join('')}</div>`:'';
  const sl=x=>norm(x).replace(/\(.*?\)/g,'').replace(/[^a-z0-9]+/g,'_').replace(/^_|_$/g,'');
  const blank=o=>Array.isArray(o)?[]:o===null?null:typeof o==='object'?Object.fromEntries(Object.entries(o).map(([k,v])=>[k,blank(v)])):typeof o==='number'?0:typeof o==='boolean'?false:'';
  let skel=null;const ex=c.tpl&&EX[c.tpl];
  if(ex){skel=blank(ex);Object.assign(skel,{id:slugId(i),nom:i.alt?i.alt.split(/[:,(]/)[0].trim():i.nom,licence:i.lic==='wotc'?'renomme':i.lic==='nouveau'?'generique':i.lic,version:v||'',tags:[sl(i.sub)]});
    if(c.tpl==='Monstre'){skel.type_creature=TYPES[i.sub]||'';skel.environnements=(i.biomes||[]).map(b=>({id:sl(b),frequence:0}))}
    if(c.tpl==='Arme'){const k=i.f['Catégorie']||'';skel.categorie=/^Simple/.test(k)?'simple':/^De guerre/.test(k)?'guerre':'exotique';const d=(i.f['Dégâts']||'').split(/[,(]/)[0].trim();skel.degats=[{type:sl(d),min:0,max:0}];if(/hast|2 cases/.test(k+i.f['Portée']))skel.portee={min:1,max:2}}
    if(c.tpl==='Matériau'){skel.famille=sl(i.f.Famille||'')}
    if(c.tpl==='Environnement'&&i.cat==='biomes'){const b=D.biomes.find(x=>x.id===i.id);skel.rencontres=[...b.typ.map(m=>({monstre:sl(m),poids:0,rang:'commun'})),...b.rare.map(m=>({monstre:sl(m),poids:0,rang:'rare'}))]}
    if(c.tpl==='Environnement'&&i.cat==='environnements'){const f=i.f.Famille||'';skel.famille=/Plan/.test(f)?'plan':/Sous l|eau/.test(i.nom)?'aquatique':/Souterrain/.test(i.nom)?'souterrain':'terrestre'}
  }
  $('drawer').innerHTML=`<div class="dh"><div class="x"><span style="display:flex;gap:6px"><button id="prev" ${idx>0?'':'disabled'} aria-label="Fiche précédente">‹</button><button id="next" ${idx>=0&&idx<list.length-1?'':'disabled'} aria-label="Fiche suivante">›</button></span><button id="close">Fermer</button></div><div style="font-size:14px;opacity:.8">${c.n} · ${esc(i.sub)}</div><h2 id="dtitle">${esc(i.nom)}</h2>${i.alt?`<div class="alt">Nom pour notre jeu : <b>${esc(i.alt)}</b></div>`:''}</div>
  <div class="db"><div class="flabel">Tri pour la sortie <span class="hint">(touches 1, 2, 3, 0)</span></div><div class="bigtri" data-id="${i.id}">${['v1','patch','ecarte',''].map(k=>`<button data-t="${k}" aria-pressed="${v===k}">${k?TRI[k]:'Non trié'}</button>`).join('')}</div>
  ${(()=>{const ex=CAT2T[i.cat]?fichesOf(i.id):[];if(!ex.length)return '';const sel=ex.find(([x])=>x===dsel[i.id])||ex.find(([,f])=>f.type===CAT2T[i.cat])||ex[0];return `${ex.length>1?`<div class="chips" style="margin:10px 0 0">${ex.map(([x,f])=>`<button class="chip" data-dsheet="${x}" data-item="${i.id}" aria-pressed="${x===sel[0]}">${esc(f.data.nom||'Sans nom')}<small>${esc(FT[f.type].n)}</small></button>`).join('')}</div>`:''}<div class="dsheet">${sheetHTML(sel[0])}</div>`})()}
  <details class="dinfo"${CAT2T[i.cat]&&fichesOf(i.id).length?'':' open'}><summary>Infos du catalogue</summary><dl><dt>Licence</dt><dd><span class="badge b-${i.lic}">${LIC[i.lic]}</span>${i.f.Statut&&i.f.Statut.length>8?` <span class="hint">${esc(i.f.Statut)}</span>`:''}</dd>${f.map(([k,x])=>`<dt>${esc(k)}</dt><dd>${esc(x)}</dd>`).join('')}</dl>
  ${chipsOf('Sous-classes hors SRD',i.subs)}${chipsOf('Contenu',i.elems)}
  ${i.cat==='monstres'?`<div class="sec">Biomes</div>${(i.biomes||[]).length?i.biomes.map(b=>`<span class="mchip">${esc(b)}</span>`).join(''):'<p class="hint">Pas encore placé dans un biome du catalogue.</p>'}`:''}
  </details>${CAT2T[i.cat]&&!fichesOf(i.id).length?`<p class="hint" style="margin-top:12px">Cette entité n'a pas encore de fiche remplie.</p>`:''}
  </div>`;
  document.body.classList.add('open');
  $('close').focus();
}
function closeItem(){document.body.classList.remove('open');const id=cur&&cur.id;cur=null;const e=id&&document.querySelector(`.card[data-open="${id}"]`);if(e)e.focus()}
async function setTri(id,v){
  const old=tri[id]||'';if(old===v)return;
  if(v)tri[id]=v;else delete tri[id];
  saveLocal();
  if(db){try{setSave('Enregistrement…');if(v)await db.collection('tri').doc(id).set({v,nom:byId[id].nom,cat:byId[id].cat,t:Date.now()});else await db.collection('tri').doc(id).delete();setSave('Tri enregistré en ligne.')}catch(e){setSave('Échec de l\'enregistrement en ligne ('+(e&&e.code||'erreur')+'). Le tri reste gardé dans ce navigateur.')}}
}
document.addEventListener('click',async e=>{
  const t=e.target.closest('button,[data-open],a');if(!t)return;
  const tb=t.closest('.tri,.bigtri');
  if(tb&&t.tagName==='BUTTON'){e.stopPropagation();const id=tb.dataset.id;let v=t.dataset.t;if(tb.classList.contains('tri')&&tri[id]===v)v='';await setTri(id,v);render();if(cur&&cur.id===id)openItem(id);return}
  if(t.id==='close'){closeItem();return}
  if(t.id==='prev'||t.id==='next'){const i=list.findIndex(x=>x.id===cur.id)+(t.id==='next'?1:-1);if(list[i])openItem(list[i].id);return}
  if(t.id==='copy'){try{await navigator.clipboard.writeText($('skel').textContent);$('copied').textContent='Copié.'}catch(x){$('copied').textContent='Copie refusée : sélectionne le texte à la main.'}return}
  if(t.dataset.open){openItem(t.dataset.open);return}
  if(t.dataset.go){if(t.dataset.tsec!=null)closeItem();if(t.dataset.biomes){st.mode='biome';saveUI()}location.hash=t.dataset.go;if(t.dataset.tsec!=null){st.tsec=+t.dataset.tsec;render()}return}
  if(t.dataset.tsecSel!=null){st.tsec=+t.dataset.tsecSel;render();return}
  if(t.dataset.copy!=null){const p=document.querySelectorAll('pre[data-c]')[+t.dataset.copy];try{await navigator.clipboard.writeText(p.textContent);t.textContent='Copié'}catch(x){t.textContent='Copie refusée'}return}
  if(t.dataset.f){st[t.dataset.f]=t.dataset.v;render();return}
  if(t.dataset.view){st.view=t.dataset.view;saveUI();render();return}
  if(t.dataset.mode){st.mode=t.dataset.mode;st.sub='';st.biome='';saveUI();render();return}
  if(t.dataset.bulk!=null){
    const v=t.dataset.bulk,ids=list.map(i=>i.id).filter(id=>(tri[id]||'')!==v);
    if(!ids.length)return;
    if(t.dataset.confirm!=='1'){t.dataset.confirm='1';t.textContent=`Confirmer pour ${ids.length} ?`;return}
    const msg=$('bulkmsg');let n=0;
    for(const id of ids){await setTri(id,v);n++;if(msg)msg.textContent=`${n} / ${ids.length}`}
    render();return
  }
});
$('scrim').addEventListener('click',closeItem);
document.addEventListener('input',e=>{if(e.target.id==='q'){st.q=e.target.value;rerenderKeepFocus()}});
document.addEventListener('keydown',e=>{
  if(cur){
    if(e.key==='Escape')closeItem();
    else if(e.target.tagName!=='INPUT'){const m={'1':'v1','2':'patch','3':'ecarte','0':''};if(e.key in m){setTri(cur.id,m[e.key]).then(()=>{render();openItem(cur.id)})}else if(e.key==='ArrowRight')$('next')&&!$('next').disabled&&$('next').click();else if(e.key==='ArrowLeft')$('prev')&&!$('prev').disabled&&$('prev').click()}
    if(e.key==='Tab'){const f=[...$('drawer').querySelectorAll('button:not([disabled])')];if(f.length){if(e.shiftKey&&document.activeElement===f[0]){e.preventDefault();f.at(-1).focus()}else if(!e.shiftKey&&document.activeElement===f.at(-1)){e.preventDefault();f[0].focus()}}}
  }else if(e.key==='Enter'&&e.target.dataset&&e.target.dataset.open)openItem(e.target.dataset.open);
});
let desk=null;
async function installBtn(){const el=$('install');if(!el||!desk||!desk.install)return;try{if(await desk.install.state()==='available'){el.innerHTML='<button class="btn primary" id="inst">Installer l\'app sur l\'ordinateur</button>'}}catch(e){}}
document.addEventListener('click',e=>{if(e.target.id==='inst'&&desk){desk.install.request().catch(()=>{})}});
(async()=>{try{desk=window.claude&&await window.claude.use('desktop')}catch(e){desk=null}if(st.tab==='projet')installBtn()})();
/* ===== Suivi du projet : Synthèse, Projet, Règles et décisions, Développement, Historique et qualité ===== */
const R2=window.__R||{sections:[],source:{}};
const DEV={afaire:'À faire',encours:'En cours',bloque:'Bloqué',termine:'Terminé',averifier:'À vérifier'};
const DEVO=['encours','bloque','averifier','afaire','termine'];
const REG={valide:'Validé',dnd:'D&D',propose:'Proposé',adecider:'À décider'};
const RK={v:'valide',d:'dnd',p:'propose',pv:'propose',a:'adecider'};
const QUAL={verifie:'Actuel et vérifié',nonverifie:'Actuel, non vérifié récemment',remplace:'Remplacé par une autre version',obsolete:'Ancien ou obsolète',doublon:'Doublon possible',averifier:'À vérifier',aarbitrer:'À arbitrer'};
const ATYPE={contradiction:'Contradiction',ancien:'Information ancienne',non_confirme:'Statut non confirmé',source_manquante:'Source manquante',verification:'À vérifier'};
const TYPEN={jalon:'Jalon',tache:'Tâche',decision:'Décision',question:'Question',alerte:'Alerte'};
const IMP={1:'Haute',2:'Moyenne',3:'Basse'};
const PROJ='https://claude.ai/code/project/chan_01XPvmBLVvKTkbu4gG7CShkG';
const FILS={
 principal:{n:'Fil principal (chat du projet)',th:PROJ},
 '00':{n:'[00] Direction générale',doc:'https://claude.ai/artifact/PugfctUAQ7wnxeGPpZPeKz',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkG7JEDaVWvyaPcNPPZXqDRrw'},
 '01':{n:'[01] Gameplay, temps et actions',doc:'https://claude.ai/artifact/QeDyE6rsVMV7k9hykpKLUU',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGK2MiHXuUiSpjHAgA2gQGcq'},
 '02':{n:'[02] Combat, moteur tactique',doc:'https://claude.ai/artifact/Swy885GazTEzkwypSQtt39',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGHDDmyuyLXqg3Dtf8M1UmyM'},
 '03':{n:'[03] Progression, personnages et XP',doc:'https://claude.ai/artifact/5abAWv874q7rBjKpU7dYiK',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGFV73gWSB7r6mAqMVNfkXNw'},
 '04':{n:'[04] Narration, quêtes et événements',doc:'https://claude.ai/artifact/ERqDSerYe8sNNyvuxVYqU7',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGTSmiFm3Be37njvQMrk6v3M'},
 '05':{n:'[05] Gestion, ville et territoire',doc:'https://claude.ai/artifact/T7H5qBAA3LVtd7BfPMwBU6',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGB7C2ig87gyjFUTvbwSa4HY'},
 '06':{n:'[06] Technique, sauvegarde et V1',doc:'https://claude.ai/artifact/7QSaTPcPxJs3i7CpPrXGWW',th:PROJ+'?thread=cmsg_01XPvmBLVvKTkbu4gG7CShkGTXzE3yq79btbyURmgHgJDz'}};
const REPO='https://github.com/Wezaem0n/jeu-fantasy';
let SU={},JR=[],suState='loading',dl=null,sf={dev:'',type:'',fil:'',q:'',rs:'',rsec:'',qa:'',jq:''},suCur=null,suEdit=false;
const safeUrl=u=>/^https:\/\//.test(String(u||''))?u:'';
const ext=(u,t)=>safeUrl(u)?`<a href="${esc(u)}" target="_blank" rel="noopener">${esc(t)}</a>`:esc(t);
const dfr=s=>{if(!s)return '—';const m=String(s).match(/^(\d{4})-(\d\d)-(\d\d)(?:T(\d\d):(\d\d))?/);if(!m)return esc(s);const M=['janv.','févr.','mars','avr.','mai','juin','juil.','août','sept.','oct.','nov.','déc.'];const d=+m[3];let r=`${d===1?'1er':d} ${M[+m[2]-1]} ${m[1]}`;if(m[4]){const x=new Date(s);if(!isNaN(x))r+=' à '+x.toLocaleTimeString('fr-FR',{hour:'2-digit',minute:'2-digit'})}return r};
const today=()=>{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`};
const items_=t=>Object.entries(SU).filter(([id,x])=>id[0]!=='_'&&x&&(!t||x.type===t)).map(([id,x])=>Object.assign({id},x));
const live=x=>x.qualite!=='remplace'&&x.qualite!=='obsolete';
const devB=v=>v?`<span class="sd sd-${esc(v)}"><i></i>${esc(DEV[v]||v)}</span>`:'';
const regB=(v,pv)=>v?`<span class="sr sr-${esc(v)}">${esc(REG[v]||v)}${pv?' · provisoire':''}</span>`:'';
const priB=v=>v&&TRI[v]?`<span class="sp sp-${esc(v)}">${esc(TS[v]==='✕'?'Écarté':TS[v]==='P'?'Patch':'V1')}</span>`:'';
const quaB=v=>v&&QUAL[v]?`<span class="sq sq-${esc(v)}">${esc(QUAL[v])}</span>`:'';
const filB=f=>f&&FILS[f]?`<span class="sf">${esc(f==='principal'?'Fil principal':'['+f+']')}</span>`:'';
function suRow(x,extra=''){return `<button class="srow" data-su="${esc(x.id)}"><span class="st-t"><b>${esc(x.titre)}</b>${x.resume?`<small>${esc(x.resume)}</small>`:''}</span><span class="st-m">${filB(x.fil)}${priB(x.prio)}${regB(x.regle,x.provisoire)}${devB(x.dev)}${extra}</span></button>`}
function emptySU(){return suState==='loading'?'<div class="empty">Chargement du suivi…</div>':suState==='off'?'<div class="empty">Le suivi est enregistré dans la base en ligne de l\'app, qui n\'est pas disponible ici. Ouvre l\'app depuis Claude pour le voir.</div>':''}
function rgAll(){const o=[];for(const s of R2.sections)for(const r of s.r)o.push({s:s.t,t:r[0],k:r[1],x:r[2]});return o}
function rgCount(){const c={valide:0,dnd:0,propose:0,adecider:0,pv:0};for(const r of rgAll()){c[RK[r.k]]++;if(r.k==='pv')c.pv++}return c}
function etat(){return SU._etat||{}}
/* ---------- Synthèse ---------- */
function renderSynthese(){
 if(suState!=='ok')return `<div class="page-h"><h2>Synthèse</h2></div>`+emptySU();
 const E=etat(),T=items_('tache').filter(live),J=items_('jalon').filter(live),D=items_('decision'),Q=items_('question').filter(x=>live(x)&&x.etat!=='tranche'),A=items_('alerte').filter(x=>x.etat!=='resolu');
 const work=[...J,...T];const dc={};for(const k of DEVO)dc[k]=work.filter(x=>x.dev===k).length;
 const attente=Q.length;
 const rc=rgCount(),rt=Object.values(rc).reduce((a,b)=>a+b,0)-rc.pv;
 const c=counts(items);
 const pri=work.filter(x=>x.rang).sort((a,b)=>a.rang-b.rang).slice(0,3);
 const dv=D.filter(x=>x.regle==='valide'&&live(x)).sort((a,b)=>String(b.date||'').localeCompare(String(a.date||''))).slice(0,4);
 const arb=Q.filter(x=>x.arbitrage).sort((a,b)=>(a.importance||3)-(b.importance||3));
 const prop=Q.filter(x=>!x.arbitrage);
 const at={};for(const a of A)(at[a.a_type]=at[a.a_type]||[]).push(a);
 const cur=J.find(x=>x.id===E.etape_id);
 let h=`<section class="hero"><div class="hero-main"><div class="eyebrow">Étape actuelle</div><h2>${esc(cur?cur.titre:E.etape||'—')}</h2><p>${esc(E.etat||'')}</p>
 <div class="hero-meta"><span>Mise à jour du suivi : <b>${dfr(E.maj)}</b></span><span>Dernière vérification des sources : <b>${dfr(E.verif)}</b></span>${E.etat_general?`<span>État général : <b>${esc(E.etat_general)}</b></span>`:''}</div></div>
 <div class="hero-side">${cur?`<button class="btn" data-su="${esc(cur.id)}">Voir le jalon</button>`:''}<a class="btn" href="#projet">Projet détaillé</a></div></section>`;
 h+=`<section class="kgrid" aria-label="Avancement réel">${[['termine','Terminés'],['encours','En cours'],['afaire','À faire'],['bloque','Bloqués'],['averifier','À vérifier']].map(([k,n])=>`<button class="kpi k-${k}" data-pf="${k}"><span class="kn">${dc[k]}</span><span class="kl">${n}</span></button>`).join('')}<button class="kpi k-attente" data-gotab="regles" data-rs2="attente"><span class="kn">${attente}</span><span class="kl">En attente de validation</span></button></section>
 <p class="hint">Jalons et tâches du suivi, comptés par avancement réel du développement (${work.length} en tout). Aucun pourcentage global n'est calculé : les trois mesures ci-dessous sont indépendantes.</p>`;
 h+=`<div class="s3">
 <section class="panel"><h3>Conception</h3><p class="pl">Règles du document de référence, relevées le ${dfr(R2.source.releve)} (révision ${esc(R2.source.rev)}).</p>${stackBar([[rc.valide,'var(--v1)','Validé'],[rc.dnd,'var(--srd)','D&D'],[rc.propose,'var(--patch)','Proposé'],[rc.adecider,'var(--wotc)','À décider']],rt)}
 <ul class="leg">${[['valide','var(--v1)'],['dnd','var(--srd)'],['propose','var(--patch)'],['adecider','var(--wotc)']].map(([k,cl])=>`<li><i class="dot" style="background:${cl}"></i>${REG[k]} <b>${rc[k]}</b></li>`).join('')}</ul><p class="hint">dont ${rc.pv} marquées « Provisoire » dans le document. <a href="#regles">Voir les règles</a></p></section>
 <section class="panel"><h3>Implémentation</h3><p class="pl">Jalons du code, d'après les PR fusionnées et les tests (Godot 4).</p>${stackBar(DEVO.map(k=>[J.filter(x=>x.dev===k).length,`var(--d-${k})`,DEV[k]]),J.length)}
 <ul class="leg">${DEVO.map(k=>`<li><i class="dot" style="background:var(--d-${k})"></i>${DEV[k]} <b>${J.filter(x=>x.dev===k).length}</b></li>`).join('')}</ul><p class="hint">${esc((SU._prs&&SU._prs.resume)||'')} <a href="#dev">Développement</a></p></section>
 <section class="panel"><h3>Contenu de la V1</h3><p class="pl">Tri du catalogue (${items.length} éléments), enregistré dans l'app.</p>${stackBar([[c.v1,'var(--v1)','V1'],[c.patch,'var(--patch)','Patch'],[c.ecarte,'var(--ecarte)','Écarté']],items.length)}
 <ul class="leg"><li><i class="dot" style="background:var(--v1)"></i>V1 <b>${c.v1}</b></li><li><i class="dot" style="background:var(--patch)"></i>Patch <b>${c.patch}</b></li><li><i class="dot" style="background:var(--ecarte)"></i>Écarté <b>${c.ecarte}</b></li><li>Non trié <b>${c.none}</b></li></ul><p class="hint">Classé V1 ne veut pas dire développé. <a href="#apercu">Catalogue</a></p></section></div>`;
 h+=`<div class="s2"><section class="panel"><div class="ph"><h3>Priorités</h3><a href="#projet">Tout le projet</a></div>${pri.length?`<ol class="prio">${pri.map(x=>`<li><button data-su="${esc(x.id)}"><span class="pn">${x.rang}</span><span class="pt"><b>${esc(x.titre)}</b><small>Importance ${esc(IMP[x.importance]||'—')}${(x.deps||[]).length?' · dépend de : '+x.deps.map(d=>esc((SU[d]&&SU[d].titre)||d)).join(', '):''}</small></span>${devB(x.dev)}</button></li>`).join('')}</ol>`:'<p class="hint">Aucune priorité définie.</p>'}</section>
 <section class="panel"><div class="ph"><h3>Décisions</h3><a href="#regles">Règles et décisions</a></div>
 ${arb.length?`<h4>À toi de trancher <span class="cnt">${arb.length}</span></h4>${arb.slice(0,4).map(x=>suRow(x)).join('')}${arb.length>4?`<a class="more" href="#regles">+ ${arb.length-4} autres</a>`:''}`:''}
 ${prop.length?`<h4>Propositions en attente <span class="cnt">${prop.length}</span></h4>${prop.slice(0,2).map(x=>suRow(x)).join('')}`:''}
 <h4>Dernières décisions validées</h4>${dv.map(x=>suRow(x,`<small class="dt">${dfr(x.date)}</small>`)).join('')||'<p class="hint">Aucune.</p>'}</section></div>`;
 h+=`<div class="s2"><section class="panel"><div class="ph"><h3>Alertes</h3><a href="#qualite">Qualité</a></div>${Object.keys(ATYPE).filter(k=>at[k]).map(k=>`<h4>${ATYPE[k]} <span class="cnt">${at[k].length}</span></h4>${at[k].slice(0,3).map(x=>suRow(x,quaB(x.qualite))).join('')}`).join('')||'<p class="hint">Aucune alerte ouverte.</p>'}</section>
 <section class="panel"><div class="ph"><h3>Activité récente</h3><a href="#qualite" data-qa="hist">Historique</a></div>${journalList(JR.slice(0,7))}</section></div>`;
 return h}
function stackBar(parts,tot){return `<div class="sbar" role="img" aria-label="${parts.map(p=>p[2]+' '+p[0]).join(', ')}">${parts.map(([n,cl,l])=>n?`<i style="width:${tot?n/tot*100:0}%;background:${cl}" title="${esc(l)} : ${n}"></i>`:'').join('')}</div>`}
function journalList(a){if(!a.length)return '<p class="hint">Aucune entrée.</p>';return `<ol class="jl">${a.map(j=>`<li><time>${dfr(j.t)}</time><div><b>${esc(j.titre||'')}</b>${j.avant||j.apres?`<small>${esc(j.avant||'—')} → ${esc(j.apres||'—')}</small>`:''}${j.source?`<small class="src">${esc(j.source)}</small>`:''}</div>${j.ref&&SU[j.ref]?`<button class="lk" data-su="${esc(j.ref)}">Ouvrir</button>`:''}</li>`).join('')}</ol>`}
/* ---------- Projet ---------- */
function renderProjet2(){
 let h=`<div class="page-h"><h2>Projet</h2><p>Jalons, tâches et priorités. Le statut affiché est l'avancement réel : il ne passe à « Terminé » que sur preuve (PR fusionnée, tests).</p></div>`;
 if(suState!=='ok')return h+emptySU()+`<h3 class="sec">Étapes du projet (vue d'origine)</h3>`+renderProjet();
 const all=[...items_('jalon'),...items_('tache')];
 const fl=all.filter(x=>(!sf.dev||x.dev===sf.dev)&&(!sf.fil||x.fil===sf.fil)&&(!sf.q||norm(x.titre+' '+(x.resume||'')).includes(norm(sf.q))));
 h+=`<div class="tools"><input class="search" id="sq" type="search" placeholder="Chercher un jalon ou une tâche" value="${esc(sf.q)}" aria-label="Recherche"></div>`;
 h+=chipsSF('Avancement','dev',[{v:'',n:'Tous',c:all.length},...DEVO.map(k=>({v:k,n:DEV[k],c:all.filter(x=>x.dev===k).length}))]);
 h+=chipsSF('Fil','fil',[{v:'',n:'Tous'},...Object.keys(FILS).filter(f=>all.some(x=>x.fil===f)).map(f=>({v:f,n:f==='principal'?'Principal':'['+f+']',c:all.filter(x=>x.fil===f).length}))]);
 const J=fl.filter(x=>x.type==='jalon').sort((a,b)=>(a.ordre||99)-(b.ordre||99)),T=fl.filter(x=>x.type==='tache').sort((a,b)=>(a.rang||99)-(b.rang||99)||DEVO.indexOf(a.dev)-DEVO.indexOf(b.dev));
 h+=`<section class="panel"><div class="ph"><h3>Jalons</h3><span class="cnt">${J.length}</span></div>${J.map(x=>suRow(x)).join('')||'<p class="hint">Aucun jalon pour ces filtres.</p>'}</section>`;
 h+=`<section class="panel"><div class="ph"><h3>Tâches</h3><span class="cnt">${T.length}</span>${db?'<button class="btn" data-newsu="tache">Nouvelle tâche</button>':''}</div>${T.map(x=>suRow(x,x.rang?`<span class="rk">Priorité ${x.rang}</span>`:'')).join('')||'<p class="hint">Aucune tâche pour ces filtres.</p>'}</section>`;
 h+=`<details class="panel arch"><summary><b>Étapes du projet</b> · vue d'origine conservée (liste du 30 novembre complétée jusqu'au 14 décembre)</summary>${renderProjet()}</details>`;
 return h}
function chipsSF(label,key,opts){return `<div class="flabel">${label}</div><div class="chips">${opts.map(o=>`<button class="chip" data-sf="${key}" data-v="${esc(o.v)}" aria-pressed="${sf[key]===o.v}">${esc(o.n)}${o.c!=null?`<small>${o.c}</small>`:''}</button>`).join('')}</div>`}
/* ---------- Règles et décisions ---------- */
function renderRegles2(){
 const rc=rgCount(),rt=rc.valide+rc.dnd+rc.propose+rc.adecider,src=R2.source;
 let h=`<div class="page-h"><h2>Règles et décisions</h2><p>La référence est le document <a href="${esc(src.url)}" target="_blank" rel="noopener">Règles du jeu</a> : il fait foi. Cette page en montre un relevé daté ; en cas d'écart, c'est le document qui compte.</p></div>`;
 h+=`<section class="panel ref"><div class="ph"><h3>Référence des règles</h3><span class="hint">Relevé du ${dfr(src.releve)}, révision ${esc(src.rev)} du document · ${rt} règles</span></div>${stackBar([[rc.valide,'var(--v1)','Validé'],[rc.dnd,'var(--srd)','D&D'],[rc.propose,'var(--patch)','Proposé'],[rc.adecider,'var(--wotc)','À décider']],rt)}
 <p class="leg2">${Object.keys(REG).map(k=>`<span class="sr sr-${k}">${REG[k]} ${rc[k]}</span>`).join(' ')} <span class="hint">· ${rc.pv} règles portent « Provisoire » dans le document : affichées en Proposé avec la mention provisoire, en attendant ton arbitrage (voir Qualité).</span></p>
 <p class="hint">Validé : décidé par Alexandre. D&D : règle de D&D appliquée par défaut. Proposé : recommandation en attente de ta réponse. À décider : pas encore tranché, aucun contenu ne doit en dépendre. Un statut de règle ne dit rien de l'implémentation.</p></section>`;
 if(suState==='ok'){
  const D=items_('decision'),Q=items_('question');
  const qa=Q.filter(x=>live(x)&&x.etat!=='tranche'&&x.arbitrage),qp=Q.filter(x=>live(x)&&x.etat!=='tranche'&&!x.arbitrage);
  h+=`<div class="s2"><section class="panel"><div class="ph"><h3>Questions à trancher</h3><span class="cnt">${qa.length}</span></div>${qa.map(x=>suRow(x)).join('')||'<p class="hint">Aucune.</p>'}${qp.length?`<h4>Propositions en attente</h4>${qp.map(x=>suRow(x)).join('')}`:''}</section>
  <section class="panel"><div class="ph"><h3>Décisions enregistrées</h3><span class="cnt">${D.length}</span>${db?'<button class="btn" data-newsu="decision">Enregistrer une décision</button>':''}</div>${D.sort((a,b)=>String(b.date||'').localeCompare(String(a.date||''))).map(x=>suRow(x,`<small class="dt">${dfr(x.date)}</small>${x.qualite==='remplace'?quaB('remplace'):''}`)).join('')||'<p class="hint">Aucune.</p>'}</section></div>`;
 }else h+=emptySU();
 const secs=R2.sections;
 h+=`<div class="tools" id="rg-top"><input class="search" id="rq" type="search" placeholder="Chercher dans les règles" value="${esc(sf.rq||'')}" aria-label="Recherche dans les règles"></div>`;
 h+=chipsSF('Statut','rs',[{v:'',n:'Tous',c:rt},...Object.keys(REG).map(k=>({v:k,n:REG[k],c:rc[k]})),{v:'pv',n:'Provisoire',c:rc.pv}]);
 h+=`<nav class="rg-toc" aria-label="Parties des règles">${secs.map((s,i)=>`<a href="#regles" data-rg="${i}">${esc(s.t)}</a>`).join('')}<a href="#regles" data-rg="test">Test du garde-fou</a><a href="#regles" data-rg="q">Questions tranchées</a><a href="#regles" data-rg="liens">Liens avec les fils</a><a href="#regles" data-rg="arch">Ancienne copie</a></nav>`;
 const q=norm(sf.rq||'');let shown=0;
 h+=secs.map((s,i)=>{const rr=s.r.filter(r=>(!sf.rs||(sf.rs==='pv'?r[1]==='pv':RK[r[1]]===sf.rs))&&(!q||norm(r[0]+' '+r[2]).includes(q)));shown+=rr.length;if(!rr.length)return '';return `<section class="panel rg-sec" id="rg-${i}"><div class="ph"><h3>${esc(s.t)}</h3><span class="cnt">${rr.length}</span></div><table class="stack"><thead><tr><th>Règle</th><th>Statut</th></tr></thead><tbody>${rr.map(r=>`<tr><td>${esc(r[0])}</td><td>${regB(RK[r[1]],r[1]==='pv')}${r[2]?`<small class="rq">${esc(r[2])}</small>`:''}</td></tr>`).join('')}</tbody></table></section>`}).join('');
 if(!shown)h+='<div class="empty">Aucune règle ne correspond.</div>';
 h+=`<section class="panel" id="rg-test"><h3>Le test du garde-fou</h3><p class="pl">Avant d'ajouter un contenu au catalogue, on répond à ces 7 questions (document de référence).</p><ol>${(R2.test||[]).map(x=>`<li>${esc(x)}</li>`).join('')}</ol></section>`;
 h+=`<section class="panel" id="rg-q"><h3>Questions tranchées</h3><p class="pl">Rubrique « Questions encore ouvertes » du document : toutes ont une réponse.</p><ol>${(R2.q||[]).map(x=>`<li>${esc(x)}</li>`).join('')}</ol></section>`;
 h+=`<section class="panel" id="rg-liens"><h3>Liens avec les autres fils</h3><div class="scroll"><table class="stack"><thead><tr><th>Fil</th><th>Ce qu'il décide</th><th>Ce qu'il doit respecter</th><th>Point à accorder</th></tr></thead><tbody>${(R2.liens||[]).map(l=>`<tr>${l.map(c=>`<td>${esc(c)}</td>`).join('')}</tr>`).join('')}</tbody></table></div><h4>Fils du projet</h4><ul class="fils">${Object.entries(FILS).map(([k,f])=>`<li><b>${esc(f.n)}</b> ${f.th?ext(f.th,'Ouvrir la discussion'):''}${f.doc?' · '+ext(f.doc,'Document du fil'):''}</li>`).join('')}</ul></section>`;
 h+=`<details class="panel arch" id="rg-arch"><summary><b>Ancienne copie des règles dans l'app</b> · copie du ${esc(RG.maj)}, 213 règles, remplacée le 14 décembre 2026 par le relevé ci-dessus</summary>${renderRegles()}</details>`;
 return h}
/* ---------- Développement ---------- */
function renderDev(){
 let h=`<div class="page-h"><h2>Développement</h2><p>Implémentation Godot 4 dans le dépôt ${ext(REPO,'Wezaem0n/jeu-fantasy')}. Seules les PR fusionnées et les tests comptent comme preuve.</p></div>`;
 if(suState!=='ok')return h+emptySU();
 const P=SU._prs||{},L=(P.liste||[]).slice().sort((a,b)=>b.n-a.n);
 const J=items_('jalon').filter(x=>x.fil==='06'||x.dev).sort((a,b)=>(a.ordre||99)-(b.ordre||99));
 const T=items_('tache').filter(x=>x.fil==='06').sort((a,b)=>DEVO.indexOf(a.dev)-DEVO.indexOf(b.dev));
 h+=`<section class="kgrid">${[['PR fusionnées',L.filter(p=>p.fusion).length],['Tests verts (dernier relevé)',P.tests||'—'],['Dernière fusion',P.derniere?dfr(P.derniere):'—'],['Branche principale',P.branche||'main']].map(([l,v])=>`<div class="kpi"><span class="kn sm">${esc(v)}</span><span class="kl">${l}</span></div>`).join('')}</section><p class="hint">${esc(P.note||'')}</p>`;
 h+=`<div class="s2"><section class="panel"><div class="ph"><h3>Jalons de l'implémentation</h3></div>${J.map(x=>suRow(x)).join('')}</section><section class="panel"><div class="ph"><h3>Tâches techniques [06]</h3></div>${T.map(x=>suRow(x)).join('')||'<p class="hint">Aucune.</p>'}</section></div>`;
 h+=`<section class="panel"><div class="ph"><h3>Pull requests</h3><span class="cnt">${L.length}</span></div><div class="scroll"><table class="stack"><thead><tr><th>PR</th><th>Sujet</th><th>Fusion</th></tr></thead><tbody>${L.map(p=>`<tr><td>${ext(REPO+'/pull/'+p.n,'#'+p.n)}</td><td>${esc(p.t)}</td><td>${p.fusion?dfr(p.fusion):'non fusionnée'}</td></tr>`).join('')}</tbody></table></div><p class="hint">Liste relevée sur GitHub le ${dfr(P.releve)}.</p></section>`;
 return h}
/* ---------- Historique et qualité ---------- */
function dupCandidates(){const by={},out=[];const key=s=>norm(s).replace(/\(.*?\)/g,'').replace(/[^a-z0-9]+/g,' ').trim();
 for(const i of items){const k=key(i.nom);(by[k]=by[k]||[]).push(i)}
 for(const [k,a] of Object.entries(by))if(a.length>1&&new Set(a.map(i=>i.cat)).size<a.length)out.push({k,a,why:'même nom dans la même catégorie'});
 const cats={};for(const i of items)(cats[i.cat]=cats[i.cat]||[]).push(i);
 for(const a of Object.values(cats)){const ks=a.map(i=>[key(i.nom),i]);for(const [k1,i1] of ks)for(const [k2,i2] of ks){if(i1.id<i2.id&&k1.length>=4&&k2.length>k1.length&&(k2.startsWith(k1+' ')||k2.startsWith(k1.slice(0,-1))&&Math.abs(k2.length-k1.length)<=3))out.push({k:k1,a:[i1,i2],why:'noms très proches dans la même catégorie'})}}
 return out}
function renderQualite(){
 const tabs=[['alertes','Alertes et contradictions'],['classement','Classement des données'],['doublons','Doublons possibles'],['hist','Historique'],['methode','Méthode de mise à jour'],['sauvegarde','Sauvegarde et persistance']];
 const qa=sf.qa||'alertes';
 let h=`<div class="page-h"><h2>Historique et qualité</h2><p>Ce qui a changé, ce qui est ancien, ce qui se contredit et ce qui attend une validation. Rien n'est supprimé : une information remplacée reste liée à celle qui la remplace.</p></div><div class="chips" role="tablist">${tabs.map(([k,n])=>`<button class="chip" data-sf="qa" data-v="${k}" aria-pressed="${qa===k}">${n}</button>`).join('')}</div>`;
 if(qa==='doublons'){const d=dupCandidates();return h+`<section class="panel"><div class="ph"><h3>Doublons possibles du catalogue</h3><span class="cnt">${d.length}</span></div><p class="pl">Détection automatique sur les noms. Rien n'est fusionné ni supprimé : à vérifier un par un.</p>${d.map(x=>`<div class="dup"><span class="hint">${esc(x.why)}</span>${x.a.map(i=>`<button class="mchip" data-open="${esc(i.id)}">${esc(i.nom)} <small>${esc((CAT[i.cat]||{n:i.cat}).n)}</small></button>`).join('')}</div>`).join('')||'<p class="hint">Aucun.</p>'}</section>`}
 if(qa==='methode')return h+methodeHTML();
 if(qa==='sauvegarde')return h+sauvegardeHTML();
 if(suState!=='ok')return h+emptySU();
 if(qa==='hist'){const jq=norm(sf.jq||'');const a=JR.filter(j=>!jq||norm([j.titre,j.avant,j.apres,j.source].join(' ')).includes(jq));return h+`<div class="tools"><input class="search" id="jq" type="search" placeholder="Chercher dans l'historique" value="${esc(sf.jq||'')}" aria-label="Recherche dans l'historique"></div><section class="panel"><div class="ph"><h3>Historique des modifications</h3><span class="cnt">${a.length}</span></div>${journalList(a)}</section>`}
 if(qa==='classement'){const all=items_();return h+`<section class="panel"><h3>Classement des informations du suivi</h3><div class="qgrid">${Object.keys(QUAL).map(k=>{const a=all.filter(x=>x.qualite===k);return `<div><div class="ph"><h4>${quaB(k)}</h4><span class="cnt">${a.length}</span></div>${a.map(x=>suRow(x)).join('')}</div>`}).join('')}</div></section>`}
 const A=items_('alerte').sort((a,b)=>(a.etat==='resolu')-(b.etat==='resolu')||(a.importance||3)-(b.importance||3));
 return h+`<section class="panel"><div class="ph"><h3>Alertes et contradictions</h3><span class="cnt">${A.filter(x=>x.etat!=='resolu').length} ouvertes</span></div>${A.map(x=>suRow(x,`${x.etat==='resolu'?'<span class="sq sq-verifie">Traitée</span>':quaB(x.qualite)}<span class="sf">${esc(ATYPE[x.a_type]||'')}</span>`)).join('')}</section>`}
const TRANSMIT=`Élément : <identifiant ou nom exact>
Changement obtenu : <ce qui a réellement changé>
Statut : <système (priorité / règle / avancement)> <avant> → <après>
Décision : <texte court> · niveau : Validé / D&D / Proposé / À décider
Source et date : <fil, document, PR ou message d'Alexandre> · <AAAA-MM-JJ>
Conséquences : <éléments touchés ou « aucune »>
Reste à valider : <contradiction ou validation attendue, ou « rien »>`;
function methodeHTML(){return `<section class="panel"><h3>Format de transmission depuis les fils</h3><p class="pl">À coller dans le fil principal seulement s'il y a un changement utile. 7 lignes, 10 au plus. Pas de résumé s'il n'y a rien à transmettre.</p><pre id="tx">${esc(TRANSMIT)}</pre><button class="btn" data-copyid="tx">Copier le format</button></section>
<section class="panel"><h3>Mettre à jour le suivi sans tout relire</h3><ol class="steps2">
<li><b>Une donnée, un document.</b> Chaque jalon, tâche, décision, question ou alerte est un document de la collection <code>suivi</code> avec un identifiant stable. La Synthèse, le Projet, les Règles et décisions, le Développement et la Qualité lisent tous ces mêmes documents : il n'y a pas de copie.</li>
<li><b>Modifier.</b> Dans l'app : ouvrir l'élément, « Modifier », enregistrer. Pour Claude : un seul <code>db_write</code> (merge) sur <code>suivi/&lt;id&gt;</code>, plus une entrée <code>journal/&lt;id&gt;</code>. Pas de republication de la page.</li>
<li><b>Historique.</b> Chaque modification ajoute une entrée courte dans <code>journal</code> : élément, avant, après, source, date.</li>
<li><b>Remplacer sans effacer.</b> Une décision remplacée garde son document, passe en « Remplacé par une autre version » et pointe vers la nouvelle (<code>remplace_par</code>) ; la nouvelle pointe vers l'ancienne (<code>remplace</code>).</li>
<li><b>Contradiction.</b> Créer une alerte de type contradiction avec les deux informations, leurs sources et leurs dates ; si aucune source ne remplace l'autre, qualité « À arbitrer ». Claude ne tranche pas.</li>
<li><b>Dépendances.</b> Le champ <code>deps</code> liste les identifiants dont l'élément dépend ; la fiche montre aussi ce qui en dépend.</li>
<li><b>Code de l'app.</b> Seulement pour changer l'interface : modifier le fichier concerné (<code>js/app.js</code>, <code>css/app.css</code>) par remplacement ciblé, sans relire les données (<code>data/*.json</code>). Les tris et fiches restent dans la base.</li>
<li><b>Règles.</b> Le document Règles du jeu fait foi. Le relevé <code>data/regles.json</code> se refait seulement quand le document change, avec sa révision et sa date.</li></ol></section>`}
function sauvegardeHTML(){return `<section class="panel"><h3>Où sont les données</h3><table class="stack"><thead><tr><th>Donnée</th><th>Stockage</th><th>Conservée</th></tr></thead><tbody>
<tr><td>Interface (code)</td><td>Fichiers de l'artifact : <code>index.html</code>, <code>css/app.css</code>, <code>js/app.js</code>. Chaque publication crée une version.</td><td>Oui, par version</td></tr>
<tr><td>Catalogue de départ, relevé des règles</td><td>Fichiers <code>data/catalogue.json</code>, <code>data/regles.json</code> (et l'ancienne copie <code>data/regles-copie-7dec.json</code>)</td><td>Oui, par version</td></tr>
<tr><td>Tri V1 / Patch / Écarté</td><td>Base de l'app, collection <code>tri</code></td><td>Oui, partagée entre appareils</td></tr>
<tr><td>Fiches de l'Atelier</td><td>Base de l'app, collection <code>fiches</code></td><td>Oui, partagée entre appareils</td></tr>
<tr><td>Suivi (jalons, tâches, décisions, questions, alertes) et historique</td><td>Base de l'app, collections <code>suivi</code> et <code>journal</code></td><td>Oui, partagée entre appareils</td></tr>
<tr><td>Filtres et affichage</td><td>Ce navigateur seulement (copie locale)</td><td>Sur cet appareil</td></tr></tbody></table>
<p class="hint">La base est commune à tous ceux qui peuvent ouvrir l'app (aujourd'hui toi seul). Publier une nouvelle version de la page ne touche pas la base ; revenir à une ancienne version ne restaure pas les données : il faut un export.</p></section>
<section class="panel"><h3>Exporter une sauvegarde complète</h3><p class="pl">Un fichier JSON avec le tri, les fiches, le suivi et l'historique, lus dans la base au moment de l'export.</p><p><button class="btn primary" id="exp"${db?'':' disabled'}>Exporter une sauvegarde</button> <button class="btn" id="expc"${db?'':' disabled'}>Copier la sauvegarde</button></p><p class="hint" id="exps">${db?'':'Base indisponible ici.'}</p></section>
<section class="panel"><h3>Avant une mise à jour risquée</h3><ol><li>Exporter une sauvegarde complète.</li><li>Noter la version de la page (elle reste dans l'historique des versions).</li><li>Ne jamais supprimer les documents <code>tri/_plan_v1b</code> et <code>fiches/_seed</code> : sans eux, l'app relancerait un tri ou des fiches automatiques.</li><li>Garder la capacité de base de données dans la déclaration de l'app.</li></ol></section>`}
async function exportAll(copy){const s=$('exps');if(!db){return}try{s.textContent='Lecture de la base…';const out={app:'Projet jeu vidéo',exporte_le:new Date().toISOString(),collections:{}};for(const c of ['tri','fiches','suivi','journal']){const snap=await db.collection(c).get();out.collections[c]=Object.fromEntries(snap.docs.map(d=>[d.id,d.data()]))}const n=Object.values(out.collections).reduce((a,c)=>a+Object.keys(c).length,0);const txt=JSON.stringify(out);
 if(copy){await navigator.clipboard.writeText(txt);s.textContent=`${n} documents copiés (${Math.round(txt.length/1024)} Ko).`;return}
 dl=dl||await claude.use('downloads');if(!dl){s.textContent='Téléchargement indisponible ici : utilise « Copier la sauvegarde ».';return}await dl.save({filename:`suivi-jeu-sauvegarde-${today()}.json`,data:txt});s.textContent=`Sauvegarde proposée : ${n} documents (${Math.round(txt.length/1024)} Ko).`}catch(e){s.textContent='Export interrompu : '+(e&&(e.message||e.code)||e)}}
/* ---------- Fiche d'un élément du suivi ---------- */
const deps_of=id=>items_().filter(x=>(x.deps||[]).includes(id));
function openSU(id,edit){const x=SU[id];if(!x)return;suCur=id;suEdit=!!edit;cur=null;const dr=$('drawer');
 const li=(l,v)=>v?`<dt>${l}</dt><dd>${v}</dd>`:'';
 const lk=i=>SU[i]?`<button class="lk" data-su="${esc(i)}">${esc(SU[i].titre)}</button>`:esc(i);
 let b=`<dl>${li('Type',esc(TYPEN[x.type]||x.type))}${li('Identifiant',`<code>${esc(id)}</code>`)}${li('Fil',x.fil&&FILS[x.fil]?ext(FILS[x.fil].th,FILS[x.fil].n):'')}${li('Priorité du contenu',priB(x.prio))}${li('Statut de la règle',regB(x.regle,x.provisoire))}${li('Avancement réel',devB(x.dev))}${li('Qualité',quaB(x.qualite))}${li('Importance',esc(IMP[x.importance]||''))}${li('Date de décision',x.date?dfr(x.date):'')}${li('Modifié le',x.maj?dfr(x.maj):'')}${li('Vérifié le',x.verif?dfr(x.verif):'')}${li('Source',x.source?(x.url?ext(x.url,x.source):esc(x.source)):'<span class="warn">Source inconnue</span>')}</dl>`;
 if(x.detail)b+=`<p class="dtx">${esc(x.detail)}</p>`;
 if(x.infos&&x.infos.length)b+=`<h3 class="sec">Informations en présence</h3>${x.infos.map((f,i)=>`<div class="info"><b>${String.fromCharCode(65+i)}.</b> ${esc(f.texte)}<small>${esc(f.source||'')}${f.date?' · '+dfr(f.date):''}</small></div>`).join('')}${x.resolution?`<p class="hint">${esc(x.resolution)}</p>`:''}`;
 if(x.preuves&&x.preuves.length)b+=`<h3 class="sec">Preuves</h3><ul>${x.preuves.map(p=>`<li>${ext(p.url,p.l)}</li>`).join('')}</ul>`;
 const dp=deps_of(id);if((x.deps||[]).length||dp.length)b+=`<h3 class="sec">Dépendances</h3>${(x.deps||[]).length?`<p>Dépend de : ${x.deps.map(lk).join(', ')}</p>`:''}${dp.length?`<p>Impacte : ${dp.map(d=>lk(d.id)).join(', ')}</p>`:''}`;
 if(x.remplace||x.remplace_par)b+=`<h3 class="sec">Versions</h3>${x.remplace?`<p>Remplace : ${lk(x.remplace)}</p>`:''}${x.remplace_par?`<p>Remplacé par : ${lk(x.remplace_par)}</p>`:''}`;
 if(x.lien)b+=`<p><a class="btn" href="#${esc(x.lien)}">Voir la rubrique détaillée</a></p>`;
 const hj=JR.filter(j=>j.ref===id);if(hj.length)b+=`<h3 class="sec">Historique</h3>${journalList(hj)}`;
 if(suEdit)b=editForm(id,x);
 dr.innerHTML=`<div class="dh"><div class="x"><span class="hint" style="color:inherit;opacity:.8">${esc(TYPEN[x.type]||'')}</span><span>${db&&!suEdit?'<button id="suedit">Modifier</button> ':''}<button id="close" aria-label="Fermer">✕</button></span></div><h2 id="dtitle">${esc(x.titre)}</h2>${x.resume?`<div class="alt">${esc(x.resume)}</div>`:''}</div><div class="db">${b}</div>`;
 document.body.classList.add('open');setTimeout(()=>{const f=dr.querySelector(suEdit?'#fe-titre':'#close');f&&f.focus()},50)}
const opt=(o,v,blank=true)=>(blank?'<option value="">—</option>':'')+Object.entries(o).map(([k,n])=>`<option value="${k}"${v===k?' selected':''}>${esc(n)}</option>`).join('');
function editForm(id,x){return `<form id="sufrm" data-id="${esc(id)}" class="sform">
<div class="fld wide"><label for="fe-titre">Titre</label><input id="fe-titre" name="titre" value="${esc(x.titre||'')}" required></div>
<div class="fld wide"><label for="fe-resume">Résumé (une ligne)</label><input id="fe-resume" name="resume" value="${esc(x.resume||'')}"></div>
<div class="fgrid"><div class="fld"><label>Avancement réel</label><select name="dev">${opt(DEV,x.dev)}</select></div>
<div class="fld"><label>Statut de la règle</label><select name="regle">${opt(REG,x.regle)}</select></div>
<div class="fld"><label>Priorité du contenu</label><select name="prio">${opt(TRI,x.prio)}</select></div>
<div class="fld"><label>Qualité</label><select name="qualite">${opt(QUAL,x.qualite)}</select></div>
<div class="fld"><label>Importance</label><select name="importance">${opt(IMP,String(x.importance||''))}</select></div>
<div class="fld"><label>Rang de priorité (1 à 3)</label><input name="rang" type="number" min="0" max="9" value="${esc(x.rang||'')}"></div>
<div class="fld"><label>Fil</label><select name="fil">${opt(Object.fromEntries(Object.entries(FILS).map(([k,f])=>[k,f.n])),x.fil)}</select></div>
<div class="fld"><label>Date de décision</label><input name="date" type="date" value="${esc(x.date||'')}"></div>
${x.type==='question'||x.type==='alerte'?`<div class="fld"><label>État</label><select name="etat">${opt(x.type==='alerte'?{ouvert:'Ouverte',resolu:'Traitée'}:{ouvert:'En attente',tranche:'Tranchée'},x.etat||'ouvert',false)}</select></div>`:''}</div>
<div class="fld wide"><label>Source</label><input name="source" value="${esc(x.source||'')}" placeholder="Fil, document, PR ou message d'Alexandre"></div>
<div class="fld wide"><label>Lien de la source (https)</label><input name="url" value="${esc(x.url||'')}"></div>
<div class="fld wide"><label>Dépend de (identifiants séparés par des virgules)</label><input name="deps" value="${esc((x.deps||[]).join(', '))}"></div>
<div class="fld wide"><label>Remplacé par (identifiant)</label><input name="remplace_par" value="${esc(x.remplace_par||'')}"></div>
<div class="fld wide"><label>Détail</label><textarea name="detail" rows="4">${esc(x.detail||'')}</textarea></div>
<label class="ckl"><input type="checkbox" name="verif_auj"> Sources vérifiées aujourd'hui</label>
<p class="fact2"><button class="btn primary" type="submit">Enregistrer</button> <button class="btn" type="button" id="sucancel">Annuler</button></p><p class="hint" id="sumsg">Seul cet élément est réécrit, avec une entrée dans l'historique.</p></form>`}
const FL={titre:'titre',resume:'résumé',dev:'avancement',regle:'statut de règle',prio:'priorité',qualite:'qualité',importance:'importance',rang:'rang',fil:'fil',date:'date',etat:'état',source:'source',url:'lien',deps:'dépendances',remplace_par:'remplacé par',detail:'détail'};
const VL=(k,v)=>k==='dev'?DEV[v]:k==='regle'?REG[v]:k==='prio'?TRI[v]:k==='qualite'?QUAL[v]:k==='importance'?IMP[v]:Array.isArray(v)?v.join(', '):v;
async function saveSU(f){const id=f.dataset.id,old=SU[id]||{},fd=new FormData(f),nx={};const msg=$('sumsg');
 for(const k of Object.keys(FL)){if(!fd.has(k))continue;let v=String(fd.get(k)).trim();if(k==='deps')v=v?v.split(/[,\s]+/).filter(Boolean):[];else if(k==='importance'||k==='rang')v=v?+v:'';if(k==='url'&&v&&!safeUrl(v)){msg.textContent='Le lien doit commencer par https://';return}nx[k]=v}
 const ch=Object.keys(nx).filter(k=>JSON.stringify(nx[k]??'')!==JSON.stringify(old[k]??''));
 if(fd.get('verif_auj'))nx.verif=today();
 if(!ch.length&&!nx.verif){suEdit=false;openSU(id);return}
 nx.maj=new Date().toISOString();
 try{msg.textContent='Enregistrement…';await db.collection('suivi').doc(id).set(Object.assign({},old,nx,{type:old.type||f.dataset.type}));
  if(nx.remplace_par&&nx.remplace_par!==old.remplace_par&&SU[nx.remplace_par])await db.collection('suivi').doc(nx.remplace_par).update({remplace:id});
  const jid='j'+Date.now().toString(36)+Math.random().toString(36).slice(2,5);
  const main=ch.filter(k=>['dev','regle','prio','qualite','etat'].includes(k));
  await db.collection('journal').doc(jid).set({t:nx.maj,ref:id,titre:(old.titre?'':'Création : ')+(nx.titre||old.titre)+(ch.length?' · '+ch.map(k=>FL[k]).join(', '):' · vérifié'),avant:main.map(k=>VL(k,old[k])||'—').join(' / '),apres:main.map(k=>VL(k,nx[k])||'—').join(' / '),source:nx.source||old.source||'',par:'app'});
  await db.collection('suivi').doc('_etat').set(Object.assign({},SU._etat||{},{maj:nx.maj}));
  suEdit=false;msg.textContent='Enregistré.'}catch(e){msg.textContent='Échec de l\'enregistrement ('+(e&&e.code||e)+').'}}
function newSU(type){const n=items_(type).length+1;const pre={tache:'T',decision:'D',question:'Q',alerte:'A',jalon:'J'}[type];let id;do{id=`${pre}-${today().slice(5).replace('-','')}-${Math.random().toString(36).slice(2,5)}`}while(SU[id]);SU[id]={type,titre:'',qualite:'nonverifie',etat:'ouvert',date:type==='decision'?today():'',_new:1};openSU(id,true);const f=$('sufrm');if(f)f.dataset.type=type}
function startSuiviSync(){suState='loading';const timer=setTimeout(()=>{if(suState==='loading'){suState='off';rerenderKeepFocus()}},10000);
 db.collection('suivi').onSnapshot(s=>{clearTimeout(timer);const n={};for(const d of s.docs)n[d.id]=d.data();for(const [k,v] of Object.entries(SU))if(v&&v._new&&!n[k])n[k]=v;SU=n;suState='ok';refreshSU()},e=>{clearTimeout(timer);suState='off';rerenderKeepFocus()});
 db.collection('journal').orderBy('t','desc').limit(300).onSnapshot(s=>{JR=s.docs.map(d=>Object.assign({id:d.id},d.data()));refreshSU()},()=>{})}
function refreshSU(){if(SUTABS.includes(st.tab)){const a=document.activeElement;if(!(a&&a.closest&&a.closest('#sufrm')))rerenderKeepFocus()}if(suCur&&!suEdit&&document.body.classList.contains('open'))openSU(suCur)}
const SUTABS=['synthese','projet','regles','dev','qualite'];
document.addEventListener('click',e=>{const t=e.target.closest('button,a');if(!t)return;
 if(t.dataset.su){e.preventDefault();openSU(t.dataset.su);return}
 if(t.id==='suedit'){openSU(suCur,true);return}
 if(t.id==='sucancel'){const x=SU[suCur];if(x&&x._new){delete SU[suCur];closeItem()}else openSU(suCur);return}
 if(t.id==='close'||t.closest('#close')){suCur=null;suEdit=false}
 if(t.dataset.newsu){newSU(t.dataset.newsu);return}
 if(t.dataset.sf){const k=t.dataset.sf;sf[k]=sf[k]===t.dataset.v&&k!=='qa'?'':t.dataset.v;rerenderKeepFocus();return}
 if(t.dataset.pf!=null){sf.dev=t.dataset.pf;sf.fil='';location.hash='projet';if(st.tab==='projet')render();return}
 if(t.dataset.gotab){sf.rs='';location.hash=t.dataset.gotab;return}
 if(t.dataset.qa){sf.qa=t.dataset.qa;if(st.tab==='qualite')render()}
 if(t.dataset.copyid){const el=$(t.dataset.copyid);if(el&&navigator.clipboard)navigator.clipboard.writeText(el.textContent).then(()=>{t.textContent='Copié'},()=>{t.textContent='Copie refusée'});return}
 if(t.id==='exp'){exportAll(false);return}if(t.id==='expc'){exportAll(true);return}});
document.addEventListener('submit',e=>{if(e.target.id==='sufrm'){e.preventDefault();saveSU(e.target)}});
document.addEventListener('input',e=>{const id=e.target.id;if(id==='sq'){sf.q=e.target.value;rerenderKeepFocus()}else if(id==='rq'){sf.rq=e.target.value;rerenderKeepFocus()}else if(id==='jq'){sf.jq=e.target.value;rerenderKeepFocus()}});
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&suCur&&document.body.classList.contains('open')){suCur=null;suEdit=false;closeItem()}});
$('scrim').addEventListener('click',()=>{suCur=null;suEdit=false});

/* ===== Coquille de la refonte : navigation à 7 rubriques ===== */
const CATTABS=['apercu',...CATS.map(c=>c.k)];
function header(){
 const c=counts(items),tot=items.length,t=st.tab,inCat=CATTABS.includes(t);
 if(t==='regles'){const r=rgCount(),n=r.valide+r.dnd+r.propose+r.adecider;$('gbar').innerHTML=[['valide','var(--v1)'],['dnd','var(--srd)'],['propose','var(--patch)'],['adecider','var(--wotc)']].map(([k,cl])=>`<i style="width:${n?r[k]/n*100:0}%;background:${cl}"></i>`).join('');$('glegend').innerHTML=Object.keys(REG).map(k=>`<span>${REG[k]} <b>${r[k]}</b></span>`).join('')+`<span>Relevé du ${dfr(R2.source.releve)}</span>`}
 else if(inCat||t==='fiches'){$('gbar').innerHTML=barHTML(c,tot);$('glegend').innerHTML=['v1','patch','ecarte'].map(k=>`<span><i class="dot" style="background:var(--${k})"></i>${TRI[k]} <b>${c[k]}</b></span>`).join('')+`<span>Non trié <b>${c.none}</b> sur ${tot}</span>`}
 else{const E=SU._etat||{};$('gbar').innerHTML='';$('glegend').innerHTML=suState==='ok'?`<span>Suivi mis à jour le <b>${dfr(E.maj)}</b></span><span>Sources vérifiées le <b>${dfr(E.verif)}</b></span>`:''}
 $('gbar').style.display=$('gbar').innerHTML?'':'none';
 const tabs=[{k:'synthese',n:'Synthèse'},{k:'projet',n:'Projet'},{k:'regles',n:'Règles et décisions'},{k:'apercu',n:'Catalogue',on:inCat},{k:'fiches',n:'Atelier'},{k:'dev',n:'Développement'},{k:'qualite',n:'Historique et qualité'}];
 $('nav').innerHTML=tabs.map(x=>`<a href="#${x.k}" ${(x.on||t===x.k)?'aria-current="page"':''}>${x.n}</a>`).join('');
}
function render(){
 header();const m=$('main'),t=st.tab;
 FSET=new Set(Object.values(F).map(f=>f.from));
 m.innerHTML=t==='synthese'?renderSynthese():t==='projet'?renderProjet2():t==='regles'?renderRegles2():t==='dev'?renderDev():t==='qualite'?renderQualite():edOpen()?(t==='fiches'?'':subnav())+renderFicheEditor():t==='fiches'?renderAtelier():subnav()+(t==='apercu'?renderOverview():renderCat(t));
 if(t==='projet')installBtn();
}
function route(){
 const h=location.hash.slice(1);
 const ok=[...SUTABS,'fiches',...CATTABS];
 const t=ok.includes(h)?h:'synthese';
 if(t!==st.tab){st.tab=t;st.sub='';st.biome='';st.lic='';st.t='*';st.q='';st.fiche='';window.scrollTo(0,0)}
 render();
}

window.addEventListener('hashchange',route);
document.addEventListener('click',e=>{const a=e.target.closest&&e.target.closest('[data-rg]');if(!a)return;e.preventDefault();const el=document.getElementById('rg-'+a.dataset.rg);if(el)el.scrollIntoView({behavior:'smooth',block:'start'})});
route();
setSave('Tri gardé dans ce navigateur. Connexion à la sauvegarde en ligne…');
(async()=>{
  try{db=window.claude&&await window.claude.use('db')}catch(e){db=null}
  if(!db){suState='off';setSave('Sauvegarde en ligne indisponible ici : le tri et les fiches restent gardés dans ce navigateur.');seedOnce(!!localStorage.getItem('fiches-seed'));render();return}
  startFichesSync();startSuiviSync();
  let first=true;
  const timer=setTimeout(()=>setSave('La sauvegarde en ligne ne répond pas encore. Le tri affiché vient de ce navigateur.'),10000);
  db.collection('tri').onSnapshot(snap=>{
    if(!snap.metadata.fromCache)clearTimeout(timer);
    const remote={};for(const d of snap.docs){const x=d.data();if(x&&TRI[x.v]&&byId[d.id])remote[d.id]=x.v}
    if(first&&snap.empty&&!snap.metadata.fromCache&&Object.keys(tri).length){
      first=false;const ids=Object.keys(tri);(async()=>{for(const id of ids){const v=tri[id];delete tri[id];await setTri(id,v)}})();return}
    first=false;tri=remote;saveLocal();if(!snap.metadata.fromCache)applyV1Plan(snap.docs.some(d=>d.id==='_plan_v1b'));
    setSave(snap.metadata.fromCache?'Tri chargé (copie locale, synchronisation en cours).':'Tri enregistré en ligne : il te suit sur tous tes appareils.');
    rerenderKeepFocus();if(cur)openItem(cur.id);
  },err=>{clearTimeout(timer);setSave('Sauvegarde en ligne coupée ('+err.code+'). Le tri reste gardé dans ce navigateur.')});
})();
}
