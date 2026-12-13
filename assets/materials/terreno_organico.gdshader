shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 color_cesped : source_color = vec3(0.32, 0.48, 0.22);
uniform vec3 color_pradera : source_color = vec3(0.46, 0.54, 0.25);
uniform vec3 color_tierra : source_color = vec3(0.45, 0.37, 0.25);
uniform vec3 color_arena : source_color = vec3(0.68, 0.59, 0.40);
uniform float factor_tierra = 0.42;
uniform bool tiene_rio = false;
uniform float ancho_orilla_rio = 5.6;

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
	float macro = ruido_suave(xz * 0.045);
	float medio = ruido_suave(xz * 0.14 + vec2(17.3, -9.1));
	float detalle = ruido_suave(xz * 0.52 + vec2(-5.2, 23.7));
	float f_pradera = smoothstep(0.28, 0.76, macro * 0.72 + medio * 0.28);
	vec3 base_verde = mix(color_cesped, color_pradera, f_pradera);
	float f_tierra = smoothstep(0.68 - factor_tierra * 0.35, 0.86, medio * 0.65 + detalle * 0.35);
	vec3 col = mix(base_verde, color_tierra, f_tierra);
	if (tiene_rio) {
		float dist_rio = abs(xz.y) + (medio - 0.5) * 1.4;
		float orilla = 1.0 - smoothstep(3.2, ancho_orilla_rio, dist_rio);
		col = mix(col, color_arena, orilla * 0.88);
	}
	col *= (0.93 + detalle * 0.14);
	ALBEDO = col;
	ROUGHNESS = mix(0.82, 0.95, clamp(f_tierra * 0.6 + detalle * 0.4, 0.0, 1.0));
	SPECULAR = 0.12;
	METALLIC = 0.0;
}
