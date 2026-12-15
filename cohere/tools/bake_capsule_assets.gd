extends SceneTree

## OpenGL 3.3 PBR 3D Heightfield & Ray-Lit Texture Baker for Elemental Mystery Capsules.
## Produces crisp 512x512 transparent RGBA sprites (supersampled 2x via 512x512 render):
## - Ocean:  capsule_ocean_shell.png       (Mystery Seashell — iridescent nacre & gold clasp)
## - Fire:   capsule_fire_phoenix_egg.png  (Phoenix Egg — crimson phoenix scales & molten gold filigree)
## - Ice:    capsule_ice_crystal.png       (Frozen Crystal — faceted sapphire crystal geode & silver trim)
## - Heaven: capsule_heaven_lotus.png      (Celestial Lotus — layered pearl petals & golden radiance)
## Hot-swappable with external 3D renders once image-generator quota resets.

const SHADER_CAPSULE_BAKER := """
shader_type canvas_item;
uniform int kingdom_id = 0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float sd_ellipse(vec2 p, vec2 ab) {
	vec2 pn = p / ab;
	return (length(pn) - 1.0) * min(ab.x, ab.y);
}

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_petal(vec2 p, float w, float h_len, float tip_sharp) {
	vec2 q = vec2(abs(p.x), p.y);
	float y_n = clamp((q.y + h_len * 0.5) / h_len, 0.0, 1.0);
	float profile_w = w * sin(pow(y_n, tip_sharp) * 3.14159265);
	float dx = q.x - profile_w;
	float dy = abs(q.y) - h_len * 0.48;
	vec2 d_box = max(vec2(dx, dy), 0.0);
	return length(d_box) + min(max(dx, dy), 0.0);
}

vec2 rot2(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

// Returns vec2(signed_dist, relief_height) for each kingdom capsule
vec2 eval_capsule(vec2 p, int kid) {
	if (kid == 0) {
		// OCEAN: Sculpted Scallop Mystery Seashell with fluted fan lobes, hinge ears, and clasped seam
		vec2 q = p + vec2(0.0, 0.06);
		float ang = atan(q.x, q.y + 0.44);
		float rad = length(q - vec2(0.0, -0.36));
		float scallop_edge = 0.032 * cos(ang * 11.0) * smoothstep(0.28, 0.76, rad);
		float shell_body = sd_ellipse(p - vec2(0.0, 0.08), vec2(0.76, 0.60)) + scallop_edge;
		float hinge = sd_rounded_box(p - vec2(0.0, -0.50), vec2(0.26, 0.12), 0.06);
		float ear_wings = sd_ellipse(vec2(abs(p.x) - 0.28, p.y + 0.46), vec2(0.18, 0.095));
		float d = smin(shell_body, smin(hinge, ear_wings, 0.05), 0.06);

		float dome = sqrt(max(1.0 - clamp(length((p - vec2(0.0, 0.04)) / vec2(0.79, 0.66)), 0.0, 1.0), 0.0));
		float ribs = 0.135 * pow(0.5 + 0.5 * cos(ang * 11.0), 1.3) * smoothstep(0.10, 0.65, rad) * smoothstep(0.0, 0.16, -d);
		float clasp_seam = exp(-pow((p.y + 0.14 - 0.07 * cos(p.x * 2.8)) / 0.036, 2.0));
		float clasp_boss = smoothstep(0.14, 0.02, length(p - vec2(0.0, -0.07))) * 0.18;
		float h = clamp(dome * 0.74 + ribs - clasp_seam * 0.14 + clasp_boss + smoothstep(0.0, 0.14, -d) * 0.22, 0.0, 1.30);
		return vec2(d, h);
	} else if (kid == 1) {
		// FIRE: Upright Ornate Phoenix Egg with pointed overlapping scales & sculpted gold bands
		vec2 ep = p - vec2(0.0, -0.02);
		float taper = clamp(1.0 - ep.y * 0.29, 0.65, 1.18);
		float d = (length(vec2(ep.x / (0.60 * taper), ep.y / 0.78)) - 1.0) * 0.56;
		float dome = sqrt(max(1.0 - clamp(length(vec2(ep.x / (0.62 * taper), ep.y / 0.80)), 0.0, 1.0), 0.0));
		// Pointed overlapping diamond phoenix plumage scales
		vec2 suv = vec2(ep.x * 6.0 / taper, ep.y * 5.6);
		float row = floor(suv.y);
		suv.x += mod(row, 2.0) * 0.5;
		vec2 sf = fract(suv) - 0.5;
		float diamond_d = abs(sf.x) * 1.15 + abs(sf.y + 0.08) * 0.95;
		float scale_shield = smoothstep(0.58, 0.16, diamond_d) * (0.45 + 0.55 * clamp(-sf.y * 1.9, 0.0, 1.0));
		float gold_band = exp(-pow((ep.y + 0.04 + 0.09 * cos(ep.x * 4.4)) / 0.046, 2.0)) * 0.16;
		float crown_filigree = exp(-pow((ep.y - 0.43 - 0.06 * cos(ep.x * 7.5)) / 0.036, 2.0)) * 0.13;
		float h = clamp(dome * 0.78 + scale_shield * 0.12 + gold_band + crown_filigree, 0.0, 1.30);
		return vec2(d, h);
	} else if (kid == 2) {
		// ICE: Faceted Translucent Glacial Sapphire Crystal Spire & Geode Cluster
		vec2 p_main = p - vec2(0.0, 0.02);
		float apx = abs(p_main.x);
		float apy = abs(p_main.y);
		float main_gem = max(apx * 0.92 + apy * 0.54, apx * 1.05 - 0.12) - 0.56;
		main_gem = max(main_gem, apy * 0.85 - 0.68);
		float left_shard = sd_rounded_box(rot2(p - vec2(-0.34, -0.10), 0.36), vec2(0.22, 0.42), 0.04);
		float right_shard = sd_rounded_box(rot2(p - vec2(0.34, -0.10), -0.36), vec2(0.22, 0.42), 0.04);
		float top_tip = sd_petal(p - vec2(0.0, 0.14), 0.50, 1.24, 0.72);
		float d = min(min(main_gem, top_tip), min(left_shard, right_shard));
		d = smin(d, sd_rounded_box(p - vec2(0.0, -0.06), vec2(0.48, 0.54), 0.14), 0.04);

		float ang = atan(p.x, p.y);
		float facet_step = floor((ang + 3.14159265) / 0.5236) * 0.5236;
		float facet_slope = 0.24 * (0.5 + 0.5 * cos(ang * 6.0));
		float center_ridge = clamp(1.0 - length(p * vec2(1.2, 0.95)) / 0.78, 0.0, 1.0);
		float bezel = exp(-pow(abs(length(p * vec2(1.05, 1.0)) - 0.50) / 0.045, 2.0)) * 0.14;
		float h = clamp(smoothstep(0.0, 0.20, -d) * 0.55 + center_ridge * 0.42 + facet_slope + bezel + 0.04 * sin(facet_step * 3.0), 0.0, 1.30);
		return vec2(d, h);
	} else {
		// HEAVEN: Sculpted Celestial Lotus Bud with crisp layered golden-trimmed petals
		float c_bud = sd_petal(p - vec2(0.0, 0.10), 0.34, 1.12, 0.78);
		float m_left = sd_petal(rot2(p - vec2(-0.24, 0.00), 0.32), 0.30, 0.96, 0.82);
		float m_right = sd_petal(rot2(p - vec2(0.24, 0.00), -0.32), 0.30, 0.96, 0.82);
		float o_left = sd_petal(rot2(p - vec2(-0.42, -0.14), 0.62), 0.28, 0.82, 0.85);
		float o_right = sd_petal(rot2(p - vec2(0.42, -0.14), -0.62), 0.28, 0.82, 0.85);
		float base_cup = sd_ellipse(p - vec2(0.0, -0.34), vec2(0.58, 0.26));
		float d = min(c_bud, min(min(m_left, m_right), min(min(o_left, o_right), base_cup)));

		float h_c = smoothstep(0.0, 0.16, -c_bud) * 0.86;
		float h_m = smoothstep(0.0, 0.15, -min(m_left, m_right)) * 0.68;
		float h_o = smoothstep(0.0, 0.14, -min(o_left, o_right)) * 0.52;
		float h_b = smoothstep(0.0, 0.14, -base_cup) * 0.48;
		float seam = exp(-abs(c_bud) * 24.0) * 0.10 + exp(-abs(min(m_left, m_right)) * 22.0) * 0.08;
		float h = clamp(max(max(h_c, h_m), max(h_o, h_b)) + seam, 0.0, 1.30);
		return vec2(d, h);
	}
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p.y = -p.y;

	vec2 res = eval_capsule(p, kingdom_id);
	float d = res.x;
	float h = res.y;
	float alpha = 1.0 - smoothstep(-0.012, 0.012, d);
	if (alpha <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 eps = vec2(0.009, 0.0);
		float hx = eval_capsule(p + eps.xy, kingdom_id).y;
		float hy = eval_capsule(p + eps.yx, kingdom_id).y;
		vec3 nrm = normalize(vec3((h - hx) / eps.x * 0.52, (h - hy) / eps.x * 0.52, 0.54));

		vec3 L1 = normalize(vec3(-0.44, 0.70, 0.78));
		vec3 L2 = normalize(vec3(0.60, -0.38, 0.56));
		vec3 H1 = normalize(L1 + vec3(0.0, 0.0, 1.0));
		float ndl1 = clamp(dot(nrm, L1), 0.0, 1.0);
		float ndl2 = clamp(dot(nrm, L2), 0.0, 1.0);
		float spec = pow(clamp(dot(nrm, H1), 0.0, 1.0), 42.0);
		float broad = pow(clamp(dot(nrm, H1), 0.0, 1.0), 8.0);
		float rim = pow(1.0 - clamp(nrm.z, 0.0, 1.0), 2.2);
		float edge_bevel = smoothstep(-0.075, -0.006, d);
		vec3 col = vec3(0.5);

		if (kingdom_id == 0) {
			// Iridescent Mother-of-Pearl Nacre + Sculpted Gold Clasp & Aqua Pearl Gem
			float ang = atan(p.x, p.y + 0.36);
			float irid = 0.5 + 0.5 * sin(ang * 11.0 + nrm.x * 4.0 + p.y * 3.0);
			vec3 nacre_deep = vec3(0.14, 0.54, 0.68);
			vec3 nacre_aqua = vec3(0.58, 0.95, 0.96);
			vec3 nacre_rose = vec3(0.98, 0.80, 0.92);
			vec3 nacre_mid = mix(nacre_aqua, nacre_rose, irid * 0.52);
			col = mix(nacre_deep, nacre_mid, 0.30 + 0.70 * ndl1);
			col += vec3(0.20, 0.34, 0.38) * ndl2;
			float clasp = exp(-pow((p.y + 0.14 - 0.07 * cos(p.x * 2.8)) / 0.036, 2.0));
			float clasp_rim = exp(-pow(abs(p.y + 0.14 - 0.07 * cos(p.x * 2.8)) / 0.052, 2.0));
			float gem = smoothstep(0.125, 0.045, length(p - vec2(0.0, -0.07)));
			float gem_ring = smoothstep(0.16, 0.11, length(p - vec2(0.0, -0.07))) * (1.0 - gem);
			col = mix(col, vec3(0.76, 0.54, 0.14), clasp_rim * 0.45);
			col = mix(col, vec3(0.98, 0.78, 0.24), clamp(clasp * 0.92 + gem_ring * 0.95, 0.0, 1.0));
			col = mix(col, mix(vec3(0.24, 0.95, 0.92), vec3(0.95, 1.0, 1.0), ndl1 * 0.55), gem * 0.96);
			col = mix(col, vec3(0.98, 1.0, 1.0), broad * 0.48 + rim * 0.28);
			col += vec3(1.0, 0.98, 0.95) * spec * 0.95;
			col = mix(col, vec3(0.06, 0.24, 0.36), edge_bevel * 0.52);
		} else if (kingdom_id == 1) {
			// Crimson Phoenix Scales + Molten Gold Ornamental Filigree & Inner Flame
			vec2 ep = p - vec2(0.0, -0.02);
			float taper = clamp(1.0 - ep.y * 0.29, 0.65, 1.18);
			vec2 suv = vec2(ep.x * 6.0 / taper, ep.y * 5.6);
			suv.x += mod(floor(suv.y), 2.0) * 0.5;
			vec2 sf = fract(suv) - 0.5;
			float sc_edge = exp(-abs(abs(sf.x) * 1.15 + abs(sf.y + 0.08) * 0.95 - 0.44) * 14.0);
			vec3 egg_deep = vec3(0.36, 0.03, 0.04);
			vec3 egg_mid = vec3(0.88, 0.16, 0.08);
			vec3 egg_gold = vec3(1.00, 0.80, 0.24);
			col = mix(egg_deep, egg_mid, 0.28 + 0.72 * ndl1);
			col = mix(col, vec3(0.58, 0.06, 0.04), sc_edge * 0.35);
			col += vec3(0.40, 0.14, 0.02) * ndl2;
			float band = exp(-pow((ep.y + 0.05 + 0.09 * cos(ep.x * 4.4)) / 0.044, 2.0));
			float crown = exp(-pow((ep.y - 0.44 - 0.05 * cos(ep.x * 8.0)) / 0.036, 2.0));
			float emblem = smoothstep(0.15, 0.06, length(ep - vec2(0.0, 0.12))) * (1.0 - smoothstep(0.07, 0.03, length(ep - vec2(0.0, 0.12))));
			col = mix(col, egg_gold, clamp(band * 0.94 + crown * 0.88 + emblem * 0.85, 0.0, 1.0));
			float inner_fire = exp(-length(ep * vec2(1.4, 0.95)) * 2.6) * 0.24;
			col += vec3(1.0, 0.52, 0.08) * inner_fire;
			col = mix(col, vec3(1.0, 0.92, 0.62), broad * 0.36 + rim * 0.26);
			col += vec3(1.0, 0.96, 0.82) * spec * 0.90;
			col = mix(col, vec3(0.24, 0.02, 0.02), edge_bevel * 0.56);
		} else if (kingdom_id == 2) {
			// Translucent Faceted Glacier Sapphire Crystal + Silver-Frost Trim
			vec3 ice_deep = vec3(0.12, 0.40, 0.76);
			vec3 ice_mid = vec3(0.48, 0.86, 1.00);
			vec3 ice_hi = vec3(0.96, 1.00, 1.00);
			float ang = atan(p.x, p.y);
			float facet_tint = 0.5 + 0.5 * sin(floor((ang + 3.14159) / 0.5236) * 2.1);
			col = mix(ice_deep, ice_mid, clamp(0.28 + 0.58 * ndl1 + facet_tint * 0.22, 0.0, 1.0));
			float core = exp(-length(p * vec2(1.2, 0.95)) * 2.4);
			col += vec3(0.32, 0.94, 1.00) * core * 0.55;
			float facet_line = smoothstep(0.04, 0.0, abs(mod(ang + 0.2618, 0.5236) - 0.2618));
			col = mix(col, ice_hi, facet_line * 0.28);
			float bezel = exp(-pow(abs(length(p * vec2(1.05, 1.0)) - 0.50) / 0.038, 2.0));
			col = mix(col, vec3(0.84, 0.92, 1.0), bezel * 0.55);
			col = mix(col, ice_hi, broad * 0.50 + rim * 0.34);
			col += vec3(1.0) * spec * 0.98;
			col = mix(col, vec3(0.08, 0.24, 0.50), edge_bevel * 0.48);
		} else {
			// Celestial White-Ivory Lotus Petals + Gold Leaf Trim & Radiant Pearl Core
			float c_bud = sd_petal(p - vec2(0.0, 0.10), 0.34, 1.12, 0.78);
			float m_left = sd_petal(rot2(p - vec2(-0.24, 0.00), 0.32), 0.30, 0.96, 0.82);
			float m_right = sd_petal(rot2(p - vec2(0.24, 0.00), -0.32), 0.30, 0.96, 0.82);
			float o_left = sd_petal(rot2(p - vec2(-0.42, -0.14), 0.62), 0.28, 0.82, 0.85);
			float o_right = sd_petal(rot2(p - vec2(0.42, -0.14), -0.62), 0.28, 0.82, 0.85);
			vec3 pet_deep = vec3(0.76, 0.70, 0.86);
			vec3 pet_mid = vec3(1.00, 0.98, 0.96);
			vec3 pet_gold = vec3(1.00, 0.82, 0.26);
			col = mix(pet_deep, pet_mid, 0.32 + 0.68 * ndl1);
			col += vec3(0.20, 0.18, 0.10) * ndl2;
			float gold_rim = clamp(
				exp(-abs(c_bud) * 28.0) +
				exp(-abs(m_left) * 28.0) * 0.85 +
				exp(-abs(m_right) * 28.0) * 0.85 +
				exp(-abs(o_left) * 26.0) * 0.72 +
				exp(-abs(o_right) * 26.0) * 0.72,
				0.0, 1.0
			);
			float core_gem = smoothstep(0.15, 0.04, length(p - vec2(0.0, 0.18)));
			col = mix(col, pet_gold, clamp(gold_rim * 0.90 + core_gem * 0.65, 0.0, 1.0));
			col = mix(col, vec3(1.0, 0.98, 0.90), broad * 0.40 + rim * 0.24);
			col += vec3(1.0, 0.98, 0.92) * spec * 0.88;
			col = mix(col, vec3(0.58, 0.44, 0.18), edge_bevel * 0.42);
		}
		COLOR = vec4(clamp(col, 0.0, 1.0), alpha);
	}
}
"""


func _initialize() -> void:
	call_deferred("_run")


func _bake_one(kid: int, out_res_path: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	var rect := ColorRect.new()
	rect.size = Vector2(512, 512)
	var sh := Shader.new()
	sh.code = SHADER_CAPSULE_BAKER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("kingdom_id", kid)
	rect.material = mat
	vp.add_child(rect)
	root.add_child(vp)

	await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var abs_out := ProjectSettings.globalize_path(out_res_path)
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	img.save_png(abs_out)
	vp.queue_free()
	await process_frame
	print("BAKED_CAPSULE kid=%d path=%s size=%dx%d" % [kid, out_res_path, img.get_width(), img.get_height()])


func _run() -> void:
	var specs := [
		[0, "res://assets/textures/capsules/capsule_ocean_shell.png"],
		[1, "res://assets/textures/capsules/capsule_fire_phoenix_egg.png"],
		[2, "res://assets/textures/capsules/capsule_ice_crystal.png"],
		[3, "res://assets/textures/capsules/capsule_heaven_lotus.png"],
	]
	for sp in specs:
		await _bake_one(int(sp[0]), str(sp[1]))
	print("CAPSULE_BAKE_DONE")
	quit(0)
