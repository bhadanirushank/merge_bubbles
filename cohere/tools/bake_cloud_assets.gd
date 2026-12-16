extends SceneTree

## OpenGL 3.3 Volumetric Heightfield & Celestial Scatter Baker for Heaven Kingdom Magical Clouds.
## Generates:
## - High-resolution 1024x1024 source renders under reports/heaven_magical_clouds/raw/
## - Optimized 512x512 runtime textures under cohere/assets/textures/clouds/:
##     cloud_albedo.png       (pearl-cream fluffy cumulus cotton texture w/ warm sunlit top & pastel crevices)
##     cloud_royal_albedo.png (radiant golden-ivory royal cloud texture w/ subtle rainbow pearl iridescence)
##     cloud_relief.png       (R = cumulus micro-puff height, G = gossamer edge fluff mask, B = celestial stardust sparkles)

const SHADER_CLOUD_BAKER := """
shader_type canvas_item;
uniform int mode = 0; // 0 = base pearl albedo, 1 = royal gold/iridescent albedo, 2 = relief map

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int k = 0; k < 5; k++) {
		v += amp * noise2(p);
		p = (rot * p) * 2.04 + vec2(11.3, 19.7);
		amp *= 0.5;
	}
	return v;
}

float cumulus_billows(vec2 p) {
	// Overlapping circular cotton puffs producing realistic sunlit cumulus volume
	float q = 0.0;
	vec2 wp = p * 3.1 + vec2(fbm(p * 2.2), fbm(p * 2.2 + 7.1)) * 0.36;
	float cell_a = fbm(wp);
	float cell_b = 1.0 - abs(fbm(wp * 1.9 + 4.3) - 0.5) * 1.5;
	float soft_puff = fbm(p * 1.6 - vec2(1.7, 2.9));
	q = cell_a * 0.48 + clamp(cell_b, 0.0, 1.0) * 0.34 + soft_puff * 0.24;
	return clamp(q, 0.0, 1.0);
}

float star_dust_field(vec2 p) {
	vec2 q = p * 12.0;
	vec2 ip = floor(q);
	vec2 fp = fract(q);
	float best = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 nb = vec2(float(x), float(y));
			vec2 id = ip + nb;
			vec2 pt = vec2(hash21(id), hash21(id + vec2(13.7, 41.9)));
			float show = step(0.74, hash21(id + vec2(91.3, 5.7)));
			vec2 d = nb + pt - fp;
			float dist = length(d);
			float core = smoothstep(0.18, 0.0, dist);
			float cross_g = max(
				smoothstep(0.055, 0.0, abs(d.x)) * smoothstep(0.32, 0.0, abs(d.y)),
				smoothstep(0.055, 0.0, abs(d.y)) * smoothstep(0.32, 0.0, abs(d.x))
			);
			best = max(best, show * clamp(core + cross_g * 0.85, 0.0, 1.0));
		}
	}
	return best;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.48;
	float billows = cumulus_billows(p);
	float fine_cotton = fbm(p * 7.8 + vec2(billows * 1.2));
	float eps = 0.012;
	float h_dx = cumulus_billows(p + vec2(eps, 0.0)) - billows;
	float h_dy = cumulus_billows(p + vec2(0.0, eps)) - billows;
	vec3 puff_n = normalize(vec3(-h_dx * 3.2, -h_dy * 3.2, 1.0));

	vec3 key_dir = normalize(vec3(-0.36, -0.68, 0.64));
	float sun = clamp(dot(puff_n, key_dir) * 0.5 + 0.5, 0.0, 1.0);
	float valley = smoothstep(0.72, 0.28, billows);
	float stardust = star_dust_field(p);

	if (mode == 2) {
		float gossamer = clamp(0.45 + 0.40 * fine_cotton + 0.25 * (1.0 - valley), 0.0, 1.0);
		COLOR = vec4(billows, gossamer, stardust, 1.0);
	} else if (mode == 1) {
		// Royal Heavenly Cloud albedo: luminous ivory-cream + warm celestial gold bounce + soft rainbow pearl
		vec3 pearl_cream = vec3(0.995, 0.985, 0.955);
		vec3 sun_gold = vec3(1.00, 0.92, 0.68);
		vec3 pastel_tint = mix(vec3(0.96, 0.91, 0.99), vec3(0.91, 0.97, 1.00), fine_cotton);
		vec3 col = mix(pastel_tint, pearl_cream, 0.68 + 0.28 * sun);
		col = mix(col, sun_gold, clamp(sun * 0.28 + stardust * 0.30, 0.0, 0.48));
		col += vec3(0.04, 0.03, 0.01) * fine_cotton;
		COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
	} else {
		// Base Magical Cloud albedo: clean pearl/creamy white w/ airy blush-lavender-sky subsurface (zero dirty grey)
		vec3 cream_white = vec3(0.995, 0.990, 0.975);
		vec3 pastel_sky = vec3(0.90, 0.95, 0.995);
		vec3 warm_blush = vec3(0.99, 0.93, 0.92);
		vec3 valley_col = mix(pastel_sky, warm_blush, fine_cotton);
		vec3 col = mix(cream_white, valley_col, valley * 0.42);
		col = mix(col, vec3(1.0, 0.97, 0.89), sun * 0.22);
		COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
	}
}
"""


func _initialize() -> void:
	call_deferred("_run")


func _bake_texture(mat: ShaderMaterial, mode_id: int, size_px: int, out_path: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(size_px, size_px)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	mat.set_shader_parameter("mode", mode_id)
	var rect := ColorRect.new()
	rect.size = Vector2(size_px, size_px)
	rect.material = mat
	vp.add_child(rect)
	root.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img != null:
		img.save_png(out_path)
	vp.queue_free()
	await process_frame


func _run() -> void:
	var tex_dir := ProjectSettings.globalize_path("res://assets/textures/clouds")
	var raw_dir := ProjectSettings.globalize_path("res://../reports/heaven_magical_clouds/raw")
	DirAccess.make_dir_recursive_absolute(tex_dir)
	DirAccess.make_dir_recursive_absolute(raw_dir)

	var sh := Shader.new()
	sh.code = SHADER_CLOUD_BAKER
	var mat := ShaderMaterial.new()
	mat.shader = sh

	# High-resolution 1024x1024 source renders
	await _bake_texture(mat, 0, 1024, raw_dir.path_join("cloud_base_1024.png"))
	await _bake_texture(mat, 1, 1024, raw_dir.path_join("cloud_royal_1024.png"))

	# Optimized 512x512 runtime textures
	await _bake_texture(mat, 0, 512, tex_dir.path_join("cloud_albedo.png"))
	await _bake_texture(mat, 1, 512, tex_dir.path_join("cloud_royal_albedo.png"))
	await _bake_texture(mat, 2, 512, tex_dir.path_join("cloud_relief.png"))

	print("CLOUD_ASSETS_BAKED_OK -> ", tex_dir)
	quit(0)
