shader_type spatial;
render_mode cull_disabled;

uniform vec4 paint : source_color;
uniform float metal = 0.;
uniform float rough = .36;
// How much of the land and sky shows in it. Black needs less to stay black.
uniform float shine = .5;
uniform float spray_top = -.05;
varying vec3 panel;

void vertex() {
	panel = VERTEX;
}

void fragment() {
	// A faded band of road spray low on the doors. Keep the flecks in panel
	// coordinates so they travel with the car.
	float h = panel.y;
	float streak = sin(panel.z * 19. + h * 6.) * .012 + sin(panel.z * 47.) * .005;
	vec2 cell = floor(panel.zy * vec2(143., 208.));
	float grit = fract(sin(dot(cell, vec2(63.1, 19.7))) * 4375.);
	float spray = 1. - smoothstep(spray_top - .24, spray_top, h + streak);
	float dust = spray * (.16 + .2 * grit + .22 * step(.945, grit));
	ALBEDO = mix(paint.rgb, vec3(.17,.125,.085), dust);
	SPECULAR = shine;
	METALLIC = metal * (1. - spray);
	ROUGHNESS = rough + .38 * spray;
}
