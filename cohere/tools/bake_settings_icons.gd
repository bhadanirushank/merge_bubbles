extends SceneTree

## Bakes crisp 256x256 outlined Settings toggle icons (music, sfx, haptics)
## and white dual-bubble Support icon matching the reference visual style.

const SHADER_ICONS := """
shader_type canvas_item;
uniform int icon_kind = 0; // 0=music, 1=sfx, 2=haptics, 3=support
uniform vec4 col_main : source_color = vec4(0.36, 0.21, 0.85, 1.0);
uniform vec4 col_shadow : source_color = vec4(0.18, 0.08, 0.50, 0.25);

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return length(pa - ba * h);
}

float sd_box(vec2 p, vec2 b, float r) {
	vec2 d = abs(p) - b + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

float sd_circle_ring(vec2 p, vec2 c, float r, float half_w) {
	return abs(length(p - c) - r) - half_w;
}

float icon_sdf(vec2 p) {
	if (icon_kind == 0) {
		// Outlined double eighth-note matching reference
		float st = 0.055;
		// Two note heads (slightly tilted ovals)
		vec2 q1 = (p - vec2(-0.34, 0.34));
		q1 = vec2(q1.x * 0.92 + q1.y * 0.38, -q1.x * 0.38 + q1.y * 0.92);
		float n1 = abs(length(q1 * vec2(0.84, 1.15)) - 0.165) - st;

		vec2 q2 = (p - vec2(0.32, 0.23));
		q2 = vec2(q2.x * 0.92 + q2.y * 0.38, -q2.x * 0.38 + q2.y * 0.92);
		float n2 = abs(length(q2 * vec2(0.84, 1.15)) - 0.165) - st;

		// Stems + double top beam bar (hollow beam)
		float s1 = sd_seg(p, vec2(-0.18, 0.28), vec2(-0.18, -0.44)) - st;
		float s2 = sd_seg(p, vec2(0.48, 0.17), vec2(0.48, -0.56)) - st;
		float top_b1 = sd_seg(p, vec2(-0.18, -0.44), vec2(0.48, -0.56)) - st;
		float top_b2 = sd_seg(p, vec2(-0.18, -0.24), vec2(0.48, -0.36)) - st;
		return min(min(n1, n2), min(min(s1, s2), min(top_b1, top_b2)));
	} else if (icon_kind == 1) {
		// Outlined speaker cone + 2 crisp sound arcs
		float st = 0.055;
		// Speaker outline polygon via capsules
		float e1 = sd_seg(p, vec2(-0.56, -0.17), vec2(-0.56, 0.17)) - st;
		float e2 = sd_seg(p, vec2(-0.56, -0.17), vec2(-0.32, -0.17)) - st;
		float e3 = sd_seg(p, vec2(-0.56, 0.17), vec2(-0.32, 0.17)) - st;
		float e4 = sd_seg(p, vec2(-0.32, -0.17), vec2(-0.02, -0.44)) - st;
		float e5 = sd_seg(p, vec2(-0.32, 0.17), vec2(-0.02, 0.44)) - st;
		float e6 = sd_seg(p, vec2(-0.02, -0.44), vec2(-0.02, 0.44)) - st;
		float spk = min(min(min(e1, e2), min(e3, e4)), min(e5, e6));

		vec2 wc = vec2(-0.04, 0.0);
		float r = length(p - wc);
		float ang = abs(atan(p.y, p.x - wc.x));
		float w1 = max(abs(r - 0.32) - st, ang - 0.68);
		float w2 = max(abs(r - 0.56) - st, ang - 0.78);
		// Round caps for arcs
		vec2 w1a = wc + vec2(cos(0.68), sin(0.68)) * 0.32;
		vec2 w1b = wc + vec2(cos(0.68), -sin(0.68)) * 0.32;
		vec2 w2a = wc + vec2(cos(0.78), sin(0.78)) * 0.56;
		vec2 w2b = wc + vec2(cos(0.78), -sin(0.78)) * 0.56;
		float caps = min(min(length(p - w1a) - st, length(p - w1b) - st),
		                 min(length(p - w2a) - st, length(p - w2b) - st));
		return min(spk, min(min(w1, w2), caps));
	} else if (icon_kind == 2) {
		// Outlined phone + wavy vibration lines left & right
		float st = 0.052;
		float phone = abs(sd_box(p, vec2(0.24, 0.48), 0.10)) - st;
		// Wavy lines using zigzag cosine
		float wy_l1 = (abs(p.y) <= 0.34) ? abs(p.x - (-0.44 + sin(p.y * 17.0) * 0.032)) - 0.042 : 9.0;
		float wy_l2 = (abs(p.y) <= 0.22) ? abs(p.x - (-0.64 + sin(p.y * 17.0) * 0.032)) - 0.040 : 9.0;
		float wy_r1 = (abs(p.y) <= 0.34) ? abs(p.x - (0.44 - sin(p.y * 17.0) * 0.032)) - 0.042 : 9.0;
		float wy_r2 = (abs(p.y) <= 0.22) ? abs(p.x - (0.64 - sin(p.y * 17.0) * 0.032)) - 0.040 : 9.0;
		float caps = min(
			min(length(p - vec2(-0.44 + sin(0.34 * 17.0) * 0.032, 0.34)) - 0.042,
			    length(p - vec2(-0.44 + sin(-0.34 * 17.0) * 0.032, -0.34)) - 0.042),
			min(length(p - vec2(0.44 - sin(0.34 * 17.0) * 0.032, 0.34)) - 0.042,
			    length(p - vec2(0.44 - sin(-0.34 * 17.0) * 0.032, -0.34)) - 0.042)
		);
		float caps2 = min(
			min(length(p - vec2(-0.64 + sin(0.22 * 17.0) * 0.032, 0.22)) - 0.040,
			    length(p - vec2(-0.64 + sin(-0.22 * 17.0) * 0.032, -0.22)) - 0.040),
			min(length(p - vec2(0.64 - sin(0.22 * 17.0) * 0.032, 0.22)) - 0.040,
			    length(p - vec2(0.64 - sin(-0.22 * 17.0) * 0.032, -0.22)) - 0.040)
		);
		return min(phone, min(min(min(wy_l1, wy_l2), min(wy_r1, wy_r2)), min(caps, caps2)));
	}
	return 9.0;
}

float support_bubbles(vec2 p) {
	// Front white speech bubble with '?' cutout, plus smaller back speech bubble right-below
	float back_b = sd_box(p - vec2(0.18, 0.16), vec2(0.36, 0.28), 0.14);
	float back_tail = sd_seg(p, vec2(0.38, 0.34), vec2(0.54, 0.50)) - 0.075;
	float back_all = min(back_b, back_tail);

	float front_b = sd_box(p - vec2(-0.14, -0.10), vec2(0.40, 0.32), 0.16);
	float front_tail = sd_seg(p, vec2(-0.38, 0.12), vec2(-0.52, 0.28)) - 0.085;
	float front_all = min(front_b, front_tail);

	// Carve clean continuous '?' from front bubble
	vec2 qp = p - vec2(-0.14, -0.10);
	vec2 qc = qp - vec2(0.0, -0.07);
	float qa = atan(qc.y, qc.x);
	float q_arc = (qa < 1.55) ? (abs(length(qc) - 0.115) - 0.044) : 9.0;
	float q_hook = sd_seg(qp, vec2(0.0, 0.045), vec2(0.0, 0.115)) - 0.044;
	float q_dot = length(qp - vec2(0.0, 0.23)) - 0.050;
	float q_mark = min(min(q_arc, q_hook), q_dot);

	float carved_front = max(front_all, -q_mark);
	// Separation gap around front bubble so back bubble reads clearly behind it
	float back_carved = max(back_all, -(front_all - 0.055));
	return min(carved_front, back_carved);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	if (icon_kind == 3) {
		float d = support_bubbles(p);
		float d_sh = support_bubbles(p - vec2(0.0, 0.055));
		float a = 1.0 - smoothstep(-0.02, 0.02, d);
		float a_sh = (1.0 - smoothstep(-0.03, 0.05, d_sh)) * 0.34;
		vec3 sh_col = vec3(0.04, 0.18, 0.08);
		vec3 out_rgb = mix(sh_col, col_main.rgb, a);
		float out_a = max(a, a_sh);
		COLOR = vec4(out_rgb, out_a);
	} else {
		float d = icon_sdf(p);
		float d_sh = icon_sdf(p - vec2(0.0, 0.045));
		float a = 1.0 - smoothstep(-0.02, 0.02, d);
		float a_sh = (1.0 - smoothstep(-0.02, 0.045, d_sh)) * col_shadow.a;
		vec3 out_rgb = mix(col_shadow.rgb, col_main.rgb, a);
		float out_a = max(a, a_sh);
		COLOR = vec4(out_rgb, out_a);
	}
}
"""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(256, 256)
	sv.transparent_bg = true
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER_ICONS
	mat.shader = sh
	rect.material = mat
	sv.add_child(rect)

	var tex_dir := ProjectSettings.globalize_path("res://assets/textures")
	var jobs := [
		{"kind": 0, "col": Color("#087F96"), "path": tex_dir.path_join("icon_music.png")},
		{"kind": 1, "col": Color("#087F96"), "path": tex_dir.path_join("icon_sfx.png")},
		{"kind": 2, "col": Color("#087F96"), "path": tex_dir.path_join("icon_haptics.png")},
		{"kind": 3, "col": Color.WHITE, "path": tex_dir.path_join("icon_support.png")},
	]
	for j in jobs:
		mat.set_shader_parameter("icon_kind", int(j["kind"]))
		mat.set_shader_parameter("col_main", j["col"])
		for _i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = sv.get_texture().get_image()
		if img != null:
			img.save_png(str(j["path"]))
			print("BAKED ", j["path"])
	sv.queue_free()
	quit(0)
