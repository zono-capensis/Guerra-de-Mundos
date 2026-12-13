shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back;

uniform sampler2D textura_niebla : filter_linear, repeat_disable;
uniform float opacidad_no_explorado : hint_range(0.0, 1.0) = 0.96;
uniform float opacidad_penumbra : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	float valor = texture(textura_niebla, UV).r;
	float alpha = 0.0;
	if (valor < 0.5) {
		alpha = mix(opacidad_no_explorado, opacidad_penumbra, valor * 2.0);
	} else {
		alpha = mix(opacidad_penumbra, 0.0, (valor - 0.5) * 2.0);
	}
	ALBEDO = vec3(0.02, 0.03, 0.05);
	ALPHA = alpha;
}
