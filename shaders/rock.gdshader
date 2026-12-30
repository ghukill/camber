shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex(){
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 q = vec2(p.z+p.x*.49,p.y+.13*p.z);
	float flecks = texture(noise_map,q*.21).r;
	float strata = texture(noise_map,q*vec2(.025,.18)+.01*flecks).r;
	float moss = texture(noise_map,q*.063).r;
	float slope = abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y);
	vec3 shale = vec3(.046,.041,.034)*(.46+strata*1.04);
	vec3 green = vec3(.043,.073,.019)*(.72+flecks*.61);
	float cover = smoothstep(.69,.92,moss+.36*slope+.09*flecks);
	ALBEDO = mix(shale,green,cover)*(.46+.68*flecks+.16*strata);
	ROUGHNESS = .94;
	SPECULAR = .06;
}
