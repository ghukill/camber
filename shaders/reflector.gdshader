shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 car;
uniform vec3 aim;
uniform vec3 paint : source_color;
uniform float gain = 3.6;
uniform float intensity = 1.;
uniform float reach = 57.;
varying vec3 p;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 delta=p-car;
	float forward=dot(delta,aim);
	float lateral=abs(dot(delta.xz,vec2(-aim.z,aim.x)));
	float edge=1.-smoothstep(.12*max(forward,0.)+1.,.34*max(forward,0.)+2.,lateral);
	float height=1.-smoothstep(1.7,4.2,abs(delta.y-aim.y*forward));
	float facing = max(0.,dot(normalize(CAMERA_POSITION_WORLD-p),-aim));
	float distance_fade = smoothstep(1.,6.,forward)*(1.-smoothstep(reach*.57,reach,forward));
	ALBEDO=paint*(.052+gain*intensity*height*edge*facing*distance_fade);
}
