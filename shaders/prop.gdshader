shader_type spatial;
// Shared look of all built things. UV = metres along/across a piece, UV2.x = kind (see kit.py)
uniform vec3 paint : source_color = vec3(0.62, 0.50, 0.20);
uniform float rust = 0.25;
varying vec3 op;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;      // baked/noise.res, 64 cells wide
float vn(vec2 p) { return texture(noise, p / 64.0).r; }
void vertex() { op = VERTEX + vec3(0.0, UV2.y, 0.0); }
void fragment() {
	int kind = int(UV2.x + 0.5);
	vec3 c = COLOR.rgb;
	vec2 g = op.xz + vec2(op.y * 0.7, op.y * 1.3);
	float big = vn(g * 0.9 + 7.0), mid = vn(g * 4.0);
	float rough = 0.92;
	if (kind == 0) {          // weathered boards: grain, cracks, flaking
		float grain = vn(UV * vec2(2.5, 55.0)), fine = vn(UV * vec2(9.0, 160.0));
		c *= 0.62 + 0.45 * grain + 0.25 * fine;
		c *= mix(0.45, 1.0, smoothstep(0.10, 0.22, vn(UV * vec2(1.2, 38.0) + 9.0)));
		c = mix(c, vec3(0.20, 0.19, 0.175) * (0.6 + 0.6 * grain), smoothstep(0.52, 0.75, mid * 0.5 + big * 0.5) * 0.75);
		c = mix(c, vec3(0.035, 0.055, 0.02), smoothstep(0.55, 0.85, big) * smoothstep(0.9, 0.0, op.y) * 0.7);
	} else if (kind == 1) {   // metal
		c = mix(c, vec3(0.16, 0.06, 0.025) * (0.5 + mid), smoothstep(0.45, 0.7, big * 0.6 + mid * 0.4) * 0.85);
		c *= 0.8 + 0.4 * vn(g * 30.0);
		rough = 0.6;
	} else if (kind == 2) {   // concrete and stone
		c *= 0.62 + 0.35 * mid + 0.35 * vn(g * 22.0);
		c *= mix(0.6, 1.0, smoothstep(0.25, 0.55, vn(vec2(op.x * 2.0 + op.z * 2.0, op.y * 0.25))));
		c = mix(c, vec3(0.045, 0.065, 0.03), smoothstep(0.55, 0.8, big) * 0.7);
	} else if (kind == 5) {   // car paint
		float sill = smoothstep(0.75, 0.2, op.y);
		float r = smoothstep(0.72, 0.80, vn(g * 5.0) * 0.45 + vn(g * 19.0) * 0.25 + rust * 0.55 + sill * 0.22);
		c = mix(paint * c, vec3(0.17, 0.065, 0.03) * (0.5 + vn(g * 40.0)), r);
		c = mix(c, vec3(0.13, 0.105, 0.075), clamp(sill * 0.55 + rust * 0.35, 0.0, 0.8) * (0.4 + 0.6 * mid));
		rough = mix(0.28, 0.95, max(r, rust * 0.8));
	} else if (kind == 6) {   // roofing with moss
		c *= 0.7 + 0.6 * vn(g * 25.0);
		c = mix(c, vec3(0.05, 0.075, 0.025) * (0.6 + mid), smoothstep(0.42, 0.66, big * 0.55 + mid * 0.45));
	} else {
		c *= 0.8 + 0.35 * mid;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = kind == 5 ? 0.5 : 0.25;
}
