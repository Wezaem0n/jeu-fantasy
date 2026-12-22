shader_type canvas_item;
// Le sol d'un combat : une texture continue sous toute la grille, et des bords
// irréguliers entre l'herbe, la terre et l'eau. « masque » a un pixel par case :
// rouge = eau, vert = eau profonde (avec rouge) ou hautes herbes (sans), bleu = terre
// nue, alpha = mur. « masque_ronces » : les broussailles.

uniform sampler2D sol : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D terre : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D eau : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D eau_profonde : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D hautes_herbes : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D ronces : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D masque : repeat_disable, filter_linear;
uniform sampler2D masque_ronces : repeat_disable, filter_linear;
uniform vec2 cases = vec2(30.0);
// Combien de cases couvre une répétition de la texture du sol.
uniform float cases_par_motif = 14.0;
// 1 dehors, 0 dans un donjon (sol dallé, bords droits).
uniform float nature = 1.0;

void fragment() {
	vec2 p = UV * cases;
	vec3 fin = texture(bruit, p / 6.0).rgb;
	vec3 large = texture(bruit, p / 27.0).rgb;
	vec3 c = texture(sol, p / cases_par_motif).rgb;
	c *= mix(1.0, 0.84 + 0.32 * large.r, 0.4 + 0.6 * nature);

	vec4 m = texture(masque, (p + (fin.rg - 0.5) * 1.1 * nature) / cases);
	float nu = smoothstep(0.3, 0.75, m.b + (fin.b - 0.5) * 0.5) * nature;
	c = mix(c, texture(terre, p / 14.0).rgb * (0.85 + 0.3 * large.g), nu * 0.85);

	// Hautes herbes : une nappe plus haute que le sol, qui porte une petite ombre.
	float touffe = m.g + (fin.b - 0.5) * 0.35;
	float touffe_ombre = texture(masque, (p - vec2(0.16, 0.22) + (fin.rg - 0.5) * 1.1) / cases).g + (fin.b - 0.5) * 0.35;
	c *= 1.0 - 0.4 * smoothstep(0.35, 0.6, touffe_ombre) * nature;
	vec3 herbes = texture(hautes_herbes, p / 9.0).rgb * (0.8 + 0.3 * large.g);
	c = mix(c, herbes, smoothstep(0.42, 0.52, touffe) * nature);

	float rive = smoothstep(0.16, 0.42, m.r);
	c = mix(c, texture(terre, p / 14.0).rgb * 0.62, rive * 0.9);
	float dans_l_eau = smoothstep(0.42, 0.5, m.r);
	vec3 onde = texture(eau, p / 14.0).rgb * (0.8 + 0.3 * large.b);
	onde = mix(onde, texture(eau_profonde, p / 14.0).rgb, smoothstep(0.25, 0.7, m.g));
	onde += 0.16 * (1.0 - smoothstep(0.5, 0.6, m.r));
	c = mix(c, onde, dans_l_eau);

	// Broussailles : un fourré plus haut que l'herbe, au bord sombre et avec son ombre.
	vec2 bord_flou = (fin.br - 0.5) * 0.9;
	float r_ombre = texture(masque_ronces, (p - vec2(0.17, 0.24) + bord_flou) / cases).r + (fin.g - 0.5) * 0.3;
	c *= 1.0 - 0.5 * smoothstep(0.35, 0.6, r_ombre) * nature;
	float r = texture(masque_ronces, (p + bord_flou) / cases).r + (fin.g - 0.5) * 0.3;
	vec3 fourre = texture(ronces, p / 11.0).rgb * (0.95 + 0.4 * large.b) * mix(0.55, 1.15, smoothstep(0.44, 0.62, r));
	c = mix(c, fourre, smoothstep(0.42, 0.48, r) * nature);

	// Les murs : dessus sombre, arête claire, ombre portée vers le bas à droite.
	float ombre = texture(masque, (p - vec2(0.28, 0.36)) / cases).a;
	c *= 1.0 - 0.6 * smoothstep(0.2, 0.75, ombre);
	float mur = texture(masque, p / cases).a;
	vec3 dessus = texture(roche, p / 14.0).rgb * 0.5;
	dessus = mix(dessus * 2.1, dessus, smoothstep(0.56, 0.72, mur));
	c = mix(c, vec3(0.06, 0.05, 0.05), smoothstep(0.42, 0.47, mur));
	c = mix(c, dessus, smoothstep(0.51, 0.56, mur));
	COLOR = vec4(c, 1.0);
}
