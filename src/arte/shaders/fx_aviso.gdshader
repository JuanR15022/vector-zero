// Halo de energía (aviso de ataque y destello de aparición): esfera aditiva con el brillo en el borde (fresnel) y el
// centro casi transparente, para que no se lea como una bola plana.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.55, 0.12, 0.5);
uniform float energia = 2.2;

void fragment() {
	float borde = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float brillo = pow(borde, 2.4) + 0.05;
	ALBEDO = color.rgb * energia * color.a * brillo;
}
