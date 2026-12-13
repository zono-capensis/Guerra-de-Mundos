shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 color_cesped : source_color = vec3(0.28, 0.45, 0.19);
uniform vec3 color_pradera : source_color = vec3(0.44, 0.53, 0.24);
uniform vec3 color_tierra : source_color = vec3(0.48, 0.38, 0.24);
uniform vec3 color_arena : source_color = vec3(0.72, 0.62, 0.41);
uniform float factor_tierra = 0.42;
uniform bool tiene_rio = false;
uniform float ancho_orilla_rio = 6.8;
uniform sampler2D textura_normal_terreno : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float profundidad_normal = 0.65;

varying vec3 pos_mundo;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ruido_suave(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 xz = pos_mundo.xz;
	float macro = ruido_suave(xz * 0.04);
	float medio = ruido_suave(xz * 0.14 + vec2(17.3, -9.1));
	float detalle = ruido_suave(xz * 0.58 + vec2(-5.2, 23.7));
	float f_pradera = smoothstep(0.26, 0.76, macro * 0.72 + medio * 0.28);
	vec3 base_verde = mix(color_cesped, color_pradera, f_pradera);
	float f_tierra = smoothstep(0.66 - factor_tierra * 0.35, 0.85, medio * 0.65 + detalle * 0.35);
	vec3 col = mix(base_verde, color_tierra, f_tierra);
	if (tiene_rio) {
		float dist_rio = abs(xz.y) + (medio - 0.5) * 1.4;
		float orilla = 1.0 - smoothstep(3.4, ancho_orilla_rio, dist_rio);
		col = mix(col, color_arena, orilla * 0.90);
	}
	col *= (0.91 + detalle * 0.18);
	ALBEDO = col;
	NORMAL_MAP = texture(textura_normal_terreno, xz * 0.12).rgb;
	NORMAL_MAP_DEPTH = profundidad_normal;
	ROUGHNESS = mix(0.86, 0.94, clamp(f_tierra * 0.65 + detalle * 0.35, 0.0, 1.0));
	SPECULAR = 0.14;
	METALLIC = 0.0;
}
