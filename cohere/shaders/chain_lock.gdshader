shader_type canvas_item;

// Procedural 3D metallic & crystalline Category Chain Lock overlay.
// Renders two spherical-conforming interlocking chains wrapping the lower/diagonal
// arc and rim, plus a central 3D padlock body & shackle styled per kingdom (0..3).
// Leaves the upper word window completely unobstructed for crisp typography.

uniform int kingdom_id = 0; // 0:Ocean, 1:Fire, 2:Ice, 3:Heaven
uniform float chain_strength = 1.0; // 3->1.0, 2->0.82, 1->0.56 (weakens/snaps 2nd strand)
uniform float crack_progress = 0.0; // 0..1 mini snap pulse
uniform float unlock_progress = 0.0; // 0..1 final break-away & shackle open
uniform float highlight_glow = 0.0; // 0..1 error/energy impact pulse
uniform float reject_flash = 0.0; // 0..1 shake/red-gold warning pulse
uniform float secondary_visible = 1.0; // 1.0 when lock >= 2, attenuates softly at lock == 1
uniform float padlock_y_offset = 0.34; // normalized sphere coordinate (+y is downward)

float sd_capsule(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - r;
}

// Procedural repeating 3D chain link pattern along signed coordinate `s` & perpendicular `t`.
vec3 eval_chain_strand(float s, float t, float freq, float link_half_w, float wire_r, float seed_shift) {
	// Return vec3(dist_sdf, normal_z_height, seam_glow)
	float u = s * freq + seed_shift;
	float idx = floor(u);
	float f = fract(u) - 0.5; // [-0.5, 0.5] along link
	float is_flat = mod(idx, 2.0); // alternate flat vs edge-on interlocking links

	float d_link;
	float nz;
	if (is_flat < 0.5) {
		// Oval link viewed broadside
		float seg = abs(abs(t) - link_half_w * 0.62);
		float end_cap = length(vec2(max(abs(f) - 0.24, 0.0) / freq, t)) - link_half_w * 0.62;
		float ring_d = min(seg, abs(end_cap));
		d_link = ring_d - wire_r;
		nz = sqrt(clamp(1.0 - pow(clamp(abs(d_link + wire_r) / max(wire_r * 1.15, 0.001), 0.0, 1.0), 2.0), 0.0, 1.0));
	} else {
		// Interlocking link rotated 90 deg perpendicular (appears narrower & prouder in center)
		d_link = length(vec2(max(abs(f) - 0.28, 0.0) / freq, t)) - wire_r * 1.05;
		nz = sqrt(clamp(1.0 - pow(clamp(abs(t) / max(wire_r * 1.25, 0.001), 0.0, 1.0), 2.0), 0.0, 1.0));
	}

	float overlap_joint = smoothstep(0.48, 0.25, abs(f)) * smoothstep(wire_r * 1.8, 0.0, abs(t));
	return vec3(d_link, nz, overlap_joint);
}

