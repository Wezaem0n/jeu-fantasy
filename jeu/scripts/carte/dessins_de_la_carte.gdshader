shader_type canvas_item;
// Tous les arbres, rochers et montagnes en un seul dessin : INSTANCE_CUSTOM.xy donne la
// place du dessin dans l'atlas, .z sa clarté.

uniform float cote = 4.0;

varying float clarte;

void vertex() {
	UV = (UV + INSTANCE_CUSTOM.xy) / cote;
	clarte = INSTANCE_CUSTOM.z;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(c.rgb * clarte, c.a);
}
