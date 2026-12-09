shader_type canvas_item;

uniform float drag_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float select_glow : hint_range(0.0, 1.0) = 0.0;
uniform float hint_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float stack_pink : hint_range(0.0, 1.0) = 0.0;
uniform float stack_green : hint_range(0.0, 1.0) = 0.0;
uniform float category_cyan : hint_range(0.0, 1.0) = 0.0;
uniform float error_flash : hint_range(0.0, 1.0) = 0.0;
uniform float frozen_amount : hint_range(0.0, 1.0) = 0.0;
uniform float locked_amount : hint_range(0.0, 1.0) = 0.0;
uniform float hero_clarity : hint_range(0.0, 1.0) = 0.0;
uniform vec2 squash = vec2(1.0, 1.0);
uniform vec2 impact_axis = vec2(0.0, 1.0);
uniform float impact_strain : hint_range(-0.22, 0.25) = 0.0;
uniform float wobble_phase = 0.0;

float star_glint(vec2 uv, vec2 center, float size) {
	vec2 d = abs(uv - center);
	float cross_h = smoothstep(size, 0.0, d.x) * smoothstep(size * 0.22, 0.0, d.y);
	float cross_v = smoothstep(size, 0.0, d.y) * smoothstep(size * 0.22, 0.0, d.x);
	float core = smoothstep(size * 0.28, 0.0, length(uv - center));
	return clamp(cross_h + cross_v + core * 0.75, 0.0, 1.0);
}

