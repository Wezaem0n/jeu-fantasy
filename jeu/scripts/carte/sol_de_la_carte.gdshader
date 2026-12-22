shader_type canvas_item;
// Le sol de la carte du monde, peint en un seul dessin : chaque pixel cherche son
// hexagone, lit son terrain dans « terrains » (un pixel par case) et se fond avec
// l'hexagone voisin près du bord.

uniform sampler2DArray sols : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D terrains : repeat_disable, filter_nearest;
// Le brouillard (brouillard.gdshader) : une case inconnue entourée d'inconnues reste cachée.
uniform sampler2D etats : repeat_disable, filter_linear;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
// Teinte de chaque terrain, et la texture de sol qu'il utilise.
uniform vec3 teintes[24];
uniform int couches[24];
uniform vec2 origine;
uniform vec2 etendue;
uniform ivec2 premiere_case;
uniform ivec2 nombre_de_cases;
uniform float taille = 36.0;

const float R3 = 1.7320508;

// Case en coordonnées décalées (GrilleHex) sous un point.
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

int terrain(ivec2 c) {
	ivec2 i = c - premiere_case;
	if (i.x < 0 || i.y < 0 || i.x >= nombre_de_cases.x || i.y >= nombre_de_cases.y) {
		return 0;
	}
	return int(texelFetch(terrains, i, 0).r * 255.0 + 0.5);
}

void fragment() {
	vec2 p = origine + UV * etendue;
	// Filtre linéaire : nul seulement loin de toute case connue. On s'arrête là, sans rien peindre.
	vec2 e = (vec2(p.x / (R3 * taille), p.y / (1.5 * taille)) - vec2(premiere_case) + vec2(0.25, 0.5)) / vec2(nombre_de_cases);
	vec2 pas = 1.2 / vec2(nombre_de_cases);
	if (textureLod(etats, e, 0.0).r + textureLod(etats, e + pas, 0.0).r + textureLod(etats, e - pas, 0.0).r
			+ textureLod(etats, e + vec2(pas.x, -pas.y), 0.0).r + textureLod(etats, e + vec2(-pas.x, pas.y), 0.0).r <= 0.0) {
		discard;
	}
	vec3 fin = texture(bruit, p / 260.0).rgb;
	vec3 large = texture(bruit, p / 1900.0).rgb;
	vec2 q = p + (fin.rg - 0.5) * taille * 0.85;
	ivec2 c = case_sous(q);
	vec2 local = q - centre(c);
	// Le côté le plus proche : le voisin est dans cette direction.
	float angle = round(atan(local.y, local.x) / (PI / 3.0)) * (PI / 3.0);
	vec2 sens = vec2(cos(angle), sin(angle));
	float bord = taille * R3 / 2.0 - dot(sens, local);
	int ici = terrain(c);
	int voisin = terrain(case_sous(centre(c) + sens * taille * R3));
	if (voisin == 0) {
		voisin = ici;
	}
	vec2 uv = p / 430.0;
	vec3 a = texture(sols, vec3(uv, float(couches[ici]))).rgb * teintes[ici];
	vec3 b = texture(sols, vec3(uv, float(couches[voisin]))).rgb * teintes[voisin];
	vec3 couleur = mix(a, b, 0.5 * (1.0 - smoothstep(0.0, taille * 0.2, bord)));
	couleur *= 0.82 + 0.36 * large.r;

	// Le quadrillage, discret et droit, sans la déformation du terrain.
	ivec2 vraie = case_sous(p);
	vec2 l2 = abs(p - centre(vraie));
	float trait = taille * R3 / 2.0 - max(l2.x, l2.x * 0.5 + l2.y * R3 / 2.0);
	float pixel = fwidth(p.x);
	couleur *= 1.0 - 0.2 * (1.0 - smoothstep(0.4, 0.4 + 1.4 * pixel, trait));
	COLOR = vec4(couleur, ici == 0 ? 0.0 : 1.0);
}
