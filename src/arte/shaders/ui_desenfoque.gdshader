// Velo de pausa / resultados (fase 13): desenfoque de la escena (muestras en disco sobre el mipmap de la pantalla),
// oscurecido con tinte azul noche, viñeta y líneas de escaneo muy suaves. `fuerza` anima la entrada (0 → 1).
// Solo con pantalla; en headless el nodo no se crea.
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float fuerza : hint_range(0.0, 1.0) = 1.0;
uniform float radio = 7.0;
uniform float oscuro : hint_range(0.0, 1.0) = 0.55;
uniform vec4 tinte : source_color = vec4(0.02, 0.05, 0.11, 1.0);

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * radio * fuerza;
	float lod = 2.2 * fuerza;
	vec3 c = textureLod(pantalla, SCREEN_UV, lod).rgb * 0.2;
	// 12 muestras en dos anillos.
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0471976;
		vec2 d = vec2(cos(a), sin(a));
		c += textureLod(pantalla, SCREEN_UV + d * px, lod).rgb * 0.08;
		c += textureLod(pantalla, SCREEN_UV + vec2(-d.y, d.x) * px * 2.2, lod).rgb * 0.0533;
	}
	vec3 escena = textureLod(pantalla, SCREEN_UV, 0.0).rgb;
	c = mix(escena, c, fuerza);
	float v = smoothstep(1.2, 0.3, length((UV - 0.5) * vec2(1.3, 1.0)));
	c = mix(c, tinte.rgb, oscuro * fuerza);
	c *= mix(1.0, mix(0.5, 1.0, v), fuerza);
	c *= 1.0 - 0.035 * fuerza * (0.5 + 0.5 * sin(FRAGCOORD.y * 2.094));
	COLOR = vec4(c, 1.0);
}
