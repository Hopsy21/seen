shader_type spatial;
render_mode specular_disabled;
varying vec3 wp;
varying vec3 wn;
uniform vec4 burn = vec4(0.0);      // chapter 2: x, z and radius of the crater, w = 1 switches it on
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;      // baked/noise.res, 64 cells wide
float vn(vec2 p) { return texture(noise, p / 64.0).r; }
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	float n1 = vn(wp.xz * 0.25), n2 = vn(wp.xz * 2.3), n3 = vn(wp.xz * 9.0);
	float up = normalize(wn).y;
	vec3 grass = mix(vec3(0.075, 0.095, 0.045), vec3(0.13, 0.12, 0.06), n1) * (0.65 + 0.35 * n2 + 0.3 * n3);
	vec3 dirt = vec3(0.20, 0.145, 0.095) * (0.7 + 0.35 * n2 + 0.25 * n3);
	// cliffs: horizontal rock layers
	float side = vn(vec2(wp.x + wp.z, wp.y * 2.0) * 0.8);
	float layer = vn(vec2(wp.y * 1.7 + side * 1.2, 3.0));
	vec3 rock = mix(vec3(0.15, 0.145, 0.14), vec3(0.31, 0.29, 0.26), layer) * (0.65 + 0.5 * side);
	vec3 c = mix(grass, dirt, 1.0 - smoothstep(1.4, 3.2, UV.x + (n2 - 0.5) * 1.6));
	// old asphalt: cracks, potholes, faded centre line, grass creeping in from the sides
	if (UV2.y > 0.5) {
		float edge = 1.0 - smoothstep(2.7, 3.1, abs(UV2.x) + (n2 - 0.5) * 0.9 + (n3 - 0.5) * 0.4);
		vec3 tar = vec3(0.165, 0.170, 0.180) * (0.75 + 0.3 * n1 + 0.35 * vn(wp.xz * 26.0));
		float line = (1.0 - smoothstep(0.05, 0.08, abs(UV2.x))) * step(0.5, fract(UV2.y / 6.0));
		tar = mix(tar, vec3(0.62, 0.60, 0.52), line * smoothstep(0.35, 0.65, n2 * 0.6 + n3 * 0.5));
		float far = length(VERTEX);
		float ck = min(abs(vn(wp.xz * 0.85 + 5.0) - 0.5), abs(vn(wp.xz * 1.9 + 31.0) - 0.5) * 0.8);
		tar = mix(vec3(0.02, 0.022, 0.012), tar, smoothstep(0.002, 0.012, ck + smoothstep(6.0, 22.0, far) * 0.02));
		tar = mix(tar, dirt * 0.7, smoothstep(0.80, 0.86, vn(wp.xz * 0.55 + 80.0) + n2 * 0.08));
		c = mix(c, tar, edge);
	}
	c = mix(c, dirt * 0.6, 1.0 - smoothstep(-1.6, -0.6, wp.y + n2 * 0.4));
	if (burn.w > 0.5) {      // ash and glass where the bomb fell, streaks pointing outwards
		vec2 q = wp.xz - burn.xy;
		float d = length(q) / burn.z;
		float ray = vn(vec2(atan(q.y, q.x) * 9.0, d * 0.7)) * 0.6 + n1 * 0.4;
		float k = smoothstep(2.6 + ray * 1.5, 0.9 + ray * 0.8, d);
		vec3 ash = mix(vec3(0.030, 0.027, 0.025), vec3(0.12, 0.11, 0.10), n2 * 0.5 + n3 * 0.35);
		c = mix(c, ash, k);
		float glass = smoothstep(0.62, 0.70, n1 * 0.5 + n2 * 0.5) * smoothstep(1.0, 0.55, d);
		c = mix(c, vec3(0.05, 0.13, 0.07), glass);
		rock = mix(rock, ash * 1.5, k);
	}
	// UV.y = 1 inside the cave: bare gritty floor, darker damp rock
	c = mix(c, vec3(0.27, 0.23, 0.19) * (0.55 + 0.4 * n2 + 0.35 * n3), UV.y);
	rock *= mix(1.0, 1.15, UV.y);
	c = mix(rock, c, smoothstep(0.76, 0.88, up + (n2 - 0.5) * 0.08));
	ALBEDO = c;
	ROUGHNESS = mix(0.97, 0.6, UV.y);
}
