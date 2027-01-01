shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform int hour;
uniform float brightness = 1.;
uniform float warmth = 1.;
uniform float haze = 1.;
// Weather closing in, and the color of the air.
uniform float murk = 0.;
uniform float overcast = 0.;
uniform vec3 air;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	float distance_km = length((pos-CAMERA_POSITION_WORLD).xz) * .001;
	float mist = exp(-max(0.,pos.y-7.)*.044);
	float fold = texture(grain, pos.zy*vec2(.00056,.0012)).r;
	float depth = smoothstep(.15,1.12,distance_km);
	vec3 ridge = mix(vec3(.004,.013,.032),vec3(.059,.079,.154),depth);
	ridge *= .90 + .15*fold;
	ridge += vec3(.022,.031,.05)*mist*haze*(.66+.45*fold);
	ridge += vec3(.039,.014,.021)*warmth*depth;
	if(hour==1) ridge = ridge*vec3(.07,.135,.23)+vec3(.001,.003,.009)*mist;
	if(hour==2) ridge = ridge*.57+mix(vec3(.019,.042,.062),vec3(.19,.139,.11),depth)
			+vec3(.108,.102,.11)*haze*mist;
	ridge *= 1.-.35*overcast;
	float far=murk>0.?1.-exp(-distance_km*(1.2+22.*murk*murk)*smoothstep(0.,.3,murk)):0.;
	ALBEDO = mix(ridge * brightness,air,far);
}
