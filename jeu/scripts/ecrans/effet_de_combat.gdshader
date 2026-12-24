shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Une nuée de grains : la place de chacun ne dépend que de son numéro et de « part »
// (0 au début, 1 à la fin). Le processeur n'a donc rien à calculer. Distances en cases.

const int TAILLADE = 0;
const int GRIFFES = 1;
const int VOL = 2;
const int IMPACT = 3;
const int CHARGE = 4;
const int AURA = 5;
const int DISPARITION = 6;

uniform int geste = 0;
uniform float part = 0.0;
uniform float nombre = 100.0;
// Du point de départ au point d'arrivée (le vol) ; sinon, le sens du coup.
uniform vec2 vers = vec2(1.0, 0.0);
uniform float taille = 1.0;
uniform vec4 clair : source_color = vec4(1.0);
uniform vec4 vif : source_color = vec4(1.0, 0.5, 0.1, 1.0);
// Ce que font les grains une fois lâchés : > 0 ils retombent, < 0 ils montent.
uniform float poids = 0.0;
// 1 = grain rond, plus = éclat allongé dans le sens de sa course.
uniform float allonge = 1.0;
// L'éclair saute en ligne brisée.
uniform float brise = 0.0;
// Pour la disparition : le portrait du pion et la couleur de son bord.
uniform sampler2D portrait : filter_linear;
uniform vec4 bord : source_color = vec4(0.7, 0.2, 0.15, 1.0);
uniform vec4 fond : source_color = vec4(0.4, 0.1, 0.08, 1.0);

varying flat vec4 teinte;
varying flat float opacite;
varying flat float carre;
varying vec2 grain;
varying vec2 morceau;

float tirage(float n, float cle) {
	uint h = uint(n) * 747796405u + uint(cle) * 2891336453u;
	h = ((h >> ((h >> 28u) + 4u)) ^ h) * 277803737u;
	return float((h >> 22u) ^ (h & 1023u)) / 1024.0;
}

vec2 vers_angle(float a) {
	return vec2(cos(a), sin(a));
}

