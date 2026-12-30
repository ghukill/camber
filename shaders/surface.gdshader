shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 car;
uniform vec3 aim;
uniform vec3 other;
uniform vec3 other_aim;
uniform bool headlights = true;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float lamps(vec3 v, vec3 a){
	float f=dot(v.xz,a.xz);
	float x=abs(dot(v.xz,vec2(a.z,-a.x)));
	return smoothstep(.4,2.,f)*(1.-smoothstep(12.,48.,f))*(1.-smoothstep(.8+f*.13,2.+f*.39,x))*(.25+1.75*exp(-.12*f))*(1.-smoothstep(.6,3.,abs(v.y-f*a.y)));
}
void fragment(){
	vec2 p=pos.xz;
	float t=UV.x;
	float n=texture(grain,p*.034).r;
	float q=texture(grain,p*.4).r;
	float w=texture(grain,p*vec2(.1,.8)).r;
	float far=smoothstep(18.,125.,distance(pos,CAMERA_POSITION_WORLD));
	float beam=lamps(pos-other,other_aim)*.8;
	if(headlights) beam+=lamps(pos-car,aim);
	vec3 light=vec3(.12,.175,.32)+vec3(1.,.69,.34)*beam;
	vec3 c;
	if(UV.y<.5){
		float edge=abs(t)+.13*q;
		float wet=smoothstep(.35,.65,n+.17*(w-.5));
		float reflection=pow(1.-clamp(abs(VIEW.y),0.,1.),7.);
		c=vec3(.045,.056,.078)*(.42+q)*light;
		c+=mix(vec3(.042,.073,.14),vec3(.26,.18,.15),far)*reflection*(.09+wet*.94)*(.45+w);
		float aa=clamp(fwidth(t),.003,.12);
		float stripe=min(abs(abs(t)-.098)-.049,abs(abs(t)-3.72)-.067);
		vec3 paint=abs(t)<2.?vec3(1.,.52,.044):vec3(.9,.89,.78);
		c=mix(c,paint*light*(.4+.76*q),1.-smoothstep(-aa,aa,stripe));
		c=mix(c,vec3(.165,.116,.084)*(.18+q+n*.4)*light,smoothstep(4.12,4.26,edge));
		vec2 a=other_aim.xz;
		vec2 dv=p-other.xz;
		float spec=abs(abs(dot(dv,vec2(a.y,-a.x)))-.58);
		c+=vec3(1.,.53,.2)*exp(-spec*4.)*smoothstep(0.,2.,dot(dv,a))*(1.-smoothstep(2.,19.,dot(dv,a)))*w;
	}else if(UV.y<1.5){
		c=vec3(.063,.074,.042)*light*(.2+n+q*.38);
	}else{
		float ripple=texture(grain,p*vec2(.8,.06)).r;
		float moon=abs(dot(normalize(pos.xz-CAMERA_POSITION_WORLD.xz),normalize(vec2(1.,.84))));
		c=mix(vec3(.017,.051,.102),vec3(.24,.188,.23),ripple*ripple)*(.5+.7*n);
		c+=vec3(.86,.72,.49)*exp(-moon*19.)*smoothstep(.48,.72,ripple);
	}
	ALBEDO=c;
}
