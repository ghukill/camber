shader_type fog;
uniform sampler2D grain : repeat_enable, filter_linear;
uniform vec3 tint;
uniform float density = 1.;
void fog() {
	vec3 local = UVW*2.-1.;
	float edge = max(0.,1.-dot(local,local));
	vec2 wind = WORLD_POSITION.xz*.008 + vec2(.0008,.0003)*TIME;
	float n = textureLod(grain,wind,0.).r;
	DENSITY = density*.045*edge*edge*(.12+1.8*n);
	ALBEDO = vec3(.51,.62,.8);
	EMISSION = tint;
}
