extends SceneTree

## Bakes 3 matching 3D metallic/gem Home UI micro-icons via GPU SubViewport shaders:
## - ui_play_chevron.png (sculpted cream-pearl + gold rimmed Play chevron)
## - ui_lock_gold.png    (sculpted antique-gold + amethyst crystal padlock)
## - ui_plus_gem.png     (faceted emerald gem medallion with gold + glyph)

const SHADER_CODE := """
shader_type canvas_item;
uniform int icon_kind = 0;

float sd_round_tri(vec2 p, float r, float rad) {
	// Pointing right triangle centered nicely
	p.x -= 0.04;
	vec2 a = vec2(r * 0.92, 0.0);
	vec2 b = vec2(-r * 0.72, -r * 0.88);
	vec2 c = vec2(-r * 0.72,  r * 0.88);
	vec2 pa = p - a, ba = b - a;
	vec2 pb = p - b, cb = c - b;
	vec2 pc = p - c, ac = a - c;
	float da = dot(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0), pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
	float db = dot(pb - cb * clamp(dot(pb, cb) / dot(cb, cb), 0.0, 1.0), pb - cb * clamp(dot(pb, cb) / dot(cb, cb), 0.0, 1.0));
	float dc = dot(pc - ac * clamp(dot(pc, ac) / dot(ac, ac), 0.0, 1.0), pc - ac * clamp(dot(pc, ac) / dot(ac, ac), 0.0, 1.0));
	float d = sqrt(min(da, min(db, dc)));
	// inside sign
	vec2 n1 = vec2(-ba.y, ba.x), n2 = vec2(-cb.y, cb.x), n3 = vec2(-ac.y, ac.x);
	float inside = (dot(pa, n1) < 0.0 && dot(pb, n2) < 0.0 && dot(pc, n3) < 0.0) ? -1.0 : 1.0;
	return d * inside - rad;
}

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float sd_ring_arc(vec2 p, float r, float thick) {
	return abs(length(p) - r) - thick;
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;

	if (icon_kind == 0) {
		// 3D Domed Ivory-Pearl & Sculpted Gold Play Jewel Emblem
		float d = sd_round_tri(p * 1.04, 0.62, 0.16);
		float d_sh = sd_round_tri((p - vec2(0.0, 0.075)) * 1.04, 0.62, 0.16);
		float mask = 1.0 - smoothstep(-0.015, 0.015, d);
		float sh_mask = (1.0 - smoothstep(-0.025, 0.075, d_sh)) * 0.50 * (1.0 - mask);

		// Thick outer burnished gold rim + recessed inner groove + plump curved pearl facet
		float bezel = smoothstep(-0.18, -0.07, d);
		float inner_rim = smoothstep(0.028, 0.0, abs(d + 0.13));
		float dome = clamp(-d * 2.1, 0.0, 1.0);
		float bevel_l = clamp(0.66 - p.y * 0.90 - p.x * 0.35, 0.12, 1.0);
		vec3 gold = mix(vec3(0.56, 0.34, 0.06), vec3(1.0, 0.94, 0.56), bevel_l);
		gold = mix(gold, vec3(0.32, 0.18, 0.03), smoothstep(-0.02, 0.01, d) * 0.45);

		vec3 pearl_bot = vec3(0.84, 0.93, 0.92);
		vec3 pearl_top = vec3(1.0, 0.998, 0.96);
		vec3 pearl = mix(pearl_bot, pearl_top, clamp(0.45 + dome * 0.45 - p.y * 0.55 - p.x * 0.25, 0.0, 1.0));
		float spec_arc = exp(-pow((p.y + 0.22 + p.x * 0.25) / 0.13, 2.0)) * smoothstep(0.42, 0.0, abs(p.x)) * 0.38;
		float spark = exp(-pow(length(p - vec2(-0.18, -0.24)) / 0.12, 2.0)) * 0.55;

		vec3 col = mix(pearl + vec3(1.0) * (spec_arc + spark), gold, bezel);
		col = mix(col, vec3(0.42, 0.26, 0.05), inner_rim * 0.35);
		col = mix(vec3(0.02, 0.09, 0.05), col, mask);
		COLOR = vec4(col, clamp(mask + sh_mask, 0.0, 1.0));
	} else if (icon_kind == 1) {
		// Ornate Gold & Amethyst Padlock
		vec2 sp = p - vec2(0.0, -0.18);
		float shackle = max(sd_ring_arc(sp, 0.28, 0.072), sp.y - 0.14);
		float d_body = sd_box(p - vec2(0.0, 0.22), vec2(0.42, 0.36), 0.12);
		float d = min(shackle, d_body);
		float d_shadow = min(max(sd_ring_arc(sp - vec2(0.0, 0.05), 0.28, 0.072), sp.y - 0.19), sd_box(p - vec2(0.0, 0.27), vec2(0.42, 0.36), 0.12));

		float mask = 1.0 - smoothstep(-0.015, 0.015, d);
		float sh_mask = (1.0 - smoothstep(-0.02, 0.05, d_shadow)) * 0.40 * (1.0 - mask);

		float bevel_l = clamp(0.60 - p.y * 0.75 - p.x * 0.32, 0.18, 1.0);
		vec3 gold = mix(vec3(0.58, 0.37, 0.08), vec3(1.0, 0.90, 0.52), bevel_l);
		// Amethyst recessed plaque in center of body
		float gem_d = sd_box(p - vec2(0.0, 0.22), vec2(0.28, 0.22), 0.08);
		float gem_m = 1.0 - smoothstep(-0.02, 0.015, gem_d);
		vec3 amethyst = mix(vec3(0.26, 0.14, 0.46), vec3(0.62, 0.44, 0.88), clamp(0.55 - (p.y - 0.22) * 1.4, 0.0, 1.0));
		// Golden keyhole
		float kh_top = length(p - vec2(0.0, 0.16)) - 0.075;
		float kh_slot = sd_box(p - vec2(0.0, 0.27), vec2(0.036, 0.085), 0.015);
		float kh = 1.0 - smoothstep(-0.012, 0.012, min(kh_top, kh_slot));
		vec3 kh_col = mix(vec3(0.95, 0.76, 0.30), vec3(1.0, 0.97, 0.78), clamp(0.6 - p.y, 0.0, 1.0));

		float sh_hi = exp(-pow(length(sp - vec2(-0.16, -0.22)) / 0.14, 2.0)) * 0.55;
		vec3 col = mix(gold, amethyst, gem_m);
		col = mix(col, kh_col, kh);
		col += vec3(1.0, 0.96, 0.84) * sh_hi * mask;
		col = mix(vec3(0.04, 0.02, 0.06), col, mask);
		COLOR = vec4(col, clamp(mask + sh_mask, 0.0, 1.0));
	} else {
		// Faceted Emerald & Gold Plus Gem
		float r = length(p);
		float d = r - 0.78;
		float d_sh = length(p - vec2(0.0, 0.06)) - 0.78;
		float mask = 1.0 - smoothstep(-0.015, 0.015, d);
		float sh_mask = (1.0 - smoothstep(-0.02, 0.06, d_sh)) * 0.42 * (1.0 - mask);

		float bezel = smoothstep(-0.14, -0.07, d);
		float bevel_l = clamp(0.62 - p.y * 0.82 - p.x * 0.30, 0.18, 1.0);
		vec3 gold = mix(vec3(0.60, 0.40, 0.09), vec3(1.0, 0.91, 0.54), bevel_l);
		float facet = 0.5 + 0.5 * cos(atan(p.y, p.x) * 6.0);
		vec3 emerald = mix(vec3(0.04, 0.52, 0.30), vec3(0.24, 0.92, 0.62), clamp(0.55 - p.y * 0.65 + facet * 0.18, 0.0, 1.0));
		float gloss = smoothstep(0.05, 0.55, -p.y) * smoothstep(-0.12, -0.35, d) * 0.42;

		// White-gold + symbol
		float plus_h = sd_box(p, vec2(0.32, 0.095), 0.045);
		float plus_v = sd_box(p, vec2(0.095, 0.32), 0.045);
		float plus_d = min(plus_h, plus_v);
		float plus_m = 1.0 - smoothstep(-0.015, 0.015, plus_d);
		float plus_outline = (1.0 - smoothstep(0.02, 0.06, plus_d)) * (1.0 - plus_m) * 0.45;

		vec3 col = mix(emerald + vec3(0.8, 1.0, 0.9) * gloss, gold, bezel);
		col = mix(col, vec3(0.02, 0.25, 0.12), plus_outline);
		col = mix(col, vec3(1.0, 0.99, 0.94), plus_m);
		col = mix(vec3(0.02, 0.08, 0.04), col, mask);
		COLOR = vec4(col, clamp(mask + sh_mask, 0.0, 1.0));
	}
}
"""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var targets := [
		{"kind": 0, "path": "res://assets/textures/ui_home/ui_play_chevron.png"},
		{"kind": 1, "path": "res://assets/textures/ui_home/ui_lock_gold.png"},
		{"kind": 2, "path": "res://assets/textures/ui_home/ui_plus_gem.png"},
	]
	var sh := Shader.new()
	sh.code = SHADER_CODE
	for t in targets:
		var vp := SubViewport.new()
		vp.size = Vector2i(256, 256)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var cr := ColorRect.new()
		cr.size = Vector2(256, 256)
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("icon_kind", int(t["kind"]))
		cr.material = mat
		vp.add_child(cr)
		root.add_child(vp)
		await process_frame
		await process_frame
		var img := vp.get_texture().get_image()
		var err := img.save_png(ProjectSettings.globalize_path(t["path"]))
		print("BAKED ", t["path"], " err=", err)
		vp.queue_free()
	quit(0)
