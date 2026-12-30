shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX.xy*=.16+.48*(1.-COLOR.a);
}
void fragment(){
	float d=length(UV-.5);
	ALBEDO=vec3(.46,.52,.58);
	ALPHA=.078*COLOR.a*(1.-smoothstep(.04,.5,d));
}
