shader_type spatial;
render_mode unshaded, cull_front;
// Le trait d'encre autour des formes : la même maille, gonflée, vue par l'envers.

uniform float epaisseur = 0.018;
uniform vec3 encre : source_color = vec3(0.11, 0.075, 0.06);

void vertex() {
	VERTEX += normalize(NORMAL) * epaisseur;
}

void fragment() {
	ALBEDO = encre;
}
