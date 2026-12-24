shader_type spatial;
render_mode cull_disabled;
// Les arbres (feuillage et écorce). Quand un arbre passe entre la caméra et le héros, il
// devient presque transparent autour de lui (motif de points très fin), pour qu'on voie
// toujours l'action. L'arbre ne bouge pas, et son ombre au sol reste entière.

uniform sampler2D image : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 teinte : source_color = vec4(1.0);
// En dessous de cette opacité, l'image est trouée (le contour des feuilles). 0 = jamais.
uniform float decoupe = 0.0;
// La place du héros, donnée à chaque image par foret.gd.
uniform vec3 heros = vec3(0.0, -1000.0, 0.0);
// La taille de l'ouverture autour du héros (en mètres) : bien dégagée jusqu'à
// « rayon_net », puis l'arbre réapparaît doucement jusqu'à « rayon_fondu ».
uniform float rayon_net = 3.5;
uniform float rayon_fondu = 8.0;
// Ce qui reste de l'arbre au milieu de l'ouverture (0 = invisible, 1 = opaque).
uniform float reste = 0.12;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

void fragment() {
	vec4 couleur = texture(image, UV) * teinte;
	if (couleur.a < decoupe) {
		discard;
	}
	if (!IN_SHADOW_PASS) {
		vec3 h = (VIEW_MATRIX * vec4(heros, 1.0)).xyz;
		// Seulement ce qui est plus près de la caméra que le héros.
		float devant = smoothstep(0.8, 2.5, VERTEX.z - h.z);
		if (devant > 0.0 && h.z < 0.0) {
			// L'écart avec le héros tel qu'on le voit à l'écran, ramené en mètres.
			float ecart = length(VERTEX.xy / -VERTEX.z - h.xy / -h.z) * -h.z;
			float visible = mix(reste, 1.0, smoothstep(rayon_net, rayon_fondu, ecart));
			if (mix(1.0, visible, devant) < bayer4(FRAGCOORD.xy) + 0.03) {
				discard;
			}
		}
	}
	ALBEDO = couleur.rgb;
	NORMAL_MAP = texture(relief, UV).rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;
}
