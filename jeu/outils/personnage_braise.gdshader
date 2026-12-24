shader_type spatial;
render_mode unshaded, cull_disabled;
// Look « Braise » : armures sombres, lumière qui sort des fissures, tissu dont l'ourlet brûle.
// COLOR.a dit la matière (modeles_3d/braise/sculpter.py) : 0 tissu, 0,25 tissu qui brûle,
// 0,5 métal, 1 lumière. UV = part de plein autour du point, de près et de loin.

// 1 : ne montre que ce qui éclaire (pour le halo, ajouté par finir.py).
uniform float seul = 0.0;
// La magie du héros, du plus sombre au plus clair.
uniform vec3 feu_sombre = vec3(0.95, 0.2, 0.03);
uniform vec3 feu_clair = vec3(1.0, 0.72, 0.25);
// Hauteur du bas du tissu, dans la pose de départ.
uniform float ourlet_bas = 0.62;
varying vec3 lieu;
float h31(vec3 p){ return fract(sin(dot(p, vec3(12.99,78.23,37.72)))*43758.5453); }
float bruit(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ lieu=VERTEX; }
void fragment(){
 float genre=COLOR.a; vec3 c=COLOR.rgb; vec3 n=normalize(NORMAL);
 float occ=UV.x, large=UV.y; float toile=step(genre,0.375);
 float b=bruit(lieu*9.0)-0.5;
 float l=dot(n,normalize(vec3(-0.55,0.68,0.48)))+b*0.35;
 vec3 t=mix(c*vec3(0.45,0.42,0.55),c*vec3(1.15,1.1,1.15),smoothstep(-0.2,0.2,l));
 t=mix(t,c*vec3(2.1,2.05,2.1)+0.04,smoothstep(0.45,0.8,l));
 t+=vec3(0.5,0.52,0.6)*smoothstep(0.42,0.32,occ)*(1.0-toile)*smoothstep(-0.2,0.5,l)*0.8;
 // Lumière de braise par en dessous et sur le contour droit.
 float bord=pow(1.0-clamp(n.z,0.0,1.0),2.2);
 float chaud=bord*smoothstep(-0.1,0.7,dot(n,normalize(vec3(0.75,-0.35,0.2))));
 float brule=toile*step(0.125,genre);
 float ourlet=brule*smoothstep(ourlet_bas+0.36,ourlet_bas+0.02,lieu.y+b*0.35);
 float eclat=smoothstep(0.55,0.95,ourlet);
 vec3 feu=mix(feu_sombre,feu_clair,smoothstep(0.4,1.0,eclat+b*0.8));
 t+=mix(feu_sombre,feu_clair,0.35)*chaud*0.75;
 t*=mix(1.0,0.5,smoothstep(0.55,0.8,large*0.6+occ*0.4));
 float lum=step(0.75,genre);
 vec3 coeur=mix(mix(feu_sombre,feu_clair,0.35),feu_clair*0.8+0.2,clamp(n.z*0.9+b,0.0,1.0));
 t=mix(mix(t,vec3(0.0),seul),feu,eclat*0.9);
 ALBEDO=mix(t,coeur,lum);
}
