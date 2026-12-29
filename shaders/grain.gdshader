shader_type canvas_item;
// Old film: coarse flickering grain, darker corners, now and then a scratch. Does not read the screen, so it is cheap on a phone.
uniform float strength = 0.13;
uniform float grain = 2.0;      // size of one grain in pixels
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	float f = floor(TIME * 18.0);
	vec2 p = floor(FRAGCOORD.xy / grain);
	float n = h(p + vec2(mod(f * 37.0, 911.0), mod(f * 71.0, 733.0)));
	float n2 = h(floor(p / 2.0) + vec2(mod(f * 53.0, 577.0), mod(f * 19.0, 401.0)));
	float g = (n * 0.65 + n2 * 0.35) * 2.0 - 1.0;
	vec2 c = UV - 0.5;
	float vig = smoothstep(0.30, 0.95, dot(c, c) * 2.2) * 0.45;
	float x = h(vec2(floor(f / 5.0), 3.0));
	float scratch = step(0.82, h(vec2(floor(f / 5.0), 9.0))) * (1.0 - smoothstep(0.0, 0.0012, abs(UV.x - x))) * 0.14;
	float light = step(0.0, g);
	float a = abs(g) * strength * mix(1.35, 0.75, light) + scratch;
	a = clamp(a, 0.0, 1.0) * (1.0 - vig);
	float all = 1.0 - (1.0 - a) * (1.0 - vig);
	COLOR = vec4(vec3(light * 0.7 + scratch) * a / max(all, 0.001), all);
}
