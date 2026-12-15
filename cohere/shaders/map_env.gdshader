shader_type canvas_item;

// Animated kingdom atmosphere overlay for Elemental Adventure Map sections & banners.
// Lightweight analytical effects (zero multi-tap textures) safe at 60 FPS on mobile GL Compatibility.
// kingdom_id: 0 = Ocean (water currents, light rays, rising bubbles)
//             1 = Fire (flowing embers, heat shimmer, magma pulse)
//             2 = Ice (drifting snow, aurora ribbon, crystal sparkle)
//             3 = Heaven (cloud drift, golden rays, celestial sparkles)

uniform int kingdom_id = 0;
uniform float anim_speed = 1.0;
uniform float locked_dim = 0.0;
uniform float tint_mix = 0.25;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * anim_speed;
	vec4 base = COLOR;
	vec3 fx = vec3(0.0);
	float fx_alpha = 0.0;

	if (kingdom_id == 0) {
		// Ocean: sunlit caustics, gentle swaying side kelp sheen, rising micro-bubbles & darting fish
		float ray = pow(max(0.0, sin((uv.x * 7.5 + uv.y * 1.4) + t * 0.45) * 0.5 + 0.5), 4.0);
		float current = sin(uv.y * 14.0 - t * 1.2 + sin(uv.x * 6.0) * 1.2) * 0.5 + 0.5;
		float edge_sway = smoothstep(0.16, 0.0, min(uv.x, 1.0 - uv.x)) * (0.5 + 0.5 * sin(uv.y * 11.0 - t * 1.35 + uv.x * 18.0));
		fx += vec3(0.28, 0.90, 0.88) * (ray * (1.0 - uv.y * 0.6) * 0.28 + current * 0.08 + edge_sway * 0.14);
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			vec2 cell = vec2(fract(0.17 * fi + 0.12), fract(0.29 * fi - t * (0.09 + 0.02 * mod(fi, 3.0))));
			cell.x += sin(t * 1.4 + fi) * 0.025;
			float d = length((uv - cell) * vec2(1.0, 1.8));
			float bub = smoothstep(0.030, 0.014, d) * smoothstep(0.002, 0.016, d);
			fx += vec3(0.75, 1.0, 0.98) * bub * 0.58;
		}
		for (int j = 0; j < 3; j++) {
			float fj = float(j);
			float dir = mod(fj, 2.0) < 0.5 ? 1.0 : -1.0;
			vec2 fp = vec2(fract(0.27 * fj + t * (0.055 + 0.015 * fj) * dir), 0.20 + 0.28 * fj + sin(t * 1.8 + fj) * 0.015);
			vec2 df = (uv - fp) * vec2(1.0, 2.4);
			float body = 1.0 - smoothstep(0.010, 0.022, length(vec2(df.x * 0.65, df.y)));
			float tail = 1.0 - smoothstep(0.006, 0.016, length(df - vec2(-0.022 * dir, 0.0)));
			fx += vec3(0.95, 0.84, 0.42) * max(body, tail * 0.8) * 0.38;
		}
		fx_alpha = 0.36;
	} else if (kingdom_id == 1) {
		// Fire: flowing lava shimmer along margins, volcanic heat wave & rising glowing embers
		float shimmer = sin(uv.x * 16.0 + uv.y * 8.0 - t * 2.2) * 0.5 + 0.5;
		float lava_flow = pow(max(0.0, sin(uv.y * 10.0 - t * 1.3 + sin(uv.x * 7.0) * 1.1) * 0.5 + 0.5), 3.0);
		float edge_heat = smoothstep(0.50, 1.0, uv.y) * (0.24 + 0.14 * shimmer) + smoothstep(0.22, 0.0, min(uv.x, 1.0 - uv.x)) * lava_flow * 0.20;
		fx += vec3(1.0, 0.46, 0.12) * edge_heat;
		for (int i = 0; i < 8; i++) {
			float fi = float(i);
			vec2 ep = vec2(fract(0.13 * fi + 0.09 + sin(t * 1.9 + fi * 2.1) * 0.03), fract(0.19 * fi - t * (0.14 + 0.03 * mod(fi, 3.0))));
			float d = length((uv - ep) * vec2(1.0, 1.7));
			float ember = smoothstep(0.024, 0.0, d);
			fx += vec3(1.0, 0.72, 0.22) * ember * 0.85;
		}
		fx_alpha = 0.38;
	} else if (kingdom_id == 2) {
		// Ice: shimmering aurora ribbon, drifting cold mist, crystal glint & snowfall
		float aurora = exp(-abs(uv.y - 0.24 - sin(uv.x * 4.5 + t * 0.5) * 0.08) * 14.0);
		vec3 aur_col = mix(vec3(0.32, 0.92, 0.98), vec3(0.62, 0.98, 0.82), sin(uv.x * 3.0 + t * 0.4) * 0.5 + 0.5);
		float mist = smoothstep(0.18, 0.0, min(uv.x, 1.0 - uv.x)) * (0.45 + 0.55 * sin(uv.x * 6.0 - t * 0.65 + uv.y * 4.0));
		fx += aur_col * aurora * 0.42 + vec3(0.74, 0.93, 1.0) * mist * 0.16;
		for (int i = 0; i < 8; i++) {
			float fi = float(i);
			vec2 sp = vec2(fract(0.14 * fi + 0.05 + sin(t * 0.9 + fi) * 0.02), fract(0.23 * fi + t * (0.08 + 0.02 * mod(fi, 3.0))));
			float d = length((uv - sp) * vec2(1.0, 1.7));
			float glint = 0.65 + 0.35 * sin(t * 3.1 + fi * 2.4);
			fx += vec3(0.92, 0.98, 1.0) * smoothstep(0.022, 0.0, d) * 0.75 * glint;
		}
		fx_alpha = 0.35;
	} else {
		// Heaven: golden celestial shafts, drifting cloud wisps, waterfall mist sheen & stardust
		float shaft = pow(max(0.0, sin((uv.x * 6.0 - uv.y * 1.1) - t * 0.35) * 0.5 + 0.5), 4.0);
		float cloud_wisp = smoothstep(0.20, 0.0, min(uv.x, 1.0 - uv.x)) * (0.5 + 0.5 * sin(uv.x * 7.0 - t * 0.45 + cos(uv.y * 5.0)));
		fx += vec3(1.0, 0.88, 0.55) * shaft * (1.0 - uv.y * 0.4) * 0.32 + vec3(1.0, 0.96, 0.88) * cloud_wisp * 0.16;
		for (int i = 0; i < 7; i++) {
			float fi = float(i);
			vec2 st = vec2(fract(0.16 * fi + 0.08 + cos(t * 0.7 + fi) * 0.02), fract(0.21 * fi - t * 0.05));
			float pulse = 0.5 + 0.5 * sin(t * 2.6 + fi * 1.7);
			float d = length((uv - st) * vec2(1.0, 1.7));
			fx += vec3(1.0, 0.95, 0.78) * smoothstep(0.026, 0.0, d) * pulse * 0.85;
		}
		fx_alpha = 0.34;
	}

	vec3 col = mix(base.rgb, base.rgb + fx, clamp(tint_mix + 0.35, 0.0, 1.0));
	float gray = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(gray) * 0.48, clamp(locked_dim, 0.0, 0.85));
	COLOR = vec4(col, clamp(max(base.a, fx_alpha * (1.0 - locked_dim * 0.5)), 0.0, 1.0));
}
