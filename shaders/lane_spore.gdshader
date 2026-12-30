shader_type spatial;
render_mode specular_schlick_ggx;

varying float pulse;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float phase = TIME * 2.1 + p.x * 0.85 + p.z * 1.23 + p.y * 1.07;
	pulse = pow(0.5 + 0.5 * sin(phase + 0.53 * sin(phase)), 3.0);
}

void fragment() {
	float rim = 1.0 - max(0.0, dot(NORMAL, VIEW));
	ALBEDO = vec3(0.46, 0.042, 0.019);
	EMISSION = mix(vec3(0.21, 0.006, 0.002), vec3(1.6, 0.28, 0.038), pulse) * (1.0 - rim * 0.68);
	ROUGHNESS = 0.22;
	SPECULAR = 0.7;
}
