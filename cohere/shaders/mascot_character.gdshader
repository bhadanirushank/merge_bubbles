shader_type canvas_item;

uniform int species_id = 0; // 0..5 Ocean; 6..13 Fire; 14..21 Ice; 22..29 Heaven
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
uniform sampler2D part_mask : hint_default_black;
uniform float has_part_mask = 0.0;

void fragment() {
	vec2 uv = UV;
	float t = anim_time;
	float act = clamp(energy + reaction_amt * 0.85, 0.25, 2.2);
	vec3 pm = (has_part_mask > 0.5) ? texture(part_mask, uv).rgb : vec3(0.0);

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
		} else if (species_id == 6) {
			// Baby Fire Dragon: independent L/R wings flap + curved tail/flame sway + tiny horn/ear quiver
			float wing_band = smoothstep(0.42, 0.50, uv.y) * (1.0 - smoothstep(0.68, 0.78, uv.y));
			float wing_l = (1.0 - smoothstep(0.06, 0.30, uv.x)) * wing_band * edge_safe;
			float wing_r = smoothstep(0.64, 0.90, uv.x) * wing_band * edge_safe;
			float flap = sin(t * 3.4 * act);
			uv.y += flap * 0.018 * (wing_l + wing_r);
			uv.x += cos(t * 3.4 * act) * 0.008 * (wing_l - wing_r);
			float tail_m = smoothstep(0.66, 0.86, uv.x) * smoothstep(0.60, 0.82, uv.y) * edge_safe;
			uv.y += sin(t * 2.8 * act + uv.x * 8.0) * 0.015 * tail_m;
			uv.x += cos(t * 2.4 * act) * 0.009 * tail_m;
		} else if (species_id == 7) {
			// Magma Turtle: gentle front/back volcanic leg paddling + head nod + small tail wag
			float legs_m = smoothstep(0.58, 0.84, uv.y) * edge_safe;
			float phase_step = (uv.x < 0.45) ? 0.0 : 1.5;
			uv.y += sin(t * 2.3 * act + uv.x * 9.0 + phase_step) * 0.012 * legs_m;
			float head_m = (1.0 - smoothstep(0.42, 0.56, uv.x)) * (1.0 - smoothstep(0.48, 0.62, uv.y)) * edge_safe;
			uv.y += sin(t * 1.6 * act) * 0.007 * head_m;
			float stail_m = smoothstep(0.76, 0.90, uv.x) * smoothstep(0.54, 0.72, uv.y) * edge_safe;
			uv.y += sin(t * 3.2 * act) * 0.012 * stail_m;
		} else if (species_id == 8) {
			// Fire Salamander: feathery gill frills flutter + sinuous curving long tail + gentle paw bounce
			float gill_band = (1.0 - smoothstep(0.46, 0.56, uv.y)) * edge_safe;
			float gill_l = (1.0 - smoothstep(0.14, 0.30, uv.x)) * gill_band;
			float gill_r = smoothstep(0.56, 0.80, uv.x) * gill_band;
			uv.y += sin(t * 3.8 * act + uv.y * 16.0) * 0.014 * (gill_l + gill_r);
			uv.x += sin(t * 2.6 * act) * 0.008 * (gill_l - gill_r);
			float stail_m = smoothstep(0.68, 0.90, uv.x) * smoothstep(0.38, 0.82, uv.y) * edge_safe;
			uv.x += sin(t * 2.7 * act + uv.y * 10.0) * 0.016 * stail_m;
			uv.y += cos(t * 2.4 * act + uv.x * 8.0) * 0.012 * stail_m;
		} else if (species_id == 9) {
			// Baby Phoenix: graceful soaring wings flap + fiery crest feather shimmer + tail plume wave
			float wing_band = smoothstep(0.32, 0.44, uv.y) * (1.0 - smoothstep(0.72, 0.82, uv.y));
			float wing_l = (1.0 - smoothstep(0.10, 0.34, uv.x)) * wing_band * edge_safe;
			float wing_r = smoothstep(0.62, 0.88, uv.x) * wing_band * edge_safe;
			uv.y += sin(t * 3.8 * act + abs(uv.x - 0.48) * 5.0) * 0.021 * (wing_l + wing_r);
			uv.x += cos(t * 3.8 * act) * 0.007 * (wing_l - wing_r);
			float crest_m = (1.0 - smoothstep(0.20, 0.32, uv.y)) * smoothstep(0.36, 0.64, uv.x) * edge_safe;
			uv.x += sin(t * 3.0 * act + uv.y * 14.0) * 0.010 * crest_m;
			float ptail_m = smoothstep(0.62, 0.88, uv.x) * smoothstep(0.60, 0.84, uv.y) * edge_safe;
			uv.y += sin(t * 3.2 * act + uv.x * 9.0) * 0.014 * ptail_m;
		} else if (species_id == 10) {
			// Obsidian Wolf: playful ear twitch + gentle chest fur breathe + fluffy tail wag
			float ear_m = (1.0 - smoothstep(0.18, 0.30, uv.y)) * smoothstep(0.22, 0.40, uv.x) * (1.0 - smoothstep(0.62, 0.78, uv.x)) * edge_safe;
			float twitch = pow(max(0.0, sin(t * 1.9 * act)), 8.0);
			uv.y += twitch * 0.014 * ear_m;
			float wtail_m = smoothstep(0.68, 0.90, uv.x) * smoothstep(0.50, 0.82, uv.y) * edge_safe;
			uv.x += sin(t * 3.4 * act + uv.y * 6.0) * 0.018 * wtail_m;
			uv.y += cos(t * 3.4 * act) * 0.008 * wtail_m;
		} else if (species_id == 11) {
			// Fire Fox: tall pointed ear twitch + lush billowing flame-tail S-curve wave
			float ear_f = (1.0 - smoothstep(0.16, 0.28, uv.y)) * edge_safe;
			uv.y += pow(max(0.0, sin(t * 2.2 * act + uv.x * 3.0)), 6.0) * 0.013 * ear_f;
			float ftail_m = smoothstep(0.62, 0.88, uv.x) * smoothstep(0.42, 0.84, uv.y) * edge_safe;
			uv.x += sin(t * 2.9 * act + uv.y * 10.0) * 0.019 * ftail_m;
			uv.y += cos(t * 2.5 * act + uv.x * 7.0) * 0.011 * ftail_m;
		} else if (species_id == 12) {
			// Flame Lion: billowing golden-orange flame mane tufts + joyful tail flame wag
			float md = length((uv - vec2(0.46, 0.36)) * vec2(1.0, 1.06));
			float mane_m = smoothstep(0.14, 0.22, md) * (1.0 - smoothstep(0.28, 0.36, md)) * (1.0 - smoothstep(0.56, 0.68, uv.y)) * edge_safe;
			uv.x += sin(t * 3.1 * act + uv.y * 15.0) * 0.009 * mane_m;
			uv.y += cos(t * 2.7 * act + uv.x * 12.0) * 0.007 * mane_m;
			float ltail_m = smoothstep(0.70, 0.88, uv.x) * smoothstep(0.44, 0.72, uv.y) * edge_safe;
			uv.x += sin(t * 3.6 * act + uv.y * 8.0) * 0.016 * ltail_m;
		} else if (species_id == 13) {
			// Solar Bird: majestic slow wing glide + radiant sun-ray halo crest shimmer + twin ribbon tail wave
			float wing_band = smoothstep(0.28, 0.42, uv.y) * (1.0 - smoothstep(0.70, 0.82, uv.y));
			float wing_l = (1.0 - smoothstep(0.08, 0.32, uv.x)) * wing_band * edge_safe;
			float wing_r = smoothstep(0.60, 0.92, uv.x) * wing_band * edge_safe;
			uv.y += sin(t * 2.8 * act + abs(uv.x - 0.45) * 4.5) * 0.020 * (wing_l + wing_r);
			float halo_m = (1.0 - smoothstep(0.18, 0.32, uv.y)) * edge_safe;
			uv.x += sin(t * 2.4 * act + uv.y * 14.0) * 0.009 * halo_m;
			float rtail_m = smoothstep(0.60, 0.90, uv.x) * smoothstep(0.66, 0.90, uv.y) * edge_safe;
			uv.y += sin(t * 2.6 * act + uv.x * 10.0) * 0.015 * rtail_m;
		} else if (species_id == 14) {
			// Baby Penguin: playful small wing flaps + chubby belly tummy squish
			float pwing_band = smoothstep(0.42, 0.50, uv.y) * (1.0 - smoothstep(0.68, 0.78, uv.y));
			float pwing_l = (1.0 - smoothstep(0.14, 0.30, uv.x)) * pwing_band * edge_safe;
			float pwing_r = smoothstep(0.68, 0.84, uv.x) * pwing_band * edge_safe;
			uv.y += sin(t * 4.4 * act + abs(uv.x - 0.5) * 3.0) * 0.019 * (pwing_l + pwing_r);
			float belly_m = smoothstep(0.56, 0.82, uv.y) * (1.0 - smoothstep(0.24, 0.42, abs(uv.x - 0.5))) * edge_safe;
			uv.x += sin(t * 2.2 * act) * 0.008 * belly_m;
		} else if (species_id == 15) {
			// Arctic Fox: crisp white ear twitch + lush icy-tipped tail S-wave
			float af_ear = (1.0 - smoothstep(0.16, 0.30, uv.y)) * edge_safe;
			uv.y += pow(max(0.0, sin(t * 2.1 * act + uv.x * 3.4)), 7.0) * 0.013 * af_ear;
			float af_tail = smoothstep(0.62, 0.88, uv.x) * smoothstep(0.48, 0.86, uv.y) * edge_safe;
			uv.x += sin(t * 2.6 * act + uv.y * 9.0) * 0.018 * af_tail;
			uv.y += cos(t * 2.3 * act + uv.x * 7.0) * 0.010 * af_tail;
		} else if (species_id == 16) {
			// Seal Pup: cheerful front flipper clap/wave + hind tail flipper wag
			float sflip_m = smoothstep(0.60, 0.82, uv.y) * (1.0 - smoothstep(0.62, 0.74, uv.x)) * edge_safe;
			uv.y += sin(t * 3.6 * act + uv.x * 7.0) * 0.017 * sflip_m;
			float shind_m = smoothstep(0.70, 0.90, uv.x) * smoothstep(0.60, 0.82, uv.y) * edge_safe;
			uv.y += sin(t * 3.1 * act + uv.x * 8.0) * 0.015 * shind_m;
		} else if (species_id == 17) {
			// Snowy Owl Chick: soft fanned chevron wing flutter + gentle feather crest ripple
			float ow_band = smoothstep(0.32, 0.44, uv.y) * (1.0 - smoothstep(0.72, 0.82, uv.y));
			float ow_l = (1.0 - smoothstep(0.10, 0.30, uv.x)) * ow_band * edge_safe;
			float ow_r = smoothstep(0.66, 0.88, uv.x) * ow_band * edge_safe;
			uv.y += sin(t * 3.4 * act + abs(uv.x - 0.46) * 4.0) * 0.018 * (ow_l + ow_r);
			float otail_m = smoothstep(0.70, 0.88, uv.y) * smoothstep(0.48, 0.76, uv.x) * edge_safe;
			uv.x += sin(t * 2.4 * act + uv.y * 12.0) * 0.008 * otail_m;
		} else if (species_id == 18) {
			// Baby Reindeer: cute ear wiggle + cream tail wag + cozy chest scarf bounce
			float re_ear = smoothstep(0.14, 0.24, uv.y) * (1.0 - smoothstep(0.32, 0.40, uv.y)) * smoothstep(0.18, 0.34, abs(uv.x - 0.48)) * edge_safe;
			uv.y += sin(t * 2.6 * act + uv.x * 5.0) * 0.012 * re_ear;
			float rtail_f = smoothstep(0.68, 0.84, uv.x) * smoothstep(0.62, 0.82, uv.y) * edge_safe;
			uv.x += sin(t * 4.2 * act + uv.y * 9.0) * 0.016 * rtail_f;
			float ruff_m = smoothstep(0.54, 0.70, uv.y) * (1.0 - smoothstep(0.28, 0.44, abs(uv.x - 0.48))) * edge_safe;
			uv.y += sin(t * 2.4 * act) * 0.006 * ruff_m;
		} else if (species_id == 19) {
			// Arctic Hare: floppy tall ear perk + fluffy cotton-tail bounce + whisker twitch
			float h_ears = (1.0 - smoothstep(0.26, 0.40, uv.y)) * smoothstep(0.28, 0.42, uv.x) * (1.0 - smoothstep(0.70, 0.86, uv.x)) * edge_safe;
			uv.x += sin(t * 3.1 * act + uv.y * 5.0) * 0.015 * h_ears;
			uv.y += cos(t * 2.5 * act) * 0.008 * h_ears;
			float h_tail = smoothstep(0.62, 0.80, uv.y) * smoothstep(0.18, 0.30, uv.x) * (1.0 - smoothstep(0.32, 0.44, uv.x)) * edge_safe;
			uv.y += sin(t * 4.0 * act) * 0.012 * h_tail;
		} else if (species_id == 20) {
			// Polar Bear Cub: round ear wiggle + cozy blue scarf tail sway + chubby paw wave
			float pb_ear = smoothstep(0.10, 0.24, uv.y) * (1.0 - smoothstep(0.24, 0.34, uv.y)) * smoothstep(0.14, 0.28, abs(uv.x - 0.48)) * edge_safe;
			uv.y += sin(t * 2.8 * act + uv.x * 6.0) * 0.011 * pb_ear;
			float scarf_w = smoothstep(0.42, 0.72, uv.y) * smoothstep(0.60, 0.84, uv.x) * edge_safe;
			uv.x += sin(t * 2.3 * act + uv.y * 7.0) * 0.015 * scarf_w;
			float paw_l = smoothstep(0.48, 0.74, uv.y) * (1.0 - smoothstep(0.22, 0.36, uv.x)) * edge_safe;
			uv.y += sin(t * 3.3 * act) * 0.014 * paw_l;
		} else if (species_id == 21) {
			// Woolly Mammoth Calf: playful trunk sway + big warm ear flap + shaggy winter coat ripple
			float m_trunk = smoothstep(0.42, 0.70, uv.y) * smoothstep(0.58, 0.84, uv.x) * edge_safe;
			uv.y += sin(t * 2.9 * act + uv.x * 5.0) * 0.018 * m_trunk;
			uv.x += cos(t * 2.2 * act) * 0.011 * m_trunk;
			float m_ear = smoothstep(0.24, 0.56, uv.y) * (1.0 - smoothstep(0.22, 0.42, uv.x)) * edge_safe;
			uv.x += sin(t * 2.4 * act + uv.y * 5.0) * 0.014 * m_ear;
			float fur_rim = smoothstep(0.62, 0.84, uv.y) * edge_safe;
			uv.y += sin(t * 3.0 * act + uv.x * 10.0) * 0.005 * fur_rim;
		} else if (species_id == 22) {
			// Angel Bunny: soft ear bounce + gentle halo hover + tiny angel wing flutter
			float halo_m = (1.0 - smoothstep(0.10, 0.16, uv.y)) * edge_safe;
			uv.y += sin(t * 2.2 * act) * 0.009 * halo_m;
			float ear_m = smoothstep(0.14, 0.24, uv.y) * (1.0 - smoothstep(0.32, 0.40, uv.y)) * edge_safe;
			uv.x += sin(t * 2.9 * act + uv.y * 6.0) * 0.013 * ear_m;
			uv.y += cos(t * 2.6 * act) * 0.007 * ear_m;
			float bwing_band = smoothstep(0.46, 0.56, uv.y) * (1.0 - smoothstep(0.70, 0.78, uv.y));
			float bwing = (1.0 - smoothstep(0.18, 0.34, uv.x) + smoothstep(0.60, 0.82, uv.x)) * bwing_band * edge_safe;
			uv.y += sin(t * 4.8 * act + abs(uv.x - 0.48) * 5.0) * 0.015 * clamp(bwing, 0.0, 1.0);
		} else if (species_id == 23) {
			// Baby Pegasus: feathered wing flap + flowing golden mane/tail lock sway
			float pwing_band = smoothstep(0.24, 0.36, uv.y) * (1.0 - smoothstep(0.60, 0.72, uv.y));
			float pwing = clamp((1.0 - smoothstep(0.12, 0.30, uv.x)) + smoothstep(0.56, 0.88, uv.x), 0.0, 1.0) * pwing_band * edge_safe;
			uv.y += sin(t * 3.8 * act + abs(uv.x - 0.44) * 4.5) * 0.020 * pwing;
			uv.x += cos(t * 3.8 * act) * 0.006 * pwing * sign(uv.x - 0.44);
			float gtail_m = smoothstep(0.56, 0.82, uv.y) * smoothstep(0.68, 0.88, uv.x) * edge_safe;
			uv.x += sin(t * 2.6 * act + uv.y * 8.0) * 0.016 * gtail_m;
		} else if (species_id == 24) {
			// Celestial Unicorn: pastel rainbow mane flow + happy curly tail sway
			float rmane_m = smoothstep(0.20, 0.58, uv.y) * smoothstep(0.52, 0.76, uv.x) * edge_safe;
			uv.x += sin(t * 2.4 * act + uv.y * 10.0) * 0.014 * rmane_m;
			uv.y += cos(t * 2.1 * act + uv.x * 7.0) * 0.008 * rmane_m;
			float utail_m = smoothstep(0.60, 0.86, uv.y) * smoothstep(0.66, 0.88, uv.x) * edge_safe;
			uv.x += sin(t * 3.0 * act + uv.y * 8.0) * 0.018 * utail_m;
		} else if (species_id == 25) {
			// Divine Swan: graceful lifted feather-wing flutter + soft lotus tiara/crest glide
			float swing_band = smoothstep(0.36, 0.48, uv.y) * (1.0 - smoothstep(0.72, 0.82, uv.y));
			float swing = clamp((1.0 - smoothstep(0.10, 0.34, uv.x)) + smoothstep(0.60, 0.88, uv.x), 0.0, 1.0) * swing_band * edge_safe;
			uv.y += sin(t * 3.0 * act + abs(uv.x - 0.48) * 4.2) * 0.019 * swing;
			float head_crest = (1.0 - smoothstep(0.18, 0.32, uv.y)) * edge_safe;
			uv.x += sin(t * 1.6 * act) * 0.008 * head_crest;
		} else if (species_id == 26) {
			// Moonlight Kitten: independent ear flicks + smooth curling fluffy tail wave + playful paw lift
			float ear_flick = pow(max(0.0, sin(t * 2.2 * act + uv.x * 3.4)), 6.0);
			uv.y += ear_flick * 0.014 * pm.r * edge_safe;
			uv.x += sin(t * 2.6 * act + uv.y * 8.0) * 0.018 * pm.b * edge_safe;
			uv.y += cos(t * 2.2 * act + uv.x * 6.0) * 0.009 * pm.b * edge_safe;
			uv.y -= abs(sin(t * 2.8 * act + uv.x * 4.0)) * 0.009 * pm.g * edge_safe;
		} else if (species_id == 27) {
			// Rainbow Peacock: delicate golden crest bob + wing/tuft bounce (fan layer handles broad radial spread!)
			uv.x += sin(t * 2.8 * act + uv.y * 12.0) * 0.010 * pm.r * edge_safe;
			uv.y += sin(t * 3.2 * act + uv.x * 8.0) * 0.011 * pm.b * edge_safe;
			// When rendered as unified texture (win/sad), fan mask ripples gracefully too
			vec2 from_base = uv - vec2(0.46, 0.58);
			uv += from_base * sin(t * 2.4 * act + length(from_base) * 8.0) * 0.012 * pm.g * edge_safe;
		} else if (species_id == 28) {
			// Golden Deer: graceful ear/antler flick + cute tail wag + subtle hoof step
			float deer_ear = pow(max(0.0, sin(t * 2.0 * act + uv.x * 3.8)), 7.0);
			uv.y += deer_ear * 0.012 * pm.r * edge_safe;
			uv.x += sin(t * 3.8 * act + uv.y * 10.0) * 0.015 * pm.b * edge_safe;
			uv.y -= max(0.0, sin(t * 2.5 * act + uv.x * 6.0)) * 0.009 * pm.g * edge_safe;
		} else if (species_id == 29) {
			// Celestial Griffin: strong wing spread & feather flutter + ear tuft quiver + lion tail sway
			float g_side = (uv.x < 0.44) ? -1.0 : 1.0;
			float flap_g = sin(t * 3.4 * act + abs(uv.x - 0.44) * 3.5);
			uv.y += flap_g * 0.022 * pm.g * edge_safe;
			uv.x += cos(t * 3.4 * act) * 0.008 * g_side * pm.g * edge_safe;
			uv.y += sin(t * 2.5 * act) * 0.010 * pm.r * edge_safe;
			uv.x += sin(t * 2.9 * act + uv.y * 8.0) * 0.018 * pm.b * edge_safe;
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
		} else if (species_id == 6) {
			// Dragon tail flame pulse + subtle warm golden breath sparkle near muzzle during reaction
			float fl_d = length(uv - vec2(0.805, 0.705));
			float tail_glow = exp(-fl_d * 18.0) * (0.16 + 0.14 * sin(t * 5.2) + reaction_amt * 0.25);
			rgb += vec3(1.0, 0.78, 0.28) * tail_glow;
			if (reaction_amt > 0.05) {
				float muz_d = length(uv - vec2(0.45, 0.47));
				rgb += vec3(1.0, 0.62, 0.16) * exp(-muz_d * 11.0) * reaction_amt * 0.28;
			}
		} else if (species_id == 7) {
			// Magma Turtle: glowing shell fissures breathe slowly in molten amber-orange
			float sh_m = smoothstep(0.46, 0.80, uv.x) * smoothstep(0.28, 0.72, uv.y);
			float hot_seam = smoothstep(0.45, 0.85, rgb.r - rgb.b) * smoothstep(0.25, 0.65, rgb.g);
			float pulse = 0.5 + 0.5 * sin(t * 1.9 + uv.y * 5.0);
			rgb += vec3(1.0, 0.56, 0.12) * sh_m * hot_seam * (0.12 + 0.20 * pulse + reaction_amt * 0.22);
		} else if (species_id == 8) {
			// Fire Salamander: soft bioluminescent coral-gold flank & cheek marking pulse
			float flank = smoothstep(0.48, 0.82, uv.y) * smoothstep(0.18, 0.45, abs(uv.x - 0.45));
			float coral_dot = smoothstep(0.15, 0.45, rgb.r - rgb.g * 0.55 - rgb.b);
			float glow_m = 0.5 + 0.5 * sin(t * 2.2 + uv.x * 6.0);
			rgb += vec3(1.0, 0.48, 0.22) * flank * coral_dot * (0.10 + 0.16 * glow_m);
		} else if (species_id == 9) {
			// Baby Phoenix: warm golden wingtip & crown flame pulse
			float flame_gold = smoothstep(0.28, 0.65, rgb.r - rgb.b) * smoothstep(0.45, 0.85, rgb.g);
			float crest_or_tips = max(1.0 - smoothstep(0.18, 0.34, uv.y), smoothstep(0.68, 0.92, abs(uv.x - 0.5) * 2.0));
			float pulse = 0.5 + 0.5 * sin(t * 3.0 + uv.y * 6.0);
			rgb += vec3(1.0, 0.72, 0.22) * flame_gold * crest_or_tips * (0.08 + 0.14 * pulse + reaction_amt * 0.22);
		} else if (species_id == 10) {
			// Obsidian Wolf: molten-amber markings on forehead, cheeks, paws & ember tail tip breathe brightly
			float amber_rune = smoothstep(0.28, 0.62, rgb.r - rgb.b) * smoothstep(0.15, 0.55, rgb.g);
			float pulse = 0.5 + 0.5 * sin(t * 2.1 + uv.y * 4.5);
			rgb += vec3(1.0, 0.60, 0.14) * amber_rune * (0.12 + 0.22 * pulse + reaction_amt * 0.28);
		} else if (species_id == 11) {
			// Fire Fox: luminous golden flame-tip tail glow & warm fur rim
			float ftd = length(uv - vec2(0.75, 0.56));
			float tail_glow = exp(-ftd * 10.5) * (0.14 + 0.14 * sin(t * 3.2) + reaction_amt * 0.24);
			rgb += vec3(1.0, 0.74, 0.26) * tail_glow;
		} else if (species_id == 12) {
			// Flame Lion: radiant flame-tuft mane + tail tip ember pulse
			float hot_fur = smoothstep(0.32, 0.70, rgb.r - rgb.b);
			float tail_d = length(uv - vec2(0.80, 0.54));
			float pulse = 0.5 + 0.5 * sin(t * 2.6 + uv.y * 5.0);
			rgb += vec3(1.0, 0.58, 0.18) * (hot_fur * (0.05 + 0.08 * pulse) + exp(-tail_d * 15.0) * (0.16 + reaction_amt * 0.24));
		} else if (species_id == 13) {
			// Solar Bird: radiant sunlight shimmer along golden halo crest & sunlit wing highlights
			float sun_hi = smoothstep(0.68, 0.96, rgb.r) * smoothstep(0.55, 0.90, rgb.g);
			float pulse = 0.5 + 0.5 * sin(t * 2.0 + uv.x * 5.0);
			rgb += vec3(1.0, 0.88, 0.45) * sun_hi * (0.07 + 0.11 * pulse + reaction_amt * 0.20);
		} else if (species_id >= 14 && species_id <= 21) {
			// Ice Kingdom animals: crisp icy crystal frost sheen & reaction aurora glow
			float frost_pulse = 0.5 + 0.5 * sin(t * 1.9 + uv.y * 5.0);
			float rim = smoothstep(0.72, 0.98, dot(rgb, vec3(0.3, 0.5, 0.2)));
			rgb += glow_color.rgb * rim * (0.04 + 0.06 * frost_pulse + reaction_amt * 0.14);
			if (species_id == 18) {
				// Baby Reindeer shiny berry-red nose warm sparkle
				float nd = length(uv - vec2(0.48, 0.46));
				rgb += vec3(1.0, 0.36, 0.36) * exp(-nd * 22.0) * (0.08 + 0.10 * sin(t * 2.5) + reaction_amt * 0.24);
			}
		} else if (species_id >= 22 && species_id <= 25) {
			// Heaven Kingdom animals: soft celestial pearl-gold sheen & species glow pulses
			float h_pulse = 0.5 + 0.5 * sin(t * 2.0 + uv.y * 4.0);
			rgb += glow_color.rgb * smoothstep(0.76, 0.98, rgb.r) * (0.03 + 0.05 * h_pulse + reaction_amt * 0.12);
			if (species_id == 22) {
				// Angel Bunny warm golden halo radiance
				float halo_d = length((uv - vec2(0.49, 0.11)) * vec2(1.0, 2.2));
				rgb += vec3(1.0, 0.88, 0.42) * exp(-halo_d * 10.0) * (0.14 + 0.14 * sin(t * 2.4) + reaction_amt * 0.25);
			} else if (species_id == 23) {
				// Baby Pegasus golden mane & wingtip heavenly glow
				float wing_gold = smoothstep(0.62, 0.90, rgb.r) * smoothstep(0.10, 0.32, rgb.r - rgb.b);
				rgb += vec3(1.0, 0.86, 0.44) * wing_gold * (0.08 + 0.12 * sin(t * 2.5) + reaction_amt * 0.22);
			} else if (species_id == 24) {
				// Celestial Unicorn glowing golden spiral horn pulse
				float horn_d = length(uv - vec2(0.39, 0.19));
				rgb += vec3(1.0, 0.86, 0.36) * exp(-horn_d * 14.0) * (0.18 + 0.18 * sin(t * 3.1) + reaction_amt * 0.34);
			} else if (species_id == 25) {
				// Divine Swan rose-gold lotus tiara & luminous pink lotus collar pulse
				float lotus_band = smoothstep(0.48, 0.58, uv.y) * (1.0 - smoothstep(0.68, 0.76, uv.y)) * smoothstep(0.28, 0.64, uv.x);
				float tiara_d = length(uv - vec2(0.51, 0.16));
				float tiara_glow = exp(-tiara_d * 15.0) * (0.12 + 0.10 * sin(t * 2.2));
				rgb += vec3(1.0, 0.76, 0.86) * (lotus_band * (0.08 + 0.10 * sin(t * 2.6)) + reaction_amt * 0.16);
				rgb += vec3(1.0, 0.85, 0.65) * tiara_glow;
			}
		} else if (species_id >= 26 && species_id <= 29) {
			float c_pulse = 0.5 + 0.5 * sin(t * 2.1 + uv.y * 4.5);
			rgb += glow_color.rgb * smoothstep(0.75, 0.98, rgb.r) * (0.03 + 0.05 * c_pulse + reaction_amt * 0.12);
			if (species_id == 26) {
				// Moonlight Kitten golden crescent forehead gem glow + silver moon rim
				float moon_d = length(uv - vec2(0.398, 0.218));
				float moon_gold = smoothstep(0.08, 0.30, rgb.r - rgb.b);
				rgb += vec3(1.0, 0.90, 0.52) * exp(-moon_d * 15.0) * (0.16 + 0.18 * sin(t * 2.5) + reaction_amt * 0.30 + moon_gold * 0.14);
			} else if (species_id == 27) {
				// Rainbow Peacock pastel feather shimmer wave across fan
				float wave = 0.5 + 0.5 * sin(uv.x * 12.0 - uv.y * 8.0 + t * 2.8);
				vec3 prism = mix(vec3(1.0, 0.76, 0.92), vec3(0.66, 0.96, 1.0), wave);
				rgb += prism * pm.g * (0.05 + 0.09 * wave + reaction_amt * 0.16);
			} else if (species_id == 28) {
				// Golden Deer antler glow pulse + warm constellation spots shimmer
				float gold_ant = smoothstep(0.16, 0.46, rgb.r - rgb.b);
				rgb += vec3(1.0, 0.86, 0.36) * pm.r * gold_ant * (0.12 + 0.16 * sin(t * 2.4) + reaction_amt * 0.26);
				float const_band = smoothstep(0.46, 0.76, uv.y) * smoothstep(0.46, 0.72, uv.x);
				float fh_spot = exp(-length(uv - vec2(0.395, 0.285)) * 18.0);
				rgb += vec3(1.0, 0.90, 0.52) * gold_ant * (const_band * 0.22 + fh_spot * 0.28) * (0.65 + 0.35 * sin(t * 3.0));
			} else if (species_id == 29) {
				// Celestial Griffin golden chest plumage & wingtip radiance
				float gr_gold = smoothstep(0.14, 0.42, rgb.r - rgb.b) * smoothstep(0.58, 0.92, rgb.r);
				rgb += vec3(1.0, 0.86, 0.42) * gr_gold * (0.08 + 0.12 * sin(t * 2.6) + reaction_amt * 0.25 + pm.g * 0.08);
			}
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
