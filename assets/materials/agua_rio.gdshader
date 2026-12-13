shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec3 color_profundo : source_color = vec3(0.08, 0.42, 0.56);
uniform vec3 color_orilla : source_color = vec3(0.22, 0.68, 0.72);
uniform vec3 color_espuma : source_color = vec3(0.84, 0.94, 0.96);

varying vec3 pos_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	float onda1 = sin(pos_mundo.x * 0.85 + t * 1.7 + sin(pos_mundo.z * 0.7) * 1.2);
	float onda2 = cos(pos_mundo.z * 1.45 - t * 1.3 + pos_mundo.x * 0.35);
	float rizo = (onda1 * 0.5 + onda2 * 0.5) * 0.5 + 0.5;
	float borde = abs(UV.y - 0.5) * 2.0;
	float factor_orilla = smoothstep(0.55, 0.98, borde);
	vec3 agua = mix(color_profundo, color_orilla, clamp(factor_orilla * 0.85 + rizo * 0.22, 0.0, 1.0));
	float espuma = smoothstep(0.76, 0.96, borde + rizo * 0.14);
	ALBEDO = mix(agua, color_espuma, espuma * 0.52);
	ALPHA = mix(0.88, 0.28, smoothstep(0.74, 1.0, borde));
	ROUGHNESS = mix(0.14, 0.28, rizo);
	SPECULAR = 0.58;
	METALLIC = 0.05;
}
