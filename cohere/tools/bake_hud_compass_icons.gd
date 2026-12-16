extends SceneTree

## GPU SDF PBR Baker for 12 3D Fantasy HUD & Elemental Compass Icons (256x256 RGBA PNG):
## Output: res://assets/textures/ui_hud/
##   0  = ui_moves_arrows.png    (3D emerald-gold curved bidirectional swap crest)
##   1  = ui_booster_link.png    (interlocked turquoise & gold magic link chain + core spark)
##   2  = ui_booster_hint.png    (enchanted golden crystal lantern / glowing magic lightbulb)
##   3  = ui_booster_shuffle.png (jeweled sapphire-gold compass swirl / shuffle medallion)
##   4  = ui_world_back.png      (sculpted globe crest with ivory-gold left return arrow)
##   5  = ui_elem_all.png        (fourfold elemental emblem: water, flame, crystal, star)
##   6  = ui_elem_ocean.png      (luminous turquoise water droplet & pearl inner gleam)
##   7  = ui_elem_fire.png       (sculpted golden-amber & molten crimson flame crest)
##   8  = ui_elem_ice.png        (beveled 6-pointed ice crystal snowflake gem)
##   9  = ui_elem_heaven.png     (celestial golden star cradled by luminous angel wings)
##   10 = ui_streak_gem_on.png   (cut radiant emerald-gold faceted streak diamond)
##   11 = ui_streak_gem_off.png  (recessed smoked crystal gem socket)

