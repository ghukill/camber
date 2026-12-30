shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.5) = 1.0;
uniform float softness : hint_range(0.0, 1.0) = 0.7;
uniform float halation : hint_range(0.0, 1.0) = 0.58;
uniform float scanlines : hint_range(0.0, 0.3) = 0.022;
uniform float grain : hint_range(0.0, 0.07) = 0.027;
uniform bool heavy_crt = false;

// Display-space RGB multipliers. Keep the moonlit blues and amber bulbs distinct.
group_uniforms Palette;
uniform vec3 shadow_tint = vec3(0.96, 1.025, 1.05);
uniform vec3 light_tint = vec3(1.09, 1.01, 0.91);
uniform float saturation : hint_range(0.0, 1.5) = 1.06;
group_uniforms;

float noise(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

void fragment() {
	vec2 xy = SCREEN_UV * 2.0 - 1.0;
	float radius = dot(xy, xy);
	vec2 uv = .5 + .5 * xy * (1.0 + .016 * strength * (radius - 2.0));
	// Use a fixed apparent beam width as the window changes size.
	float scale = max(0.7, 1.0 / (900.0 * SCREEN_PIXEL_SIZE.y));
	vec2 dx = vec2(SCREEN_PIXEL_SIZE.x * scale, 0.);
	vec2 dy = vec2(0., SCREEN_PIXEL_SIZE.y * scale);
	float spread = strength * softness;
	vec3 core = textureLod(picture, uv, 0.).rgb;
	vec3 left = textureLod(picture, uv - dx * 1.45, 0.).rgb;
	vec3 right = textureLod(picture, uv + dx * 1.45, 0.).rgb;
	vec3 vertical = textureLod(picture, uv + dy, 0.).rgb + textureLod(picture, uv - dy, 0.).rgb;
	vec3 beam = mix(core, (left + right) * .33 + vertical * .17, spread * .79);
	beam.rb += (left.rb - right.rb) * vec2(.13,-.11) * spread;
	// A narrow luminous edge and a wider halo on bright instruments and lights.
	float lod = log2(scale);
	vec3 near_glow = textureLod(picture, uv, 2.0 + lod).rgb;
	vec3 far_glow = textureLod(picture, uv, 4.1 + lod).rgb;
	vec3 glow = max(near_glow - .115, 0.) * .48 + max(far_glow - .09, 0.) * .27;
	glow += max(core - .48, 0.) * .33;
	beam += halation * strength * glow * vec3(1.12, .95, .84);
	float luma = dot(beam, vec3(.299, .587, .114));
	beam = mix(vec3(luma), beam, saturation);
	beam *= mix(shadow_tint, light_tint, smoothstep(.075, .64, luma));
	beam *= 1.0 - .114 * radius * strength;
	// Resolve the scan pattern on whole pixel rows to prevent moire while resizing.
	float period = max(3., round(3.35 * scale));
	float row = cos(TAU * (FRAGCOORD.y - .5) / period);
	float lines = heavy_crt ? .092 : scanlines;
	beam *= 1.0 + row * strength * lines * (1.0 - clamp(luma, .0, .85));
	// Reseed each film frame so grain doesn't crawl diagonally across the glass.
	float frame = mod(floor(TIME * 24.), 4096.);
	vec2 seed = floor(512. * vec2(noise(vec2(frame, 7.)), noise(vec2(31., frame))));
	float fine = noise(floor(FRAGCOORD.xy) + seed) - .5;
	float fleck = noise(floor(FRAGCOORD.xy / max(1.6, 1.3 * scale)) - seed) - .5;
	float film = (fine + .45 * fleck) * (.64 + .36 * smoothstep(.035, .25, luma));
	beam += (heavy_crt ? fine * .018 : film * grain) * strength;
	COLOR = vec4(beam, 1.);
}
