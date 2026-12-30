shader_type spatial;
render_mode cull_disabled;
uniform float compression;
uniform vec3 up;
void vertex(){
	// Flex at the bottom of the casing, even as the tread turns.
	float h=-dot(VERTEX,up);
	float bulge=smoothstep(.155,.264,h)*compression;
	VERTEX.x+=sign(VERTEX.x)*bulge*.46;
	VERTEX+=up*(max(0.,h-(.29-compression))-bulge);
}
void fragment(){
	ALBEDO=vec3(.0144,.0144,.0212);
	ROUGHNESS=.78;
}