void vertex() {
	float n = float(INSTANCE_ID) + 1.0;
	float a = tirage(n, 1.0);
	float b = tirage(n, 2.0);
	float c = tirage(n, 3.0);
	float d = tirage(n, 4.0);
	vec2 place = vec2(0.0);
	vec2 course = vec2(1.0, 0.0);
	float cote = 0.09;
	float etire = allonge;
	float age = 0.0;
	carre = 0.0;
	morceau = vec2(0.0);
	float sens = atan(vers.y, vers.x);

	if (geste == TAILLADE) {
		// La lame balaie un arc devant le personnage ; les grains naissent sur son passage.
		float passage = a * 0.42;
		age = (part - passage) / (0.28 + 0.3 * b);
		float angle = sens - 1.75 + 2.9 * a;
		float rayon = taille * (1.12 - 0.62 * c * c * (0.35 + 0.65 * a));
		course = vers_angle(angle + 1.5708);
		place = vers_angle(angle) * (rayon + 0.22 * age * d) + course * 0.35 * age * b;
		place.y = place.y * 0.72 + poids * 0.25 * age * age;
		etire = 4.0 - 2.0 * clamp(age, 0.0, 1.0);
		cote = 0.05;
	} else if (geste == GRIFFES) {
		float griffe = floor(d * 3.0) - 1.0;
		float passage = a * 0.35;
		age = (part - passage) / (0.3 + 0.3 * b);
		course = normalize(vec2(vers.x < 0.0 ? 0.62 : -0.62, 1.0));
		vec2 cote_griffe = vec2(-course.y, course.x);
		float courbe = 0.12 * sin(a * 3.1416);
		place = (course * (a - 0.5) * 1.15 + cote_griffe * (griffe * 0.27 + courbe + (c - 0.5) * 0.05 + (c - 0.5) * 0.25 * age)) * taille;
		etire = 3.0;
		cote = 0.045;
	} else if (geste == VOL) {
		vec2 cote_vol = normalize(vec2(-vers.y, vers.x) + vec2(0.0001));
		float tete = step(0.7, d);
		float passage = mix(a * 0.62, 0.0, tete);
		age = mix((part - passage) / 0.38, part > 0.62 ? 2.0 : 0.02 + 0.5 * b, tete);
		float ou = mix(a, clamp(part / 0.62, 0.0, 1.0), tete);
		float ecart = mix((b - 0.5) * 0.16 + sin(a * 22.0) * 0.1, 0.0, tete);
		float cran = floor(ou * 9.0);
		float zig = (tirage(cran + 1.0, 9.0) - 0.5) * 0.75;
		float zag = (tirage(cran + 2.0, 9.0) - 0.5) * 0.75;
		ecart = mix(ecart, mix(zig, zag, fract(ou * 9.0)) * sin(ou * 3.1416) + (b - 0.5) * 0.06, brise * (1.0 - tete));
		place = vers * ou + cote_vol * ecart;
		place += tete * vers_angle(c * 6.2832) * 0.24 * tirage(n, 5.0);
		place.y += (1.0 - tete) * age * age * (poids * 0.35);
		place += (1.0 - tete) * (vec2(b, c) - 0.5) * 0.4 * age;
		course = normalize(vers + vec2(0.0001));
		cote = mix(0.075, 0.095, tete);
	} else if (geste == IMPACT) {
		age = part / (0.45 + 0.55 * b);
		float angle = c * 6.2832;
		float elan = 1.0 - pow(1.0 - clamp(age, 0.0, 1.0), 2.5);
		course = vers_angle(angle);
		float loin = taille * (0.25 + 0.75 * d);
		angle += brise * (step(0.5, fract(elan * 3.0)) - 0.5) * 0.7;
		place = vers_angle(angle) * loin * elan + normalize(vers + vec2(0.0001)) * 0.2 * elan;
		place.y = place.y * 0.85 + poids * 0.6 * age * age;
		cote = 0.07;
	} else if (geste == CHARGE) {
		float passage = a * 0.5;
		age = (part - passage) / 0.5;
		float angle = b * 6.2832 + 2.2 * age;
		float reste = 1.0 - clamp(age, 0.0, 1.0);
		place = vers_angle(angle) * (0.75 * taille * reste * reste) * (0.5 + 0.5 * c);
		course = vers_angle(angle);
		cote = 0.05;
	} else if (geste == AURA) {
		float passage = a * 0.5;
		age = (part - passage) / 0.5;
		float angle = b * 6.2832 + 5.0 * age;
		place = vec2(cos(angle) * 0.42 * taille * (0.75 + 0.35 * d), sin(angle) * 0.17 * taille + 0.32 - 1.25 * taille * age * (0.6 + 0.4 * c));
		course = vec2(0.0, 1.0);
		cote = 0.055;
	} else {
		// Le pion découpé en petits carrés ; le vent les emporte dans le sens du coup.
		float cotes = floor(sqrt(nombre) + 0.5);
		vec2 cellule = vec2(mod(n - 1.0, cotes), floor((n - 1.0) / cotes));
		vec2 coin = (cellule + 0.5) / cotes;
		vec2 depuis = coin - 0.5;
		float depart = 0.32 * clamp(0.5 - dot(depuis, normalize(vers)), 0.0, 1.0) + 0.14 * a;
		age = clamp((part - depart) / (0.4 + 0.14 * b), 0.0, 1.0);
		float loin = pow(age, 1.4);
		place = depuis * taille;
		place += normalize(vers + vec2(0.0001)) * loin * (0.4 + 1.7 * c) * taille;
		place.y -= loin * (0.2 + 1.0 * d) * taille;
		place += vec2(sin(age * 7.0 + a * 6.2832), cos(age * 6.0 + b * 6.2832)) * 0.13 * age * taille;
		cote = taille / cotes * mix(1.04, 0.6, age);
		etire = 1.0;
		carre = 1.0;
		course = vec2(1.0, 0.0);
		float rayon = length(depuis);
		morceau = coin + VERTEX / cotes;
		teinte = vec4(vif.rgb, smoothstep(0.15, 0.8, age));
		opacite = step(rayon, 0.52) * (1.0 - smoothstep(0.7, 1.0, age));
	}
	if (geste != DISPARITION) {
		float vie = clamp(age, 0.0, 1.0);
		float ne = step(0.0, age) * step(age, 1.0);
		opacite = ne * (1.0 - vie * vie);
		// Les grains commencent clairs puis prennent la couleur de la magie.
		teinte = vec4(mix(clair.rgb, vif.rgb, clamp(vie * 1.7 + 0.7 * tirage(n, 6.0) - 0.15, 0.0, 1.0)), 0.4 * (1.0 - vie));
		cote *= (0.45 + 1.1 * b * b) * (1.0 - 0.45 * vie);
	}
	grain = VERTEX * 2.0;
	vec2 coin_du_grain = VERTEX * cote * step(0.004, opacite);
	VERTEX = place + course * coin_du_grain.x * etire + vec2(-course.y, course.x) * coin_du_grain.y;
}

void fragment() {
	float r = length(grain);
	if (carre > 0.5) {
		// Chaque grain emporte son morceau du portrait, puis prend la couleur du coup.
		vec4 image = textureLod(portrait, morceau, 1.0);
		vec3 dessin = mix(fond.rgb, image.rgb, image.a);
		float rayon = length(morceau - 0.5);
		dessin = mix(dessin, bord.rgb, smoothstep(0.445, 0.46, rayon));
		float a = opacite * step(rayon, 0.49);
		COLOR = vec4(mix(dessin, teinte.rgb, teinte.a) * a, a);
	} else {
		float a = (1.0 - smoothstep(0.55, 1.0, r)) * opacite;
		// teinte.a = part de lumière ajoutée au sol plutôt que peinte dessus.
		COLOR = vec4(teinte.rgb * a, a * (1.0 - teinte.a));
	}
}
