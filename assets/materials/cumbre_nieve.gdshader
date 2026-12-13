shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying float alt_m;
varying vec3 nm;

void vertex() {
	alt_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float f = clamp(smoothstep(0.32, 0.72, nm.y) * 0.75 + smoothstep(1.3, 3.2, alt_m) * 0.65, 0.0, 1.0);
	ALBEDO = mix(vec3(0.28, 0.33, 0.40), vec3(0.92, 0.96, 1.0), f);
	ROUGHNESS = mix(0.94, 0.84, f);
	METALLIC = 0.0;
}