const SHADER_CODE := """
shader_type canvas_item;
uniform int kind = 0;

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
	return length(pa - ba * h);
}

float sd_circle(vec2 p, float r) {
	return length(p) - r;
}

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float sd_tri(vec2 p, vec2 a, vec2 b, vec2 c, float r) {
	vec2 e0 = b - a, e1 = c - b, e2 = a - c;
	vec2 v0 = p - a, v1 = p - b, v2 = p - c;
	vec2 pq0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
	vec2 pq1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
	vec2 pq2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(min(vec2(dot(pq0, pq0), s * (v0.x * e0.y - v0.y * e0.x)),
	                 vec2(dot(pq1, pq1), s * (v1.x * e1.y - v1.y * e1.x))),
	                 vec2(dot(pq2, pq2), s * (v2.x * e2.y - v2.y * e2.x)));
	return -sqrt(d.x) * sign(d.y) - r;
}

float sd_ring(vec2 p, float r, float w) {
	return abs(length(p) - r) - w;
}

float sd_drop(vec2 p, float s) {
	p /= s;
	vec2 q = vec2(abs(p.x), p.y);
	float bulb = length(q - vec2(0.0, 0.22)) - 0.42;
	float spire = sd_tri(vec2(q.x, p.y), vec2(0.0, -0.68), vec2(-0.40, 0.14), vec2(0.40, 0.14), 0.04);
	// smooth union
	float k = 0.14;
	float h = clamp(0.5 + 0.5 * (spire - bulb) / k, 0.0, 1.0);
	return (mix(spire, bulb, h) - k * h * (1.0 - h)) * s;
}

float sd_star4(vec2 p, float r, float inner_r) {
	vec2 q = abs(p);
	float d1 = sd_tri(q, vec2(0.0, -r), vec2(-inner_r, 0.0), vec2(inner_r, 0.0), 0.025);
	float d2 = sd_tri(q, vec2(0.0,  r), vec2(-inner_r, 0.0), vec2(inner_r, 0.0), 0.025);
	float d3 = sd_tri(q, vec2(-r, 0.0), vec2(0.0, -inner_r), vec2(0.0, inner_r), 0.025);
	float d4 = sd_tri(q, vec2( r, 0.0), vec2(0.0, -inner_r), vec2(0.0, inner_r), 0.025);
	float c = length(q) - inner_r * 1.15;
	return min(min(min(d1, d2), min(d3, d4)), c);
}

vec4 shade_metal_gem(float d, float dsh, vec2 p, vec3 col_bot, vec3 col_top, vec3 gold_dark, vec3 gold_hi, float rim_w, float spec_str) {
	float m = 1.0 - smoothstep(-0.016, 0.016, d);
	float sh = (1.0 - smoothstep(-0.02, 0.07, dsh)) * 0.44 * (1.0 - m);
	float bezel = smoothstep(-rim_w, -rim_w * 0.40, d);
	float dome = clamp(-d * 3.6, 0.0, 1.0);
	float l = clamp(0.62 - p.y * 0.80 - p.x * 0.28, 0.12, 1.0);
	vec3 metal = mix(gold_dark, gold_hi, l);
	vec3 core = mix(col_bot, col_top, clamp(0.32 + dome * 0.46 - p.y * 0.50 - p.x * 0.18, 0.0, 1.0));
	float spec = exp(-pow(length(p - vec2(-0.18, -0.22)) / 0.20, 2.0)) * spec_str;
	vec3 rgb = mix(core + vec3(1.0, 0.99, 0.94) * spec, metal, bezel);
	rgb = mix(vec3(0.02, 0.04, 0.09), rgb, m);
	return vec4(rgb, clamp(m + sh, 0.0, 1.0));
}

void main() {
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;

	if (kind == 0) {
		// 0: 3D Bidirectional Kinetic Swap Arrows Crest
		float top_shaft = sd_box(p - vec2(-0.08, -0.23), vec2(0.36, 0.095), 0.075);
		float top_head = sd_tri(p, vec2(0.56, -0.23), vec2(0.18, -0.49), vec2(0.18, 0.03), 0.035);
		float a1 = min(top_shaft, top_head);
		float bot_shaft = sd_box(p - vec2(0.08, 0.23), vec2(0.36, 0.095), 0.075);
		float bot_head = sd_tri(p, vec2(-0.56, 0.23), vec2(-0.18, 0.49), vec2(-0.18, -0.03), 0.035);
		float a2 = min(bot_shaft, bot_head);
		float d = min(a1, a2);
		float dsh = d + 0.02;
		vec3 cb = (p.y < 0.0) ? vec3(0.08, 0.62, 0.42) : vec3(0.06, 0.46, 0.72);
		vec3 ct = (p.y < 0.0) ? vec3(0.36, 0.98, 0.72) : vec3(0.38, 0.88, 1.0);
		COLOR = shade_metal_gem(d, dsh, p, cb, ct, vec3(0.62, 0.38, 0.08), vec3(1.0, 0.92, 0.56), 0.050, 0.44);

	} else if (kind == 1) {
		// 1: Interlocked Twin Crystal-Gold Magic Link Rings + Center Star Spark
		vec2 p1 = p - vec2(-0.19, 0.14);
		float a1 = -0.68;
		mat2 r1 = mat2(vec2(cos(a1), -sin(a1)), vec2(sin(a1), cos(a1)));
		p1 = r1 * p1;
		float ring1 = abs(sd_box(p1, vec2(0.32, 0.17), 0.16)) - 0.078;

		vec2 p2 = p - vec2(0.19, -0.14);
		p2 = r1 * p2;
		float ring2 = abs(sd_box(p2, vec2(0.32, 0.17), 0.16)) - 0.078;

		float spark = sd_star4(p, 0.28, 0.08);
		float d = min(min(ring1, ring2), spark);
		float dsh = d + 0.025;
		vec4 res = shade_metal_gem(d, dsh, p, vec3(0.12, 0.54, 0.84), vec3(0.56, 0.96, 1.0), vec3(0.58, 0.36, 0.07), vec3(1.0, 0.94, 0.58), 0.044, 0.48);
		float sp_m = 1.0 - smoothstep(-0.015, 0.015, spark);
		res.rgb = mix(res.rgb, vec3(1.0, 0.94, 0.58), sp_m * 0.88);
		COLOR = res;

	} else if (kind == 2) {
		// 2: Enchanted Golden Filigree Lantern / Glowing Crystal Lightbulb
		float bulb_top = sd_circle(p - vec2(0.0, -0.16), 0.40);
		float bulb_neck = sd_box(p - vec2(0.0, 0.22), vec2(0.17, 0.14), 0.06);
		float k = 0.12;
		float h = clamp(0.5 + 0.5 * (bulb_neck - bulb_top) / k, 0.0, 1.0);
		float glass = mix(bulb_neck, bulb_top, h) - k * h * (1.0 - h);
		float cap = sd_box(p - vec2(0.0, 0.44), vec2(0.16, 0.095), 0.05);
		float tip = sd_circle(p - vec2(0.0, 0.57), 0.08);
		float rays = min(
			min(sd_seg(p, vec2(-0.56, -0.44), vec2(-0.44, -0.34)) - 0.036,
			    sd_seg(p, vec2( 0.56, -0.44), vec2( 0.44, -0.34)) - 0.036),
			min(sd_seg(p, vec2(0.0, -0.68), vec2(0.0, -0.58)) - 0.036,
			    min(sd_seg(p, vec2(-0.62, -0.10), vec2(-0.50, -0.10)) - 0.036,
			        sd_seg(p, vec2( 0.62, -0.10), vec2( 0.50, -0.10)) - 0.036))
		);
		float d = min(min(glass, min(cap, tip)), rays);
		float dsh = min(glass, cap) + 0.03;
		vec4 base = shade_metal_gem(d, dsh, p, vec3(0.95, 0.58, 0.10), vec3(1.0, 0.96, 0.52), vec3(0.55, 0.34, 0.06), vec3(1.0, 0.92, 0.52), 0.048, 0.55);
		// Metallic base screw cap darker bronze-gold
		float cap_m = 1.0 - smoothstep(-0.015, 0.015, min(cap, tip));
		vec3 cap_col = mix(vec3(0.40, 0.25, 0.07), vec3(0.94, 0.78, 0.36), clamp(0.6 - p.x * 0.5, 0.0, 1.0));
		base.rgb = mix(base.rgb, cap_col, cap_m);
		// Warm glowing filament heart
		float fil = exp(-dot(p - vec2(0.0, -0.16), p - vec2(0.0, -0.16)) * 22.0);
		base.rgb += vec3(1.0, 0.98, 0.80) * fil * 0.45 * (1.0 - cap_m);
		COLOR = base;

	} else if (kind == 3) {
		// 3: Sculpted Royal Sapphire & Gold Astral Compass / Shuffle Rose
		float outer = sd_circle(p, 0.56);
		float ring_g = abs(sd_circle(p, 0.48)) - 0.065;
		float needle_n = sd_tri(p, vec2(0.0, -0.50), vec2(-0.14, 0.0), vec2(0.14, 0.0), 0.02);
		float needle_s = sd_tri(p, vec2(0.0,  0.50), vec2(-0.14, 0.0), vec2(0.14, 0.0), 0.02);
		float needle_e = sd_tri(p, vec2( 0.42, 0.0), vec2(0.0, -0.11), vec2(0.0, 0.11), 0.015);
		float needle_w = sd_tri(p, vec2(-0.42, 0.0), vec2(0.0, -0.11), vec2(0.0, 0.11), 0.015);
		float hub = sd_circle(p, 0.12);
		float d = outer;
		vec4 base = shade_metal_gem(d, d + 0.03, p, vec3(0.05, 0.34, 0.62), vec3(0.24, 0.78, 0.98), vec3(0.56, 0.34, 0.07), vec3(1.0, 0.92, 0.54), 0.095, 0.38);
		float rose = min(min(needle_n, needle_s), min(needle_e, needle_w));
		float m_n = 1.0 - smoothstep(-0.012, 0.012, needle_n);
		float m_s = 1.0 - smoothstep(-0.012, 0.012, min(needle_s, min(needle_e, needle_w)));
		float m_hub = 1.0 - smoothstep(-0.012, 0.012, hub);
		base.rgb = mix(base.rgb, vec3(1.0, 0.42, 0.36), m_n * 0.92);
		base.rgb = mix(base.rgb, vec3(0.96, 0.98, 1.0), m_s * 0.90);
		base.rgb = mix(base.rgb, vec3(1.0, 0.88, 0.42), m_hub);
		COLOR = base;

	} else if (kind == 4) {
		// 4: Sculpted World Globe Crest + Ivory-Gold Return Chevron
		float globe = sd_circle(p - vec2(0.10, 0.0), 0.46);
		float lat = min(abs(p.y) - 0.025, abs(length(p - vec2(0.10, 0.0)) * vec2(1.8, 1.0).x - 0.24) - 0.02);
		float arr = min(
			sd_seg(p, vec2(-0.56, 0.0), vec2(-0.18, 0.0)) - 0.075,
			min(sd_seg(p, vec2(-0.56, 0.0), vec2(-0.34, -0.22)) - 0.068,
			    sd_seg(p, vec2(-0.56, 0.0), vec2(-0.34,  0.22)) - 0.068)
		);
		float d = min(globe, arr);
		vec4 base = shade_metal_gem(d, d + 0.03, p, vec3(0.06, 0.44, 0.68), vec3(0.32, 0.88, 0.98), vec3(0.56, 0.35, 0.08), vec3(1.0, 0.92, 0.56), 0.065, 0.42);
		// Highlight return arrow in warm pearl-gold
		float ma = 1.0 - smoothstep(-0.014, 0.014, arr);
		base.rgb = mix(base.rgb, mix(vec3(0.92, 0.78, 0.40), vec3(1.0, 0.98, 0.92), clamp(0.65 - p.y, 0.0, 1.0)), ma);
		COLOR = base;

	} else if (kind == 5) {
		// 5: Fourfold Elemental Compass Rose ("All"): Aqua top, Flame right, Ice bottom, Gold Star left
		float ring = abs(sd_circle(p, 0.44)) - 0.06;
		float top_g = sd_circle(p - vec2(0.0, -0.44), 0.17);
		float right_g = sd_circle(p - vec2(0.44, 0.0), 0.17);
		float bot_g = sd_circle(p - vec2(0.0, 0.44), 0.17);
		float left_g = sd_circle(p - vec2(-0.44, 0.0), 0.17);
		float center_star = sd_star4(p, 0.30, 0.10);
		float d = min(min(ring, center_star), min(min(top_g, right_g), min(bot_g, left_g)));
		vec4 c = shade_metal_gem(d, d + 0.025, p, vec3(0.56, 0.38, 0.12), vec3(1.0, 0.92, 0.56), vec3(0.45, 0.28, 0.06), vec3(1.0, 0.96, 0.74), 0.045, 0.45);
		c.rgb = mix(c.rgb, vec3(0.24, 0.92, 0.88), (1.0 - smoothstep(-0.015, 0.015, top_g + 0.03)));
		c.rgb = mix(c.rgb, vec3(1.0, 0.48, 0.18),  (1.0 - smoothstep(-0.015, 0.015, right_g + 0.03)));
		c.rgb = mix(c.rgb, vec3(0.52, 0.88, 1.0),  (1.0 - smoothstep(-0.015, 0.015, bot_g + 0.03)));
		c.rgb = mix(c.rgb, vec3(1.0, 0.88, 0.42),  (1.0 - smoothstep(-0.015, 0.015, left_g + 0.03)));
		COLOR = c;

	} else if (kind == 6) {
		// 6: Ocean Magical Water Droplet + Pearl Highlight
		float d = sd_drop(p, 0.92);
		COLOR = shade_metal_gem(d, d + 0.03, p, vec3(0.05, 0.58, 0.74), vec3(0.52, 0.98, 0.94), vec3(0.68, 0.86, 0.88), vec3(1.0, 0.99, 0.94), 0.052, 0.62);

	} else if (kind == 7) {
		// 7: Fire Blazing 3-Tongue Flame Crest (all tongues licking UPWARD cleanly)
		vec2 fp = p;
		fp.x -= sin((fp.y - 0.1) * 3.1) * 0.10 * clamp(0.42 - fp.y, 0.0, 1.0);
		float main_f = sd_drop(fp * vec2(1.08, 0.90) - vec2(0.0, 0.02), 0.94);
		// Left & right secondary flame tongues curving up & inward from a unified rounded base
		vec2 lp = (p - vec2(-0.22, -0.02)) * mat2(vec2(0.92, -0.39), vec2(0.39, 0.92));
		float side_l = sd_drop(lp * vec2(1.38, 0.98), 0.56);
		vec2 rp = (p - vec2(0.22, -0.04)) * mat2(vec2(0.92, 0.39), vec2(-0.39, 0.92));
		float side_r = sd_drop(rp * vec2(1.38, 0.98), 0.60);
		float k = 0.08;
		float h1 = clamp(0.5 + 0.5 * (side_l - main_f) / k, 0.0, 1.0);
		float d1 = mix(side_l, main_f, h1) - k * h1 * (1.0 - h1);
		float h2 = clamp(0.5 + 0.5 * (side_r - d1) / k, 0.0, 1.0);
		float d = mix(side_r, d1, h2) - k * h2 * (1.0 - h2);
		vec4 base = shade_metal_gem(d, d + 0.03, p, vec3(0.86, 0.18, 0.04), vec3(1.0, 0.86, 0.22), vec3(0.56, 0.24, 0.04), vec3(1.0, 0.88, 0.44), 0.046, 0.48);
		// Bright incandescent inner flame teardrop
		float core_d = sd_drop(p * vec2(1.32, 1.04) - vec2(0.0, 0.14), 0.50);
		float core_m = 1.0 - smoothstep(-0.04, 0.04, core_d);
		base.rgb = mix(base.rgb, vec3(1.0, 0.97, 0.72), core_m * 0.80 * (1.0 - smoothstep(-0.02, 0.01, d)));
		COLOR = base;

	} else if (kind == 8) {
		// 8: Ice 6-Point Crystalline Snowflake Gem
		float d = 10.0;
		for (int i = 0; i < 3; i++) {
			float a = float(i) * 1.04719755;
			mat2 rm = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
			vec2 rp = rm * p;
			float bar = sd_seg(rp, vec2(0.0, -0.58), vec2(0.0, 0.58)) - 0.062;
			float tip1 = sd_seg(vec2(abs(rp.x), rp.y), vec2(0.0, 0.34), vec2(0.18, 0.48)) - 0.042;
			float tip2 = sd_seg(vec2(abs(rp.x), -rp.y), vec2(0.0, 0.34), vec2(0.18, 0.48)) - 0.042;
			d = min(d, min(bar, min(tip1, tip2)));
		}
		float hub = sd_circle(p, 0.16);
		d = min(d, hub);
		COLOR = shade_metal_gem(d, d + 0.025, p, vec3(0.24, 0.68, 0.96), vec3(0.86, 0.98, 1.0), vec3(0.46, 0.64, 0.82), vec3(0.96, 0.99, 1.0), 0.036, 0.58);

	} else if (kind == 9) {
		// 9: Heaven Celestial Star & Angel Wings
		vec2 q = vec2(abs(p.x), p.y);
		float w_top = sd_seg(q, vec2(0.12, 0.06), vec2(0.62, -0.26)) - 0.115;
		float w_mid = sd_seg(q, vec2(0.12, 0.14), vec2(0.52, -0.02)) - 0.095;
		float w_bot = sd_seg(q, vec2(0.12, 0.22), vec2(0.38,  0.16)) - 0.075;
		float star = sd_star4(p - vec2(0.0, -0.06), 0.44, 0.13);
		float d = min(star, min(w_top, min(w_mid, w_bot)));
		vec4 base = shade_metal_gem(d, d + 0.03, p, vec3(0.92, 0.72, 0.28), vec3(1.0, 0.98, 0.86), vec3(0.66, 0.46, 0.10), vec3(1.0, 0.97, 0.80), 0.042, 0.52);
		float m_star = 1.0 - smoothstep(-0.015, 0.015, star);
		base.rgb = mix(base.rgb, mix(vec3(1.0, 0.80, 0.26), vec3(1.0, 0.99, 0.84), clamp(0.6 - p.y, 0.0, 1.0)), m_star * 0.72);
		COLOR = base;

	} else if (kind == 10) {
		// 10: Active Faceted Emerald-Gold Streak Diamond
		vec2 q = abs(p);
		float dia = (q.x * 0.96 + q.y * 0.78) - 0.58;
		vec4 base = shade_metal_gem(dia, dia + 0.03, p, vec3(0.08, 0.74, 0.48), vec3(0.46, 1.0, 0.78), vec3(0.62, 0.40, 0.08), vec3(1.0, 0.94, 0.58), 0.085, 0.65);
		// Facet inner bevel sparkle
		float facet = smoothstep(0.03, 0.0, abs((q.x * 0.96 + q.y * 0.78) - 0.36));
		base.rgb += vec3(0.90, 1.0, 0.94) * facet * 0.35 * (1.0 - smoothstep(-0.02, 0.01, dia));
		COLOR = base;

	} else if (kind == 11) {
		// 11: Inactive Smoked Sapphire Socket Diamond
		vec2 q = abs(p);
		float dia = (q.x * 0.96 + q.y * 0.78) - 0.56;
		COLOR = shade_metal_gem(dia, dia + 0.02, p, vec3(0.06, 0.14, 0.24), vec3(0.14, 0.28, 0.42), vec3(0.24, 0.34, 0.44), vec3(0.48, 0.60, 0.72), 0.075, 0.18);

	} else {
		// 12: 3D Fantasy Home House Crest + Ivory-Gold Left Return Arrow
		float roof = sd_tri(p, vec2(0.14, -0.50), vec2(-0.34, -0.02), vec2(0.62, -0.02), 0.045);
		float house_b = sd_box(p - vec2(0.14, 0.24), vec2(0.32, 0.26), 0.07);
		float door = sd_box(p - vec2(0.14, 0.33), vec2(0.11, 0.17), 0.05);
		float home_d = min(roof, house_b);
		float arr = min(
			sd_seg(p, vec2(-0.62, 0.08), vec2(-0.22, 0.08)) - 0.075,
			min(sd_seg(p, vec2(-0.62, 0.08), vec2(-0.40, -0.14)) - 0.068,
			    sd_seg(p, vec2(-0.62, 0.08), vec2(-0.40,  0.30)) - 0.068)
		);
		float d = min(home_d, arr);
		vec4 base = shade_metal_gem(d, d + 0.03, p, vec3(0.08, 0.48, 0.72), vec3(0.38, 0.92, 0.98), vec3(0.56, 0.35, 0.08), vec3(1.0, 0.92, 0.56), 0.065, 0.42);
		float md = 1.0 - smoothstep(-0.012, 0.012, door);
		base.rgb = mix(base.rgb, vec3(0.32, 0.18, 0.05), md * 0.85);
		float ma = 1.0 - smoothstep(-0.014, 0.014, arr);
		base.rgb = mix(base.rgb, mix(vec3(0.94, 0.80, 0.40), vec3(1.0, 0.98, 0.92), clamp(0.65 - p.y, 0.0, 1.0)), ma);
		COLOR = base;
	}
}
"""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://assets/textures/ui_hud")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var targets := [
		{"kind": 0,  "path": "res://assets/textures/ui_hud/ui_moves_arrows.png"},
		{"kind": 1,  "path": "res://assets/textures/ui_hud/ui_booster_link.png"},
		{"kind": 2,  "path": "res://assets/textures/ui_hud/ui_booster_hint.png"},
		{"kind": 3,  "path": "res://assets/textures/ui_hud/ui_booster_shuffle.png"},
		{"kind": 4,  "path": "res://assets/textures/ui_hud/ui_world_back.png"},
		{"kind": 5,  "path": "res://assets/textures/ui_hud/ui_elem_all.png"},
		{"kind": 6,  "path": "res://assets/textures/ui_hud/ui_elem_ocean.png"},
		{"kind": 7,  "path": "res://assets/textures/ui_hud/ui_elem_fire.png"},
		{"kind": 8,  "path": "res://assets/textures/ui_hud/ui_elem_ice.png"},
		{"kind": 9,  "path": "res://assets/textures/ui_hud/ui_elem_heaven.png"},
		{"kind": 10, "path": "res://assets/textures/ui_hud/ui_streak_gem_on.png"},
		{"kind": 11, "path": "res://assets/textures/ui_hud/ui_streak_gem_off.png"},
		{"kind": 12, "path": "res://assets/textures/ui_hud/ui_home_back.png"},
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
