// Viñeta radial de daño y destello corto de pantalla (HUD). Solo tiñe esquinas y bordes; el centro queda limpio.
shader_type canvas_item;

uniform float intensidad : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_vineta : source_color = vec4(0.78, 0.02, 0.05, 1.0);
uniform vec4 destello : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float aspecto = 1.7778;

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	// Distancia elíptica normalizada: 0 en el centro, ~1 en las esquinas.
	c.x *= mix(1.0, aspecto, 0.35);
	float d = length(c) / length(vec2(mix(1.0, aspecto, 0.35), 1.0));
	float borde = smoothstep(0.5 - 0.1 * intensidad, 1.05, d);
	float va = borde * borde * intensidad * 0.8;
	// El destello pesa más en los bordes y apenas un 25 % en el centro: no lava la imagen.
	float fa = destello.a * (0.15 + 0.85 * smoothstep(0.1, 1.0, d));
	float a = va + fa * (1.0 - va);
	vec3 col = a > 0.0001 ? (color_vineta.rgb * va + destello.rgb * fa * (1.0 - va)) / a : vec3(0.0);
	COLOR = vec4(col, a);
}
