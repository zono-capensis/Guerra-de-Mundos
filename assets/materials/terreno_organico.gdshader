shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 color_cesped : source_color = vec3(0.33, 0.56, 0.22);
uniform vec3 color_pradera : source_color = vec3(0.43, 0.63, 0.25);
uniform vec3 color_tierra : source_color = vec3(0.58, 0.42, 0.24);
uniform vec3 color_arena : source_color = vec3(0.76, 0.64, 0.41);
uniform float factor_tierra = 0.36;
uniform bool tiene_rio = false;
uniform float ancho_orilla_rio = 7.2;
uniform sampler2D textura_normal_terreno : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float profundidad_normal = 0.32;
uniform int cantidad_centros_tierra = 0;
uniform vec2 centros_tierra[6];
uniform float radios_tierra[6];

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
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 xz = pos_mundo.xz;
	float macro = ruido_suave(xz * 0.042);
	float medio = ruido_suave(xz * 0.13 + vec2(17.3, -9.1));
	float detalle = ruido_suave(xz * 0.48 + vec2(-5.2, 23.7));
	float f_pradera = smoothstep(0.28, 0.75, macro * 0.72 + medio * 0.28);
	vec3 col = mix(color_cesped, color_pradera, f_pradera);
	float f_tierra = smoothstep(0.72 - factor_tierra * 0.32, 0.88, medio * 0.65 + detalle * 0.35);
	for (int i = 0; i < 6; i++) {
		if (i >= cantidad_centros_tierra) {
			break;
		}
		float d = distance(xz, centros_tierra[i]) + (medio - 0.5) * 2.4 + (detalle - 0.5) * 0.9;
		float r = max(radios_tierra[i], 1.0);
		float mezcla_base = 1.0 - smoothstep(r * 0.45, r * 1.25, d);
		f_tierra = max(f_tierra, mezcla_base * 0.86);
	}
	col = mix(col, color_tierra, clamp(f_tierra, 0.0, 1.0));
	if (tiene_rio) {
		float dist_rio = abs(xz.y) + (medio - 0.5) * 1.5;
		float orilla = 1.0 - smoothstep(3.4, ancho_orilla_rio, dist_rio);
		col = mix(col, color_arena, orilla * 0.90);
	}
	col *= (0.94 + detalle * 0.12);
	ALBEDO = col;
	NORMAL_MAP = texture(textura_normal_terreno, xz * 0.10).rgb;
	NORMAL_MAP_DEPTH = profundidad_normal;
	ROUGHNESS = 0.95;
	SPECULAR = 0.04;
	METALLIC = 0.0;
}
