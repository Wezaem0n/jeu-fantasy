shader_type canvas_item;
// Le brouillard de la carte, peint en un seul dessin. « etats » a un pixel par case :
// 0 inconnue, 0,5 connue, 1 visible. Les bords ondulent comme une nappe de brume, mais
// le milieu d'une case garde toujours son état.

uniform sampler2D etats : repeat_disable, filter_nearest;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec2 origine;
uniform vec2 etendue;
uniform ivec2 premiere_case;
uniform ivec2 nombre_de_cases;
uniform float taille = 36.0;

const float R3 = 1.7320508;

ivec2 case_sous(vec2 p) {
	float q = (R3 / 3.0 * p.x - p.y / 3.0) / taille;
	float r = (2.0 / 3.0 * p.y) / taille;
	float s = -q - r;
	float rq = round(q);
	float rr = round(r);
	float rs = round(s);
	float dq = abs(rq - q);
	float dr = abs(rr - r);
	float ds = abs(rs - s);
	if (dq > dr && dq > ds) {
		rq = -rr - rs;
	} else if (dr > ds) {
		rr = -rq - rs;
	}
	int l = int(rr);
	return ivec2(int(rq) + (l - (l & 1)) / 2, l);
}

vec2 centre(ivec2 c) {
	return vec2(R3 * taille * (float(c.x) + 0.5 * float(c.y & 1)), 1.5 * taille * float(c.y));
}

float etat(ivec2 c) {
	ivec2 i = c - premiere_case;
	if (i.x < 0 || i.y < 0 || i.x >= nombre_de_cases.x || i.y >= nombre_de_cases.y) {
		return 0.0;
	}
	return texelFetch(etats, i, 0).r;
}

void fragment() {
	vec2 p = origine + UV * etendue;
	vec3 fin = texture(bruit, p / 330.0).rgb;
	vec3 large = texture(bruit, p / 1300.0).rgb;
	vec2 q = p + (fin.rg - 0.5) * taille * 0.9;
	ivec2 c = case_sous(q);
	vec2 local = q - centre(c);
	float angle = round(atan(local.y, local.x) / (PI / 3.0)) * (PI / 3.0);
	vec2 sens = vec2(cos(angle), sin(angle));
	float bord = taille * R3 / 2.0 - dot(sens, local);
	float ici = etat(c);
	float voisin = etat(case_sous(centre(c) + sens * taille * R3));
	float e = mix(ici, voisin, 0.5 * (1.0 - smoothstep(0.0, taille * 0.42, bord)));
	float connu = smoothstep(0.02, 0.46, e);
	float visible = smoothstep(0.5, 1.0, e);
	// Inconnu : une brume bleu nuit. Connu mais hors de vue : un voile gris.
	vec3 brume = mix(vec3(0.055, 0.065, 0.1), vec3(0.17, 0.19, 0.26), large.g * 0.65 + fin.b * 0.35);
	vec3 voile = vec3(0.07, 0.08, 0.13);
	COLOR = vec4(mix(brume, voile, connu), mix(1.0, 0.5 * (1.0 - visible), connu));
}
