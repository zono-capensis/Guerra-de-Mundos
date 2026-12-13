shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec3 color_profundo : source_color = vec3(0.06, 0.36, 0.54);
uniform vec3 color_orilla : source_color = vec3(0.20, 0.66, 0.72);
uniform vec3 color_cielo_reflejo : source_color = vec3(0.68, 0.84, 0.95);
uniform vec3 color_espuma : source_color = vec3(0.90, 0.96, 0.98);

varying vec3 pos_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	float onda1 = sin(pos_mundo.x * 0.82 + t * 1.65 + sin(pos_mundo.z * 0.68) * 1.15);
	float onda2 = cos(pos_mundo.z * 1.48 - t * 1.25 + pos_mundo.x * 0.38);
	float onda3 = sin((pos_mundo.x + pos_mundo.z) * 1.9 + t * 2.1);
	float rizo = (onda1 * 0.45 + onda2 * 0.35 + onda3 * 0.20) * 0.5 + 0.5;
	float borde = abs(UV.y - 0.5) * 2.0;
	float factor_orilla = smoothstep(0.52, 0.98, borde);
	vec3 agua = mix(color_profundo, color_orilla, clamp(factor_orilla * 0.82 + rizo * 0.22, 0.0, 1.0));
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	agua = mix(agua, color_cielo_reflejo, fresnel * 0.42 + rizo * 0.10);
	float espuma = smoothstep(0.74, 0.96, borde + rizo * 0.16);
	ALBEDO = mix(agua, color_espuma, espuma * 0.64);
	ALPHA = mix(0.90, 0.30, smoothstep(0.74, 1.0, borde));
	ROUGHNESS = mix(0.10, 0.24, rizo);
	SPECULAR = 0.68;
	METALLIC = 0.06;
}
