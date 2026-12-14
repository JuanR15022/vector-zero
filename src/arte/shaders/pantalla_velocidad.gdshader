shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float intensidad : hint_range(0.0, 1.0) = 0.0;
uniform float aberracion : hint_range(0.0, 0.02) = 0.004;
uniform vec3 tinte : source_color = vec3(0.0, 0.9, 1.0);

void fragment() {
	vec2 dir = UV - vec2(0.5);
	float dist = length(dir);
	float peso = smoothstep(0.18, 0.72, dist) * intensidad;
	if (peso <= 0.0005) {
		COLOR = texture(screen_texture, UV);
	} else {
		vec2 paso = dir * (0.022 * peso);
		vec3 acum = vec3(0.0);
		for (int i = 0; i < 5; i++) {
			float f = float(i) / 4.0;
			vec2 uv_m = clamp(UV - paso * f, vec2(0.001), vec2(0.999));
			acum += texture(screen_texture, uv_m).rgb;
		}
		acum *= 0.2;
		vec2 dir_n = dist > 0.0001 ? dir / dist : vec2(0.0);
		float sep = aberracion * peso;
		float canal_r = texture(screen_texture, clamp(UV + dir_n * sep, vec2(0.001), vec2(0.999))).r;
		float canal_b = texture(screen_texture, clamp(UV - dir_n * sep, vec2(0.001), vec2(0.999))).b;
		vec3 resultado = mix(acum, vec3(canal_r, acum.g, canal_b), 0.45);
		resultado += tinte * (peso * 0.08);
		COLOR = vec4(resultado, 1.0);
	}
}
