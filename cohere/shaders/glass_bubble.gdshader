shader_type canvas_item;

// Reference-matched cosmic glass sphere shader:
// - Clear star-transparent core on single words
// - Persistent purple body + pink-lavender rim on partial stacks (2+ words)
// - Emerald green glowing glass + rising effervescent micro-bubbles when 1 away
// - Electric sky-cyan dome on completed categories/subcategories
// - Radiant white selection/hover bloom & crimson error flash

uniform float stack_pink : hint_range(0.0, 1.0) = 0.0;
uniform float stack_green : hint_range(0.0, 1.0) = 0.0;
uniform float category_cyan : hint_range(0.0, 1.0) = 0.0;
uniform float error_flash : hint_range(0.0, 1.0) = 0.0;
uniform float select_glow : hint_range(0.0, 1.0) = 0.0;
uniform float hint_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float frozen_amount : hint_range(0.0, 1.0) = 0.0;
uniform float locked_amount : hint_range(0.0, 1.0) = 0.0;
uniform float drag_alpha : hint_range(0.2, 1.0) = 1.0;
uniform vec2 squash = vec2(1.0, 1.0);
uniform float wobble_phase = 0.0;

void fragment() {
	// Map UV [0..1] to [-1.17..1.17] leaving room outside r=1.0 for smooth selection/error halos
	vec2 p = (UV - 0.5) * 2.34;
	p.x /= max(squash.x, 0.5);
	p.y /= max(squash.y, 0.5);

	float ang = atan(p.y, p.x);
	float wob = sin(ang * 3.0 + TIME * 4.5 + wobble_phase) * 0.008 * abs(sin(wobble_phase));
	float r = length(p) + wob;

	float aa = max(fwidth(r), 0.014);
	float sphere_mask = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);

	// Soft outer selection / hint / error bloom outside sphere boundary [0.95..1.14]
	float halo_strength = max(select_glow, hint_pulse * (0.65 + 0.35 * sin(TIME * 6.0)));
	float outer_bloom = exp(-pow(max(r - 0.99, 0.0) * 11.0, 2.0)) * (1.0 - smoothstep(1.10, 1.17, r));
	vec3 bloom_col = mix(vec3(0.95, 0.98, 1.0), vec3(1.0, 0.84, 0.25), hint_pulse);
	bloom_col = mix(bloom_col, vec3(1.0, 0.30, 0.32), error_flash);
	float bloom_amt = max(halo_strength * 0.85, error_flash * 0.78) * outer_bloom * (1.0 - sphere_mask * 0.45);

	if (sphere_mask <= 0.001 && bloom_amt <= 0.003) {
		discard;
	}

	// Spherical normal & Fresnel rim curve
	float r_clamped = min(r, 0.999);
	float z = sqrt(max(0.0, 1.0 - r_clamped * r_clamped));
	vec3 normal = normalize(vec3(p.x, p.y, z));
	float fresnel = pow(1.0 - normal.z, 2.8);
	float inner_rim_glow = smoothstep(0.68, 0.96, r) * (1.0 - smoothstep(0.96, 1.01, r));
	float crisp_edge = smoothstep(0.945, 0.988, r) * (1.0 - smoothstep(0.992, 1.015, r));

	// Base clear cosmic icy glass (transparent center, crisp frost-blue rim)
	vec3 base_glass = vec3(0.28, 0.50, 0.76);
	vec3 rim_tint = vec3(0.74, 0.89, 1.0);

	// Subtle iridescent warmth on lower arc
	float lower_arc = smoothstep(0.20, 0.85, p.y) * fresnel;
	rim_tint = mix(rim_tint, vec3(0.72, 0.82, 1.0), lower_arc * 0.55);

	// 2-word partial stack: violet-indigo translucent core + bright pink-lavender rim
	base_glass = mix(base_glass, vec3(0.36, 0.20, 0.70), stack_pink * 0.90);
	rim_tint = mix(rim_tint, vec3(0.94, 0.62, 1.0), stack_pink * 0.95);

	// Near-complete stack (N-1 words): emerald green translucent core + neon-mint rim
	base_glass = mix(base_glass, vec3(0.06, 0.54, 0.28), stack_green * 0.92);
	rim_tint = mix(rim_tint, vec3(0.36, 1.0, 0.58), stack_green);

	// Completed category / subcategory orb: electric sky-cyan dome
	base_glass = mix(base_glass, vec3(0.06, 0.48, 0.88), category_cyan * 0.94);
	rim_tint = mix(rim_tint, vec3(0.42, 0.92, 1.0), category_cyan);

	// Frozen crystalline tint + locked violet-steel tint
	base_glass = mix(base_glass, vec3(0.64, 0.90, 1.0), frozen_amount * 0.72);
	rim_tint = mix(rim_tint, vec3(0.90, 0.98, 1.0), frozen_amount);
	base_glass = mix(base_glass, vec3(0.28, 0.20, 0.54), locked_amount * 0.72);
	rim_tint = mix(rim_tint, vec3(0.72, 0.64, 0.98), locked_amount);

	// Crimson error flash (both bubbles flash bright red)
	base_glass = mix(base_glass, vec3(0.86, 0.14, 0.18), error_flash * 0.92);
	rim_tint = mix(rim_tint, vec3(1.0, 0.34, 0.34), error_flash);

	// Signature top spherical glass dome highlight + crisp curved pill gleam
	vec2 dome_p = vec2(p.x * 0.72, (p.y + 0.54) * 1.55);
	float dome_spec = smoothstep(0.62, 0.08, length(dome_p)) * smoothstep(0.96, 0.55, r) * 0.34;
	vec2 glint_p = (p - vec2(-0.34, -0.52));
	float glint_rot = 0.55;
	vec2 gp_rot = vec2(glint_p.x * cos(glint_rot) - glint_p.y * sin(glint_rot), glint_p.x * sin(glint_rot) + glint_p.y * cos(glint_rot));
	float spec_crescent = smoothstep(0.24, 0.04, length(vec2(gp_rot.x * 0.95, gp_rot.y * 2.1))) * 0.58;
	float bounce_bot = smoothstep(0.58, 0.96, r) * smoothstep(0.15, 0.88, p.y) * 0.24;

	// Effervescent micro-bubbles inside near-complete green & cyan orbs
	float micro_bub = 0.0;
	if (stack_green + category_cyan > 0.1) {
		for (int i = 0; i < 4; i++) {
			float fi = float(i);
			float bx = sin(fi * 2.4 + 0.8) * 0.45;
			float by = fract(0.25 * fi + TIME * (0.28 + 0.07 * fi)) * -1.4 + 0.7;
			float bd = length(p - vec2(bx, by));
			micro_bub += smoothstep(0.065, 0.035, bd) * 0.38 * (stack_green + category_cyan);
		}
	}

	float frost_lines = 0.0;
	if (frozen_amount > 0.01) {
		frost_lines = smoothstep(0.72, 0.98, abs(sin(p.x * 9.0 + p.y * 6.0) * cos(p.y * 8.0 - p.x * 5.0))) * 0.35 * frozen_amount;
	}

	vec3 final_rgb = mix(base_glass * (0.72 + 0.28 * normal.z), rim_tint, clamp(fresnel * 0.88 + inner_rim_glow * 0.55, 0.0, 1.0));
	final_rgb += vec3(0.96, 0.98, 1.0) * (dome_spec + spec_crescent + crisp_edge * 0.65 + frost_lines + micro_bub);
	final_rgb += rim_tint * bounce_bot;
	final_rgb = mix(final_rgb, bloom_col, clamp(halo_strength * (fresnel * 0.65 + crisp_edge * 0.95), 0.0, 1.0));

	// Keep clear single-word center transparent for starfield while giving stacks/completed orbs richer depth
	float state_fill = max(stack_pink * 0.24, max(stack_green * 0.38, category_cyan * 0.48));
	state_fill = max(state_fill, max(error_flash * 0.55, frozen_amount * 0.48));
	float center_alpha = 0.11 + state_fill;
	float sphere_alpha = clamp(center_alpha + fresnel * 0.56 + crisp_edge * 0.72 + dome_spec * 0.65 + spec_crescent * 0.55 + halo_strength * crisp_edge * 0.35, 0.0, 0.96);

	vec3 out_rgb = mix(bloom_col, final_rgb, sphere_mask);
	float out_alpha = max(sphere_alpha * sphere_mask, bloom_amt) * drag_alpha;
	COLOR = vec4(out_rgb, out_alpha);
}
