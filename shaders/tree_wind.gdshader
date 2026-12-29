shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert;
// Wind for Z-up tree models: whole tree sways (more at the top), branch tips flutter.
uniform float height = 12.0;
uniform float strength = 1.0;
uniform vec3 tint = vec3(1.0);

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = clamp(VERTEX.z / height, 0.0, 1.0);
	float t = TIME;
	float gust = sin(t * 0.45 + wp.x * 0.03) * 0.5 + 0.5;
	float sway = (sin(t * 1.1 + wp.x * 0.21 + wp.z * 0.17) * 0.65 + sin(t * 2.3 + wp.z * 0.3) * 0.2)
		* h * h * 0.45 * (0.5 + gust) * strength;
	VERTEX.x += sway;
	VERTEX.y += sway * 0.35;
	float r = length(VERTEX.xy);
	float tip = smoothstep(0.6, 3.5, r) * h;
	float flutter = sin(t * 6.5 + VERTEX.x * 2.7 + VERTEX.z * 1.9 + wp.x) * 0.06 * tip * strength;
	VERTEX.z += flutter;
	VERTEX.x += flutter * 0.6;
	VERTEX.y += cos(t * 5.3 + VERTEX.y * 3.1) * 0.03 * tip * strength;
}

void fragment() {
	ALBEDO = COLOR.rgb * tint;
	ROUGHNESS = 0.95;
}
