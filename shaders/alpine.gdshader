shader_type spatial;
render_mode cull_disabled;
varying float frost;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float pocket=sin(root.x*.41-root.z*.16)*7.+sin(p.z*2.5+p.x)*3.;
	float up=abs((MODEL_NORMAL_MATRIX*NORMAL).y);
	frost=smoothstep(90.,142.,root.y+pocket)*smoothstep(.15,.82,up)*step(.9,COLOR.b);
}
void fragment(){
	vec3 bare=mix(vec3(.059,.031,.018),vec3(.012,.041,.038),step(.9,COLOR.b));
	ALBEDO=mix(bare,vec3(.58,.68,.79),frost);
	ROUGHNESS=.96;
	SPECULAR=.08;
}
