shader_type canvas_item;

uniform int species_id = 0; // 0=octopus, 1=turtle, 2=jellyfish, 3=clownfish, 4=seahorse, 5=anglerfish
uniform float anim_time = 0.0;
uniform float energy = 1.0;
uniform float blink_amt : hint_range(0.0, 1.0) = 0.0;
uniform float reaction_amt : hint_range(0.0, 1.0) = 0.0;
uniform int pose_mode = 0; // 0=idle/home, 1=win, 2=sad, 3=sleep
uniform vec2 eye_l = vec2(0.35, 0.45);
uniform vec2 eye_r = vec2(0.55, 0.45);
uniform float eye_rad = 0.082;
uniform vec4 lid_color : source_color = vec4(0.45, 0.85, 0.88, 1.0);
uniform vec4 glow_color : source_color = vec4(0.26, 0.85, 0.82, 1.0);

void fragment() {
	vec2 uv = UV;
	float t = anim_time;
	float act = clamp(energy + reaction_amt * 0.85, 0.25, 2.2);

	// Soft secondary-motion UV deformations customized per marine species
	// Zero clipping near sprite edges thanks to edge fade factor.
	float edge_safe = smoothstep(0.02, 0.14, uv.x) * smoothstep(0.98, 0.86, uv.x)
	                * smoothstep(0.02, 0.14, uv.y) * smoothstep(0.98, 0.86, uv.y);

	if (pose_mode != 3) {
		if (species_id == 0) {
			// Octopus: rhythmic undulating bottom tentacles
			float tent_mask = smoothstep(0.56, 0.88, uv.y) * edge_safe;
			uv.x += sin(t * 2.4 * act + uv.y * 12.0 + uv.x * 5.0) * 0.011 * tent_mask;
			uv.y += cos(t * 2.1 * act + uv.x * 14.0) * 0.008 * tent_mask;
		} else if (species_id == 1) {
			// Sea Turtle: alternating front/back flipper paddling motion + calm tilt
			float flip_mask = smoothstep(0.48, 0.78, uv.y) * smoothstep(0.10, 0.36, abs(uv.x - 0.5)) * edge_safe;
			float side_s = (uv.x < 0.5) ? 1.0 : -1.0;
			uv.y += sin(t * 2.2 * act + side_s * 0.85) * 0.016 * flip_mask;
			uv.x += cos(t * 2.2 * act) * 0.008 * flip_mask;
		} else if (species_id == 2) {
			// Jellyfish: bell contraction/expansion + multi-phase flowing tentacles
			float bell_mask = (1.0 - smoothstep(0.42, 0.58, uv.y)) * edge_safe;
			float contract = sin(t * 2.1 * act) * 0.016;
			vec2 from_bell = uv - vec2(0.5, 0.30);
			uv += from_bell * vec2(-contract * 1.4, contract * 1.1) * bell_mask;
			float tail_mask = smoothstep(0.52, 0.86, uv.y) * edge_safe;
			uv.x += sin(t * 2.7 * act + uv.y * 16.0 + uv.x * 9.0) * 0.018 * tail_mask;
			uv.y += cos(t * 2.3 * act + uv.x * 11.0) * 0.010 * tail_mask;
		} else if (species_id == 3) {
			// Clownfish: brisk tail-fin wag + side fin flutter
			float tail_mask = smoothstep(0.54, 0.90, uv.x) * edge_safe;
			uv.y += sin(t * 4.4 * act + uv.x * 10.0) * 0.020 * tail_mask;
			float fin_mask = smoothstep(0.46, 0.82, uv.y) * (1.0 - smoothstep(0.52, 0.72, uv.x)) * edge_safe;
			uv.y += sin(t * 5.2 * act + uv.x * 12.0) * 0.010 * fin_mask;
		} else if (species_id == 4) {
			// Seahorse: fast dorsal fin flutter (back/right) + gentle tail coil pulse (bottom)
			float dorsal_mask = smoothstep(0.48, 0.72, uv.x) * (1.0 - smoothstep(0.58, 0.74, uv.y)) * edge_safe;
			uv.x += sin(t * 7.8 * act + uv.y * 24.0) * 0.009 * dorsal_mask;
			float curl_mask = smoothstep(0.68, 0.92, uv.y) * edge_safe;
			uv.x += sin(t * 1.9 * act) * 0.012 * curl_mask;
			uv.y += cos(t * 1.9 * act) * 0.010 * curl_mask;
		} else if (species_id == 5) {
			// Anglerfish: smooth curving esca antenna swing + small fin flutter
			float lure_mask = (1.0 - smoothstep(0.32, 0.48, uv.y)) * (1.0 - smoothstep(0.44, 0.62, uv.x)) * edge_safe;
			uv.x += sin(t * 2.0 * act) * 0.017 * lure_mask;
			uv.y += cos(t * 2.4 * act) * 0.012 * lure_mask;
			float pfin_mask = smoothstep(0.54, 0.82, uv.y) * edge_safe;
			uv.y += sin(t * 3.8 * act + uv.x * 12.0) * 0.009 * pfin_mask;
		}
	}

	vec4 tex = texture(TEXTURE, clamp(uv, vec2(0.001), vec2(0.999)));
	vec3 rgb = tex.rgb;
	float alpha = tex.a;

	// Live species glowing aura & highlights
	if (alpha > 0.02) {
		if (species_id == 2) {
			// Soft Jellyfish internal bioluminescence pulse near lower bell
			float pulse = 0.5 + 0.5 * sin(t * 2.1);
			float rim_b = smoothstep(0.30, 0.56, uv.y) * (1.0 - smoothstep(0.56, 0.72, uv.y));
			rgb += glow_color.rgb * rim_b * (0.06 + 0.08 * pulse);
		} else if (species_id == 5) {
			// Soft Anglerfish esca orb warm glow (non-flashing gentle breathe)
			float pulse = 0.55 + 0.45 * sin(t * 2.2);
			float ld = length(uv - vec2(0.18, 0.30));
			float orb_glow = exp(-ld * 14.0) * (0.18 + 0.16 * pulse + reaction_amt * 0.25);
			rgb += vec3(0.42, 0.96, 1.0) * orb_glow;
		} else if (species_id == 1 && pose_mode != 2) {
			// Turtle golden Atlantis shell soft sheen
			float shimmer = smoothstep(0.50, 0.85, uv.x) * (0.5 + 0.5 * sin(t * 1.6 + uv.y * 6.0));
			rgb += vec3(1.0, 0.86, 0.48) * shimmer * 0.05;
		} else if (species_id == 4) {
			// Seahorse pearlescent shimmer
			float pearly = 0.5 + 0.5 * sin(uv.y * 10.0 - t * 2.2);
			rgb += vec3(1.0, 0.88, 0.96) * pearly * 0.04;
		}
	}

	// Natural real-time Blink eyelid sweep (never triggers on sleep bubble pose)
	if (blink_amt > 0.02 && pose_mode != 3 && alpha > 0.15) {
		for (int e = 0; e < 2; e++) {
			vec2 ec = (e == 0) ? eye_l : eye_r;
			float d = length((uv - ec) * vec2(1.0, 0.96));
			float open_top = ec.y - eye_rad + eye_rad * 1.95 * blink_amt;
			float in_eye = 1.0 - smoothstep(eye_rad * 0.86, eye_rad * 1.12, d);
			float above_curtain = 1.0 - smoothstep(open_top - 0.015, open_top + 0.012, uv.y);
			float lid_m = in_eye * above_curtain * smoothstep(0.05, 0.25, blink_amt);
			rgb = mix(rgb, lid_color.rgb, lid_m * 0.92);
			float lash_line = (1.0 - smoothstep(0.003, 0.009, abs(uv.y - open_top))) * in_eye * smoothstep(0.55, 0.95, blink_amt);
			rgb = mix(rgb, vec3(0.10, 0.17, 0.26), lash_line * 0.88);
		}
	}

	// Celebration or Happy warm sparkle boost
	if (pose_mode == 1 || reaction_amt > 0.05) {
		rgb += glow_color.rgb * (0.04 + reaction_amt * 0.08) * alpha;
	}

	COLOR = vec4(clamp(rgb, 0.0, 1.0), alpha);
}
