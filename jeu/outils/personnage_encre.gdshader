shader_type spatial;
render_mode unshaded, cull_back;
// Donne aux modèles 3D l'air des images peintes du jeu : couleurs rabattues, lumière chaude
// d'en haut à gauche en trois tons, ombres froides, touches de pinceau.

uniform sampler2D couleurs : source_color, filter_linear;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
// Vers la lumière, dans le repère de la caméra (toujours en haut à gauche à l'écran).
uniform vec3 lumiere = vec3(-0.55, 0.68, 0.48);
uniform float saturation = 0.72;
uniform float hauteur = 2.4;

varying vec3 lieu;
varying vec3 normale_vue;

void vertex() {
	lieu = VERTEX;
	normale_vue = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = texture(couleurs, UV).rgb;
	float gris = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(gris), c, saturation);
	float touche = texture(bruit, lieu.xy * 0.55 + lieu.z * 0.31).r - 0.5;
	float fine = texture(bruit, lieu.zy * 1.7 + lieu.x * 0.6).r - 0.5;
	float l = dot(normalize(NORMAL), normalize(lumiere)) + touche * 0.55 + fine * 0.2;
	vec3 ombre = c * vec3(0.36, 0.35, 0.46);
	vec3 moyen = c * vec3(0.78, 0.74, 0.72);
	vec3 clair = c * vec3(1.16, 1.09, 0.95) + 0.02;
	vec3 t = mix(ombre, moyen, smoothstep(-0.22, 0.12, l));
	t = mix(t, clair, smoothstep(0.42, 0.72, l));
	t += vec3(0.2, 0.18, 0.13) * smoothstep(0.93, 1.1, l) * gris;
	ALBEDO = t * (1.0 + fine * 0.22);
}
