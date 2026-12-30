shader_type spatial;
render_mode cull_disabled;
uniform float wind = 0.0;
void vertex(){
	// UV.y measures flexibility from an anchored stem to the tip.
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float sway = sin(p.x*.38+p.z*.21+TIME*1.03)+.36*sin(p.z*.51+TIME*2.28);
	VERTEX.x += UV.y*wind*sway;
	VERTEX.z += UV.y*wind*.54*cos(p.x*.29+TIME*1.22);
}
void fragment(){
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .92;
	SPECULAR = .12;
}