void fragment() {
	// Normalized circle space aligned with glass_bubble / molten_stone (sphere radius ~0.806 of quad half-size)
	vec2 uv_centered = (UV - vec2(0.5)) * 2.0;
	vec2 p = uv_centered / 0.806;
	float r_len = length(p);

	if (r_len > 1.06) {
		discard;
	}

	// Compute spherical depth normal so chains hug the 3D sphere curvature
	float sp_z = sqrt(max(0.0, 1.0 - min(r_len * r_len, 0.99)));
	vec3 sphere_n = normalize(vec3(p, sp_z));
	float wrap_scale = 1.0 + (1.0 - sp_z) * 0.24;

	// Snap outward motion during unlock_progress
	float split = smoothstep(0.08, 0.92, unlock_progress);
	vec2 p_warp = p;
	p_warp.y += split * 0.06;

	// Strand A: sweeps diagonally up-left to down-right crossing padlock
	vec2 p_a = p_warp - vec2(0.0, padlock_y_offset * 0.90);
	float ang_a = 0.56;
	vec2 rot_a = vec2(p_a.x * cos(ang_a) + p_a.y * sin(ang_a), -p_a.x * sin(ang_a) + p_a.y * cos(ang_a));
	// Pull apart from center smoothly when unlocking
	float s_a = rot_a.x * wrap_scale + sign(rot_a.x) * split * 0.34;
	float bend_a = rot_a.y + 0.08 * sin(rot_a.x * 2.1) - 0.10 * (rot_a.x * rot_a.x);
	vec3 ch_a = eval_chain_strand(s_a, bend_a, 4.4, 0.054, 0.024, 0.0);

	// Strand B: sweeps mirrored diagonal crossing Strand A cleanly below word area
	vec2 p_b = p_warp - vec2(0.0, padlock_y_offset * 0.90);
	float ang_b = -0.56;
	vec2 rot_b = vec2(p_b.x * cos(ang_b) + p_b.y * sin(ang_b), -p_b.x * sin(ang_b) + p_b.y * cos(ang_b));
	float s_b = rot_b.x * wrap_scale + sign(rot_b.x) * (split * 0.34 + (1.0 - secondary_visible) * 0.22);
	float bend_b = rot_b.y - 0.08 * sin(rot_b.x * 2.1) - 0.10 * (rot_b.x * rot_b.x);
	vec3 ch_b = eval_chain_strand(s_b, bend_b, 4.4, 0.054, 0.024, 0.45);

	// Bottom cradle arc connecting lower border cleanly
	float arc_dist = abs(length(p_warp - vec2(0.0, 0.06)) - 0.87);
	float arc_fade = smoothstep(-0.08, 0.26, p_warp.y);
	vec3 ch_rim = eval_chain_strand(atan(p_warp.y, p_warp.x) * 0.9, arc_dist, 4.2, 0.046, 0.019, 0.22);

	// Mask chains inside sphere & keep upper word zone 100% clear
	float sphere_mask = smoothstep(1.01, 0.93, r_len);
	float upper_clear = 1.0 - smoothstep(-0.02, -0.34, p.y) * smoothstep(0.76, 0.18, abs(p.x));

	float gap_snap = mix(0.0, 0.34, split);
	float center_snap_mask_a = smoothstep(gap_snap * 0.5, gap_snap + 0.08, abs(rot_a.x));
	float sec_gap = mix(0.0, 0.36, clamp(1.0 - secondary_visible + split, 0.0, 1.0));
	float center_snap_mask_b = smoothstep(sec_gap * 0.4, sec_gap + 0.08, abs(rot_b.x));

	float mask_a = smoothstep(0.012, -0.008, ch_a.x) * sphere_mask * mix(0.35, 1.0, upper_clear) * center_snap_mask_a;
	float mask_b = smoothstep(0.012, -0.008, ch_b.x) * sphere_mask * mix(0.35, 1.0, upper_clear) * center_snap_mask_b * mix(0.38, 1.0, secondary_visible);
	float mask_rim = smoothstep(0.010, -0.006, ch_rim.x) * sphere_mask * arc_fade * (1.0 - split);

	float chains_mask = max(max(mask_a, mask_b), mask_rim * 0.85);
	float chain_nz = max(ch_a.y * mask_a, max(ch_b.y * mask_b, ch_rim.y * mask_rim));
	float chain_joint = max(ch_a.z * mask_a, max(ch_b.z * mask_b, ch_rim.z * mask_rim));

	// Central Padlock positioned below word label (y = +padlock_y_offset)
	vec2 lp = p_warp - vec2(0.0, padlock_y_offset);
	float shackle_lift = smoothstep(0.0, 0.45, unlock_progress) * 0.10;
	vec2 shackle_p = lp - vec2(0.0, -0.145 - shackle_lift);
	float shackle_outer = sd_capsule(vec2(abs(shackle_p.x), shackle_p.y), vec2(0.088, -0.01), vec2(0.088, 0.075), 0.028);
	float shackle_arch = abs(length(vec2(shackle_p.x, min(shackle_p.y + 0.005, 0.0))) - 0.088) - 0.028;
	float shackle_d = min(shackle_outer, shackle_arch);
	// Clip shackle right leg open cleanly on unlock
	if (unlock_progress > 0.12 && shackle_p.x > 0.02 && shackle_p.y > 0.02) {
		shackle_d += 0.25;
	}
	float shackle_mask = smoothstep(0.010, -0.006, shackle_d) * (1.0 - smoothstep(0.38, 0.88, unlock_progress));

	// Padlock main body (shield-rounded metallic casing)
	float body_d = sd_round_box(lp - vec2(0.0, 0.018), vec2(0.175, 0.160), 0.052);
	float body_mask = smoothstep(0.010, -0.006, body_d) * (1.0 - smoothstep(0.38, 0.90, unlock_progress));
	float body_rim = smoothstep(0.036, 0.0, abs(body_d + 0.012)) * body_mask;
	float body_inset = smoothstep(0.01, -0.018, sd_round_box(lp - vec2(0.0, 0.020), vec2(0.138, 0.124), 0.036)) * body_mask;

	// Palette & material styling per Kingdom
	vec3 metal_hi;
	vec3 metal_mid;
	vec3 metal_lo;
	vec3 lock_face;
	vec3 rim_accent;

	if (kingdom_id == 1) {
		// FIRE KINGDOM: Dark forged volcanic iron + heated molten seams & amber padlock rim
		metal_hi = vec3(0.55, 0.44, 0.40);
		metal_mid = vec3(0.24, 0.20, 0.22);
		metal_lo = vec3(0.09, 0.06, 0.07);
		lock_face = vec3(0.14, 0.10, 0.12);
		rim_accent = vec3(1.00, 0.50, 0.14);
	} else if (kingdom_id == 2) {
		// ICE KINGDOM: Frosted crystalline cyan chains + ice-blue jewel padlock
		metal_hi = vec3(0.92, 0.99, 1.00);
		metal_mid = vec3(0.50, 0.84, 0.98);
		metal_lo = vec3(0.20, 0.48, 0.72);
		lock_face = vec3(0.16, 0.38, 0.62);
		rim_accent = vec3(0.68, 0.96, 1.00);
	} else if (kingdom_id == 3) {
		// HEAVEN KINGDOM: Radiant celestial gold chains + ivory-gold padlock
		metal_hi = vec3(1.00, 0.95, 0.72);
		metal_mid = vec3(0.86, 0.64, 0.24);
		metal_lo = vec3(0.45, 0.28, 0.08);
		lock_face = vec3(0.34, 0.22, 0.08);
		rim_accent = vec3(1.00, 0.88, 0.48);
	} else {
		// OCEAN KINGDOM: Polished aquatic silver chains + pearl cyan padlock
		metal_hi = vec3(0.93, 0.97, 1.00);
		metal_mid = vec3(0.58, 0.69, 0.80);
		metal_lo = vec3(0.22, 0.30, 0.40);
		lock_face = vec3(0.18, 0.30, 0.44);
		rim_accent = vec3(0.32, 0.92, 0.92);
	}

	// Metallic directional reflection lighting
	vec3 light_dir = normalize(vec3(-0.42, -0.58, 0.70));
	vec3 local_n = normalize(mix(sphere_n, vec3(p * 0.45, max(chain_nz, 0.35)), 0.62));
	float ndl = clamp(dot(local_n, light_dir), 0.0, 1.0);
	float spec = pow(ndl, 10.0) * 0.85;

	float shimmer = 0.5 + 0.5 * sin(TIME * 2.6 + p.x * 4.5 - p.y * 3.0);
	vec3 chain_col = mix(metal_lo, metal_mid, 0.35 + 0.65 * chain_nz);
	chain_col = mix(chain_col, metal_hi, smoothstep(0.55, 0.98, ndl) + spec * 0.65);

	if (kingdom_id == 1) {
		// Molten heat glow inside joints & crack pulses
		float molten = chain_joint * (0.45 + 0.35 * shimmer) + crack_progress * 0.65;
		chain_col += rim_accent * molten * 0.95;
	} else {
		chain_col += rim_accent * (0.12 * shimmer + spec * 0.22);
	}

	// Drop shadow under chains & padlock for 3D depth over bubble surface
	float chain_shadow = smoothstep(0.055, -0.01, min(ch_a.x, ch_b.x)) * sphere_mask * upper_clear * 0.45 * (1.0 - split);
	float pad_shadow = smoothstep(0.05, -0.01, min(body_d - 0.015, shackle_d - 0.01)) * 0.50 * (1.0 - unlock_progress);
	float shadow_a = clamp(max(chain_shadow, pad_shadow), 0.0, 0.52);

	// Padlock coloration
	float lock_bevel = clamp(1.0 - lp.y * 1.4, 0.0, 1.0);
	vec3 shackle_col = mix(metal_mid, metal_hi, 0.4 + 0.5 * lock_bevel);
	vec3 pad_col = mix(metal_mid, metal_hi, 0.3 + 0.55 * lock_bevel);
	pad_col = mix(pad_col, lock_face, body_inset * 0.88);
	pad_col += rim_accent * (body_rim * 0.72 + highlight_glow * 0.85 + crack_progress * 0.60);

	// Reject shake warning tint
	if (reject_flash > 0.01) {
		vec3 warn_c = vec3(1.0, 0.28, 0.18);
		chain_col = mix(chain_col, warn_c, reject_flash * 0.55);
		pad_col = mix(pad_col, warn_c, reject_flash * 0.65);
	}

	// Highlight energy impact glow
	chain_col += rim_accent * highlight_glow * 0.75;

	// Composite shadow -> chains -> shackle -> padlock body
	vec3 out_col = vec3(0.02, 0.04, 0.07);
	float out_a = shadow_a * 0.58;

	// Chains layer
	float c_a = clamp(chains_mask * (0.86 + 0.14 * chain_strength), 0.0, 1.0) * (1.0 - smoothstep(0.55, 0.98, unlock_progress));
	out_col = mix(out_col, chain_col, c_a);
	out_a = max(out_a, c_a);

	// Shackle & Padlock body (drawn proudly over chain intersection)
	out_col = mix(out_col, shackle_col, shackle_mask);
	out_a = max(out_a, shackle_mask);

	out_col = mix(out_col, pad_col, body_mask);
	out_a = max(out_a, body_mask);

	COLOR = vec4(out_col, out_a);
}
