shader_type spatial;
render_mode unshaded,cull_disabled;
#include "roadside.gdshaderinc"
// UV is the offset from the centre line and the station. UV2.x is how much
// the trees close over the road. The pavement follows shaders/surface.gdshader.
uniform float edge_line = 3.34;
uniform float pavement = 3.72;
varying vec3 pos;
varying vec3 up;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up=NORMAL;
}
void fragment(){
	vec2 p=pos.xz;
	float t=UV.x;
	float s=UV.y;
	float n=texture(grain,p*.034).r;
	float q=texture(grain,p*.4).r;
	float w=texture(grain,vec2(t*.1,s*.8)).r;
	float dist=distance(pos,CAMERA_POSITION_WORLD);
	float beam=beams(pos);
	vec3 warm=tungsten();
	float open_sky=1.-.8*UV2.x;
	vec3 light=skylight()*open_sky+warm*beam;
	if(backing) light+=vec3(1.,.95,.86)*1.2*backup_lamps(pos-car,aim);
	float edge=abs(t)+.16*q+.06*n+.05*sin(s*2.7)+.05*sin(s*.49);
	float rut=abs(abs(abs(t)-1.72)-.73);
	float tire_track=1.-smoothstep(.05,.36,rut);
	float wet=smoothstep(.34,.64,n+.17*(w-.5)-.085*tire_track);
	float pool=smoothstep(.61,.68,n+.105*(q-.5));
	float reflection=pow(1.-clamp(abs(VIEW.y),0.,1.),6.);
	vec3 c=vec3(.046,.055,.074)*(.39+q)*light*(1.-.32*wet);
	vec3 sky=mix(vec3(.036,.071,.14),vec3(.24*warmth,.136,.146),smoothstep(14.,88.,dist));
	if(hour==1) sky*=vec3(.06,.14,.26);
	if(hour==2) sky=vec3(.22,.21,.24);
	c+=sky*brightness*open_sky*wetness*reflection*(.065+wet*.71+pool*.61)*(.45+w);
	c+=warm*beam*wetness*pool*.052*w;
	float aa=clamp(fwidth(t),.003,.12);
	float crack=abs(fract(s*.078+.026*n+.004*q)-.5);
	float seam=abs(t-1.37-.21*sin(s*.87)-.24*n);
	c*=1.-.5*(1.-smoothstep(.009,.04+aa,seam))*smoothstep(.45,.62,n);
	c*=1.-.5*(1.-smoothstep(.001,.004+fwidth(s)*.056,crack))*(1.-smoothstep(7.,30.,dist));
	// Double yellow nearly the whole way. Nobody passes along the lake.
	float stripe=min(abs(abs(t)-.098)-.049,abs(abs(t)-edge_line)-.055);
	vec3 paint=abs(t)<2.?vec3(1.,.52,.044):vec3(.9,.89,.78);
	float wear=smoothstep(.12,.32,q+.12*(n-.5));
	c=mix(c,paint*light*(.34+.87*q),wear*(1.-smoothstep(-aa,aa,stripe+.022*(q-.5))));
	// A narrow lip of gravel, then needles and moss.
	vec3 gravel=vec3(.155,.14,.118)*(.14+q*q*1.72+n*.42)*light;
	c=mix(c,gravel,smoothstep(pavement,pavement+.12,edge));
	float wild=smoothstep(4.7,5.7,abs(t)+.9*(q-.5)+.5*(n-.5));
	if(wild>0.) c=mix(c,forest_floor(pos,normalize(up),UV2.x,beam,dist),wild);
	vec2 a=other_aim.xz;
	vec2 dv=p-other.xz;
	float spec=abs(abs(dot(dv,vec2(a.y,-a.x)))-.58);
	c+=vec3(1.,.53,.2)*exp(-spec*4.)*smoothstep(0.,2.,dot(dv,a))*(1.-smoothstep(2.,19.,dot(dv,a)))*w*wetness*step(edge,pavement);
	// Shadow under the body and the four tires.
	vec2 delta=p-car.xz;
	vec2 local=abs(vec2(dot(delta,vec2(aim.z,-aim.x)),dot(delta,aim.xz)));
	float body=(1.-smoothstep(.64,1.14,local.x))*(1.-smoothstep(1.62,2.43,local.y));
	float contact=1.-smoothstep(.05,.27,length((local-vec2(.775,1.21))*vec2(1.2,.85)));
	c*=(1.-.83*body)*(1.-.93*contact);
	ALBEDO=c;
}