void fragment() {
	vec2 raw_p = (UV - 0.5) * 2.48;
	vec2 ax = length(impact_axis) > 0.001 ? normalize(impact_axis) : vec2(0.0, 1.0);
	vec2 tx = vec2(-ax.y, ax.x);
	float sn = clamp(1.0 - impact_strain, 0.84, 1.18);
	float st = 1.0 / sn;
	vec2 def_p = ax * (dot(raw_p, ax) / sn) + tx * (dot(raw_p, tx) / st);
	vec2 inv_sq = vec2(1.0 / max(squash.x, 0.78), 1.0 / max(squash.y, 0.78));
	vec2 p = def_p * inv_sq;
	float r = length(p);

	float edge_alpha = 1.0 - smoothstep(0.975, 1.012, r);
	float sphere_mask = 1.0 - smoothstep(0.992, 1.015, r);

	// Soft volumetric outer aura for interactive / partial / completed / error states
	float pulse_sin = hint_pulse * (0.55 + 0.45 * sin(TIME * 4.5 + wobble_phase));
	float halo_strength = clamp(select_glow * 0.90 + pulse_sin * 0.75 + stack_green * 0.25 + category_cyan * 0.35 + error_flash * 0.92, 0.0, 1.0);
	float outer_aura = exp(-max(r - 0.96, 0.0) * 14.0) * smoothstep(1.14, 0.96, r) * (0.04 + halo_strength * 0.58);

	// Smooth single Fresnel gradient + silky environmental shading (zero harsh bright ring)
	float fresnel = pow(clamp(r, 0.0, 1.0), 2.45);
	float soft_rim = smoothstep(0.945, 0.988, r) * (1.0 - smoothstep(0.990, 1.012, r));
	float inner_bloom = smoothstep(0.45, 0.96, r) * sphere_mask;

	// Base translucent sky-teal glass palette (matches VID_20261207_162939 luminous clear orbs)
	vec3 glass_center = vec3(0.20, 0.44, 0.64);
	vec3 glass_rim = vec3(0.68, 0.86, 0.98);

	// Partial merge (2/4) royal violet-pink glass
	vec3 pink_center = vec3(0.42, 0.20, 0.66);
	vec3 pink_rim = vec3(0.95, 0.58, 1.0);

	// Near-complete (3/4) emerald-green volumetric glass
	vec3 green_center = vec3(0.10, 0.50, 0.30);
	vec3 green_rim = vec3(0.38, 0.98, 0.64);

	// Category completion (4/4) bright radiant cerulean glass
	vec3 cat_center = vec3(0.08, 0.52, 0.78);
	vec3 cat_rim = vec3(0.50, 0.94, 1.0);

	vec3 base_glass = mix(glass_center, pink_center, stack_pink);
	base_glass = mix(base_glass, green_center, stack_green);
	base_glass = mix(base_glass, cat_center, category_cyan);

	vec3 rim_tint = mix(glass_rim, pink_rim, stack_pink);
	rim_tint = mix(rim_tint, green_rim, stack_green);
	rim_tint = mix(rim_tint, cat_rim, category_cyan);

	if (frozen_amount > 0.01) {
		base_glass = mix(base_glass, vec3(0.45, 0.82, 0.98), frozen_amount * 0.55);
		rim_tint = mix(rim_tint, vec3(0.88, 0.97, 1.0), frozen_amount * 0.60);
	}
	if (locked_amount > 0.01) {
		base_glass = mix(base_glass, vec3(0.24, 0.22, 0.36), locked_amount * 0.60);
		rim_tint = mix(rim_tint, vec3(0.62, 0.60, 0.78), locked_amount * 0.45);
	}
	if (error_flash > 0.01) {
		base_glass = mix(base_glass, vec3(0.88, 0.18, 0.24), error_flash * 0.64);
		rim_tint = mix(rim_tint, vec3(1.0, 0.42, 0.46), error_flash * 0.80);
	}

	float active_lift = clamp(select_glow * 0.65 + pulse_sin * 0.70, 0.0, 1.0);
	rim_tint = mix(rim_tint, vec3(1.0, 0.96, 0.88), active_lift * 0.42);

	// Soft broad milky upper-left dome reflection + gentle bottom bounce
	vec2 d_top = (p - vec2(-0.18, -0.56)) * vec2(0.95, 2.25);
	float dome_soft = exp(-dot(d_top, d_top) * 1.9) * (1.0 - r * 0.20);

	vec2 d_spot = (p - vec2(-0.42, -0.44)) * vec2(1.75, 2.20);
	float gloss_spot = smoothstep(0.72, 0.0, length(d_spot)) * 0.55;

	float bottom_bounce = smoothstep(0.18, 0.92, p.y) * smoothstep(0.42, 0.95, r) * (1.0 - smoothstep(0.95, 1.01, r));

	// Shimmering 4-point sparkles inside category orbs
	float sparkles = 0.0;
	if (category_cyan > 0.05) {
		float t = TIME + wobble_phase * 0.25;
		sparkles += star_glint(p, vec2(-0.42, 0.14 + sin(t * 2.0) * 0.05), 0.13) * 0.85;
		sparkles += star_glint(p, vec2(0.38, -0.22 + cos(t * 1.7) * 0.05), 0.15) * 0.95;
		sparkles += star_glint(p, vec2(0.08, 0.46 + sin(t * 2.4) * 0.04), 0.11) * 0.75;
		sparkles += star_glint(p, vec2(-0.16, -0.34 + cos(t * 2.1) * 0.04), 0.10) * 0.65;
	}

	float state_fill = stack_pink * 0.24 + stack_green * 0.28 + category_cyan * 0.36 + error_flash * 0.28 + frozen_amount * 0.18;
	vec3 col = mix(base_glass, rim_tint, clamp(fresnel * 0.58 + inner_bloom * 0.26, 0.0, 1.0));
	col += rim_tint * bottom_bounce * 0.26;
	col = mix(col, vec3(1.0), clamp(dome_soft * 0.46 + gloss_spot * 0.48, 0.0, 0.76));
	col += vec3(0.92, 0.98, 1.0) * (soft_rim * (0.20 + active_lift * 0.42));
	col += vec3(0.92, 0.99, 1.0) * sparkles * category_cyan;

	vec3 aura_col = rim_tint;
	if (select_glow > 0.05 || pulse_sin > 0.05) {
		aura_col = mix(aura_col, vec3(0.92, 0.97, 1.0), 0.55);
	}
	if (error_flash > 0.05) {
		aura_col = vec3(1.0, 0.34, 0.38);
	}

	float center_alpha = clamp(0.28 + state_fill, 0.28, 0.78);
	center_alpha = mix(center_alpha, 0.04, hero_clarity);
	if (hero_clarity > 0.01) {
		float diag = clamp(dot(normalize(p + vec2(1e-4)), vec2(0.68, 0.73)) * 0.5 + 0.5, 0.0, 1.0);
		vec3 hero_irid = mix(vec3(0.30, 0.95, 1.0), vec3(1.0, 0.46, 0.96), diag);
		float rim_band = pow(clamp(r, 0.0, 1.0), 2.8);
		col = mix(col, hero_irid, hero_clarity * rim_band * 0.85);
		col = mix(col, vec3(1.0), hero_clarity * gloss_spot * 0.70);
	}
	float body_alpha = clamp(center_alpha + fresnel * mix(0.38, 0.72, hero_clarity) + soft_rim * 0.24 + dome_soft * 0.34 + gloss_spot * mix(0.28, 0.65, hero_clarity), 0.0, 0.95) * sphere_mask;
	float final_alpha = clamp(body_alpha + outer_aura * (1.0 - edge_alpha * 0.85), 0.0, 0.94) * drag_alpha;
	vec3 final_col = mix(aura_col, col, clamp(sphere_mask, 0.0, 1.0));

	COLOR = vec4(clamp(final_col, vec3(0.0), vec3(1.0)), final_alpha);
}
