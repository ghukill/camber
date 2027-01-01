shader_type spatial;
render_mode cull_disabled;

// Dark glass with a few flecks in it that catch the light in different
// colors as you move past. They were in the sun band along the top of the
// Beretta’s windshield and all over the glass behind the doors.
uniform vec4 tint : source_color = vec4(.17,.22,.275,1.);
uniform vec4 band_tint : source_color = vec4(.07,.13,.2,1.);
// The flecks start fading in at the first height and are full at the second.
uniform vec2 band = vec2(-9.,-8.);
uniform float band_color = 0.;
// 1 for the side windows, where the pane runs along the car.
uniform float sideways = 0.;
uniform float amount = 1.;
varying vec3 pane;

vec3 mix3(vec3 p) {
	p = fract(p * vec3(.1031, .1030, .0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

vec3 rainbow(float h) {
	return clamp(abs(fract(h + vec3(0., .667, .333)) * 6. - 3.) - 1., 0., 1.);
}

void vertex() {
	pane = VERTEX;
}

void fragment() {
	float deep = smoothstep(band.x, band.y, pane.y);
	vec2 p = mix(vec2(pane.x, pane.y * 1.4 - pane.z), vec2(pane.z, pane.y), sideways) * 105.;
	vec2 cell = floor(p);
	vec3 luck = mix3(vec3(cell, 7.));
	vec3 more = mix3(vec3(cell, 31.));
	vec2 spot = fract(p) - .25 - .5 * luck.xy;
	// Far away the flecks are smaller than a pixel. Let them blend together.
	float wide = max(fwidth(p.x), fwidth(p.y));
	float dot_size = .17 + .12 * more.x;
	float fleck = (1. - smoothstep(dot_size - .5 * wide, dot_size + .5 * wide + .05, length(spot))) / (1. + wide * wide);
	// Each one is a tiny mirror with its own tilt, so only some show at once.
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz);
	float swing = dot(eye, normalize(luck - .5)) * 9. + luck.z * 6.283;
	float glint = pow(.5 + .5 * sin(swing), 7.);
	vec3 hue = mix(vec3(1.), rainbow(luck.z + .35 * swing), .9);
	float shown = deep * amount * fleck * step(.79, more.y) * (.12 + .88 * glint);
	// They shine with whatever light there is, so they sleep at night.
	ALBEDO = mix(mix(tint.rgb, band_tint.rgb, deep * band_color), hue * 1.2, shown);
	METALLIC = mix(.3, .55, shown);
	ROUGHNESS = mix(.13, .5, shown);
}
