shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform float fuerza = 0.45;

void fragment() {
	float centro = smoothstep(0.13, 0.93, max(dot(normalize(NORMAL), VIEW), 0.0));
	vec2 ondas = vec2(sin(UV.y * 42.0 - TIME * 18.0 + sin(UV.x * 21.0)),
	                  cos(UV.x * 34.0 + TIME * 13.0 + sin(UV.y * 28.0)));
	vec2 uv_calor = clamp(SCREEN_UV + ondas * centro * fuerza * vec2(0.006, 0.004), vec2(0.001), vec2(0.999));
	ALBEDO = texture(pantalla, uv_calor).rgb;
	ALPHA = centro * fuerza;
}
