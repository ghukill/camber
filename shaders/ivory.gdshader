shader_type spatial;
render_mode cull_disabled;

uniform vec4 paint : source_color;
varying vec3 panel;

void vertex() {
	panel = VERTEX;
}

void fragment() {
	// A faded band of road spray below the rubbing strip. Keep the
	// flecks in panel coordinates so they travel with the doors.
	float h = panel.y;
	float streak = sin(panel.z * 19. + h * 6.) * .012 + sin(panel.z * 47.) * .005;
	vec2 cell = floor(panel.zy * vec2(143., 208.));
	float grit = fract(sin(dot(cell, vec2(63.1, 19.7))) * 4375.);
	float spray = 1. - smoothstep(-.27, .025, h + streak);
	float dust = spray * (.24 + .22 * grit + .27 * step(.945, grit));
	ALBEDO = mix(paint.rgb, vec3(.17,.125,.085), dust);
	ROUGHNESS = .46 + .3 * spray;
}
