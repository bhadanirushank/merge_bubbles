shader_type canvas_item;

// Visual state weights (driven smoothly by Tween / BubbleEntity)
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
	// Map UV [0..1] to [-1..1] with soft squash/stretch
	vec2 p = (UV - 0.5) * 2.18;
	p.x /= max(squash.x, 0.5);
	p.y /= max(squash.y, 0.5);

	// Subtle organic liquid wobble during movement/collision
	float ang = atan(p.y, p.x);
	float wob = sin(ang * 3.0 + TIME * 4.5 + wobble_phase) * 0.012 * abs(sin(wobble_phase));
	float r = length(p) + wob;

	// Anti-aliased outer sphere mask (radius = 1.0)
	float aa = max(fwidth(r), 0.015);
	float sphere_mask = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);
	if (sphere_mask <= 0.001) {
		discard;
	}

	// Spherical normal & Fresnel rim
	float z = sqrt(max(0.0, 1.0 - min(r * r, 0.999)));
	vec3 normal = normalize(vec3(p.x, p.y, z));
	float fresnel = pow(1.0 - normal.z, 2.6);
	float edge_ring = smoothstep(0.86, 0.96, r) * (1.0 - smoothstep(0.97, 1.02, r));

	// Base clear cosmic glass color
	vec3 base_glass = vec3(0.46, 0.64, 0.84);
	vec3 rim_tint = vec3(0.82, 0.91, 1.0);

	// Iridescent thin-film hint around rim
	float irid = 0.5 + 0.5 * sin(p.x * 2.4 - p.y * 2.2 + TIME * 0.6);
	rim_tint = mix(rim_tint, vec3(0.76, 0.86, 1.0), irid * 0.35);

	// Blend 2-stack lavender-pink rim
	rim_tint = mix(rim_tint, vec3(0.94, 0.58, 0.98), stack_pink);
	base_glass = mix(base_glass, vec3(0.56, 0.52, 0.82), stack_pink * 0.45);

	// Blend near-complete emerald green glass
	base_glass = mix(base_glass, vec3(0.14, 0.64, 0.42), stack_green * 0.85);
	rim_tint = mix(rim_tint, vec3(0.46, 0.98, 0.66), stack_green);

	// Blend completed category cyan orb
	base_glass = mix(base_glass, vec3(0.14, 0.56, 0.90), category_cyan * 0.92);
	rim_tint = mix(rim_tint, vec3(0.54, 0.92, 1.0), category_cyan);

	// Blend frozen crystalline tint
	base_glass = mix(base_glass, vec3(0.62, 0.88, 1.0), frozen_amount * 0.72);
	rim_tint = mix(rim_tint, vec3(0.88, 0.98, 1.0), frozen_amount);

	// Blend locked violet-steel tint
	base_glass = mix(base_glass, vec3(0.32, 0.25, 0.58), locked_amount * 0.70);
	rim_tint = mix(rim_tint, vec3(0.75, 0.68, 0.98), locked_amount);

	// Blend crimson error flash
	base_glass = mix(base_glass, vec3(0.92, 0.16, 0.20), error_flash * 0.88);
	rim_tint = mix(rim_tint, vec3(1.0, 0.36, 0.36), error_flash);

	// Specular highlights: crisp upper-left crescent + soft bottom-right bounce
	vec2 spec_p = (p - vec2(-0.36, -0.44));
	float spec_dist = length(vec2(spec_p.x * 1.15, spec_p.y * 1.65));
	float spec_main = smoothstep(0.28, 0.06, spec_dist) * 0.72;
	float spec_dot = smoothstep(0.14, 0.02, length(p - vec2(-0.52, -0.22))) * 0.35;
	float bounce = smoothstep(0.55, 0.95, r) * clamp((p.x + p.y) * 0.6, 0.0, 1.0) * 0.28;

	// Frost crystal streaks if frozen
	float frost_lines = 0.0;
	if (frozen_amount > 0.01) {
		frost_lines = smoothstep(0.7, 0.98, abs(sin(p.x * 9.0 + p.y * 6.0) * cos(p.y * 8.0 - p.x * 5.0))) * 0.35 * frozen_amount;
	}

	// Selection / Hint golden-white halo
	float halo = max(select_glow * 0.75, hint_pulse * (0.65 + 0.35 * sin(TIME * 6.0)));
	vec3 halo_col = mix(vec3(1.0), vec3(1.0, 0.84, 0.22), hint_pulse);

	vec3 final_rgb = mix(base_glass * (0.55 + 0.45 * normal.z), rim_tint, clamp(fresnel * 0.95 + edge_ring * 0.85, 0.0, 1.0));
	final_rgb += vec3(1.0) * (spec_main + spec_dot + frost_lines);
	final_rgb += rim_tint * bounce;
	final_rgb = mix(final_rgb, halo_col, clamp(halo * (fresnel * 0.8 + edge_ring * 1.1), 0.0, 1.0));

	// Alpha: translucent glass center (so stars shine through!) with dense crisp rim
	float center_alpha = mix(0.22, 0.68, max(max(stack_green, category_cyan), max(error_flash, frozen_amount * 0.75)));
	float alpha = clamp(center_alpha + fresnel * 0.64 + edge_ring * 0.55 + spec_main * 0.6 + halo * edge_ring * 0.5, 0.0, 0.96);

	COLOR = vec4(final_rgb, alpha * sphere_mask * drag_alpha);
}
