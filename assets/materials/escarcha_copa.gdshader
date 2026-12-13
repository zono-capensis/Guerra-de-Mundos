shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

varying vec3 nw;

void vertex() {
	nw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float arriba = smoothstep(0.28, 0.78, nw.y);
	ALBEDO = mix(vec3(0.18, 0.42, 0.48), vec3(0.93, 0.97, 1.0), arriba);
	ALPHA = mix(0.34, 0.78, arriba);
	ROUGHNESS = 0.88;
}
