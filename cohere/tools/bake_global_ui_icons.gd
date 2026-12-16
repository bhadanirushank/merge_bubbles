extends SceneTree

## GPU SDF PBR Baker for 3D Fantasy Utility Icons (256x256 RGBA PNG):
## Replaces flat single-color icons with dimensional gold-trimmed & jeweled icons:
##   0 = ui_close_gem.png     (faceted ruby-coral X inside gold-rimmed jewel)
##   1 = ui_music_note.png    (sculpted golden-aqua crystal beamed eighth notes)
##   2 = ui_sfx_horn.png      (sculpted sapphire-gold speaker with luminous sound arcs)
##   3 = ui_haptics_wave.png  (sculpted pearl-gold gem phone with pulsing haptic arcs)
##   4 = ui_palette_gem.png   (fantasy golden brush/gem palette medallion)
##   5 = ui_support_chat.png  (3D pearl-ivory speech bubbles with golden '?' emblem)

const SHADER_CODE := """
shader_type canvas_item;
uniform int kind = 0;

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float sd_circle(vec2 p, float r) {
	return length(p) - r;
}

float sd_arc(vec2 p, float r, float w, float half_ang) {
	float a = atan(p.y, p.x);
	float da = max(0.0, abs(a) - half_ang);
	vec2 q = vec2(length(p) - r, da * r);
	return length(q) - w;
}

vec4 shade_gold_gem(float d, float d_sh, vec2 p, vec3 core_bot, vec3 core_top, float rim_thick) {
	float m = 1.0 - smoothstep(-0.015, 0.015, d);
	float sh = (1.0 - smoothstep(-0.025, 0.065, d_sh)) * 0.44 * (1.0 - m);
	float bezel = smoothstep(-rim_thick, -rim_thick * 0.42, d);
	float dome = clamp(-d * 4.0, 0.0, 1.0);
	float light = clamp(0.64 - p.y * 0.78 - p.x * 0.28, 0.14, 1.0);
	vec3 gold = mix(vec3(0.54, 0.32, 0.06), vec3(1.0, 0.93, 0.56), light);
	vec3 core = mix(core_bot, core_top, clamp(0.35 + dome * 0.42 - p.y * 0.55 - p.x * 0.20, 0.0, 1.0));
	float spec = exp(-pow(length(p - vec2(-0.18, -0.22)) / 0.18, 2.0)) * 0.42;
	vec3 rgb = mix(core + vec3(1.0) * spec, gold, bezel);
	rgb = mix(vec3(0.03, 0.05, 0.10), rgb, m);
	return vec4(rgb, clamp(m + sh, 0.0, 1.0));
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;

	if (kind == 0) {
		// 3D Ruby-Coral X with crisp ivory-gold rim
		float s1 = sd_seg(p, vec2(-0.42, -0.42), vec2(0.42, 0.42)) - 0.135;
		float s2 = sd_seg(p, vec2( 0.42, -0.42), vec2(-0.42, 0.42)) - 0.135;
		float d = min(s1, s2);
		vec2 psh = p - vec2(0.0, 0.065);
		float dsh = min(sd_seg(psh, vec2(-0.42, -0.42), vec2(0.42, 0.42)) - 0.135, sd_seg(psh, vec2(0.42, -0.42), vec2(-0.42, 0.42)) - 0.135);
		COLOR = shade_gold_gem(d, dsh, p, vec3(0.76, 0.10, 0.22), vec3(1.0, 0.42, 0.50), 0.055);
	} else if (kind == 1) {
		// Sculpted Pearl-Teal & Gold Music Note
		float n1 = length((p - vec2(-0.26, 0.34)) * vec2(0.85, 1.15)) - 0.15;
		float n2 = length((p - vec2( 0.26, 0.24)) * vec2(0.85, 1.15)) - 0.15;
		float st1 = sd_seg(p, vec2(-0.15, 0.32), vec2(-0.15, -0.34)) - 0.052;
		float st2 = sd_seg(p, vec2( 0.37, 0.22), vec2( 0.37, -0.44)) - 0.052;
		float beam = sd_seg(p, vec2(-0.15, -0.34), vec2(0.37, -0.44)) - 0.088;
		float d = min(min(n1, n2), min(beam, min(st1, st2)));
		vec2 ps = p - vec2(0.0, 0.055);
		float dsh = min(min(length((ps - vec2(-0.26, 0.34)) * vec2(0.85, 1.15)) - 0.15, length((ps - vec2(0.26, 0.24)) * vec2(0.85, 1.15)) - 0.15), sd_seg(ps, vec2(-0.15, -0.34), vec2(0.37, -0.44)) - 0.088);
		COLOR = shade_gold_gem(d, dsh, p, vec3(0.06, 0.42, 0.62), vec3(0.38, 0.90, 0.96), 0.036);
	} else if (kind == 2) {
		// Sculpted Speaker + Acoustic Wave Arcs
		float body = sd_box(p - vec2(-0.34, 0.0), vec2(0.16, 0.18), 0.06);
		// tapered cone
		vec2 cp = p - vec2(-0.08, 0.0);
		float half_h = mix(0.18, 0.42, clamp((cp.x + 0.18) / 0.36, 0.0, 1.0));
		float cone = max(abs(cp.x) - 0.18, abs(cp.y) - half_h) - 0.02;
		float w1 = sd_arc(p - vec2(0.08, 0.0), 0.24, 0.048, 0.85);
		float w2 = sd_arc(p - vec2(0.08, 0.0), 0.44, 0.048, 0.88);
		float d = min(min(body, cone), min(w1, w2));
		vec2 ps = p - vec2(0.0, 0.055);
		float dsh = min(sd_box(ps - vec2(-0.34, 0.0), vec2(0.16, 0.18), 0.06), sd_arc(ps - vec2(0.08, 0.0), 0.44, 0.048, 0.88));
		COLOR = shade_gold_gem(d, dsh, p, vec3(0.06, 0.42, 0.62), vec3(0.36, 0.88, 0.98), 0.036);
	} else if (kind == 3) {
		// Haptics Device + Left/Right Vibration Wave Arcs
		float phone = sd_box(p, vec2(0.20, 0.38), 0.075);
		float screen = sd_box(p, vec2(0.13, 0.28), 0.04);
		float lw = sd_arc(vec2(-p.x - 0.20, p.y), 0.24, 0.046, 0.72);
		float rw = sd_arc(vec2( p.x - 0.20, p.y), 0.24, 0.046, 0.72);
		float lw2 = sd_arc(vec2(-p.x - 0.20, p.y), 0.40, 0.044, 0.70);
		float rw2 = sd_arc(vec2( p.x - 0.20, p.y), 0.40, 0.044, 0.70);
		float waves = min(min(lw, rw), min(lw2, rw2));
		float d = min(phone, waves);
		vec4 base_c = shade_gold_gem(d, d, p, vec3(0.06, 0.42, 0.62), vec3(0.36, 0.88, 0.98), 0.036);
		float scr_m = 1.0 - smoothstep(-0.012, 0.012, screen);
		vec3 scr_col = mix(vec3(0.10, 0.22, 0.40), vec3(0.62, 0.96, 1.0), clamp(0.55 - p.y, 0.0, 1.0));
		base_c.rgb = mix(base_c.rgb, scr_col, scr_m * 0.82);
		COLOR = base_c;
	} else if (kind == 4) {
		// Fantasy Jewelled Artist Palette
		float outer = sd_circle(p * vec2(0.92, 1.04), 0.58);
		float bite = sd_circle(p - vec2(0.34, 0.28), 0.22);
		float d = max(outer, -bite);
		float thumb = sd_circle(p - vec2(-0.24, 0.24), 0.10);
		d = max(d, -thumb);
		vec4 c = shade_gold_gem(d, d + 0.02, p, vec3(0.54, 0.34, 0.14), vec3(0.98, 0.84, 0.48), 0.055);
		// 4 vibrant color paint gems on palette
		vec2 p_a = p - vec2(-0.22, -0.26);
		vec2 p_b = p - vec2( 0.08, -0.34);
		vec2 p_c = p - vec2( 0.34, -0.14);
		vec2 p_d = p - vec2(-0.34,  0.00);
		float m_a = 1.0 - smoothstep(-0.012, 0.012, sd_circle(p_a, 0.10));
		float m_b = 1.0 - smoothstep(-0.012, 0.012, sd_circle(p_b, 0.10));
		float m_c = 1.0 - smoothstep(-0.012, 0.012, sd_circle(p_c, 0.10));
		float m_d = 1.0 - smoothstep(-0.012, 0.012, sd_circle(p_d, 0.10));
		c.rgb = mix(c.rgb, vec3(1.0, 0.34, 0.48), m_a);
		c.rgb = mix(c.rgb, vec3(0.24, 0.90, 0.72), m_b);
		c.rgb = mix(c.rgb, vec3(0.36, 0.66, 1.0),  m_c);
		c.rgb = mix(c.rgb, vec3(0.96, 0.56, 0.98), m_d);
		COLOR = c;
	} else {
		// Support 3D Pearl Speech Bubble with Golden Heart/Help Accent
		float main_b = sd_box(p - vec2(0.0, -0.06), vec2(0.52, 0.38), 0.18);
		float tail = sd_seg(p, vec2(-0.24, 0.28), vec2(-0.40, 0.48)) - 0.075;
		float d = min(main_b, tail);
		vec2 ps = p - vec2(0.0, 0.055);
		float dsh = min(sd_box(ps - vec2(0.0, -0.06), vec2(0.52, 0.38), 0.18), sd_seg(ps, vec2(-0.24, 0.28), vec2(-0.40, 0.48)) - 0.075);
		vec4 res = shade_gold_gem(d, dsh, p, vec3(0.84, 0.94, 0.98), vec3(1.0, 1.0, 1.0), 0.052);
		// Three vibrant emerald-aqua chat dots in center
		float dots = min(sd_circle(p - vec2(-0.20, -0.06), 0.068), min(sd_circle(p - vec2(0.0, -0.06), 0.068), sd_circle(p - vec2(0.20, -0.06), 0.068)));
		float dm = 1.0 - smoothstep(-0.012, 0.012, dots);
		res.rgb = mix(res.rgb, vec3(0.08, 0.68, 0.54), dm);
		COLOR = res;
	}
}
"""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var targets := [
		{"kind": 0, "path": "res://assets/textures/ui_home/ui_close_gem.png"},
		{"kind": 1, "path": "res://assets/textures/ui_home/ui_music_note.png"},
		{"kind": 2, "path": "res://assets/textures/ui_home/ui_sfx_horn.png"},
		{"kind": 3, "path": "res://assets/textures/ui_home/ui_haptics_wave.png"},
		{"kind": 4, "path": "res://assets/textures/ui_home/ui_palette_gem.png"},
		{"kind": 5, "path": "res://assets/textures/ui_home/ui_support_chat.png"},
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
		mat.set_shader_parameter("kind", int(t["kind"]))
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
