shader_type spatial;
render_mode unshaded,cull_back;
#include "roadside.gdshaderinc"
// One layer of heights per loaded tile. The mesh is a flat square shared by
// them all and this raises it.
uniform sampler2DArray heights : filter_linear,repeat_disable;
uniform sampler2DArray notes : filter_linear,repeat_disable;
uniform float res = 1.;
uniform float samples = 131.;
instance uniform int layer = 0;
varying vec3 pos;
varying vec3 uv;
void vertex(){
	uv=vec3((VERTEX.xz/res+1.5)/samples,float(layer));
	float h=textureLod(heights,uv,0.).r;
	// Duck under the pavement strip. Distance to the road is in eighths.
	float apart=textureLod(notes,uv,0.).r*31.875;
	h-=.5*(1.-smoothstep(6.3,7.6,apart))+1.2*(1.-smoothstep(3.,6.,apart));
	VERTEX.y=h+VERTEX.y*(3.+res*.9);
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float e=1./samples;
	float dx=textureLod(heights,uv+vec3(e,0.,0.),0.).r-textureLod(heights,uv-vec3(e,0.,0.),0.).r;
	float dz=textureLod(heights,uv+vec3(0.,e,0.),0.).r-textureLod(heights,uv-vec3(0.,e,0.),0.).r;
	vec3 n=normalize(vec3(-dx,2.*res,-dz));
	float cover=texture(notes,uv).g;
	ALBEDO=forest_floor(pos,n,cover,beams(pos),distance(pos,CAMERA_POSITION_WORLD));
}
