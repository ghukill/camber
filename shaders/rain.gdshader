shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_add,fog_disabled,shadows_disabled;
// A box of falling drops that stays around the camera. Each one hangs in the
// world as the camera goes by, drawn as a streak the way it seems to move.
uniform vec3 car;
uniform vec3 aim;
uniform vec3 rush;
uniform vec3 other;
uniform vec3 other_aim;
uniform int hour;
uniform float brightness = 1.;
uniform float lamp = 1.;
uniform float wind = 1.2;
const vec3 BOX = vec3(20.,10.,20.);
varying vec3 tone;
varying float fade;
vec3 luck(float i){
	vec3 h=fract(vec3(i)*vec3(.1031,.1030,.0973)+.13);
	h+=dot(h,h.yzx+33.33);
	return fract((h.xxy+h.yzz)*h.zyx);
}
float cone(vec3 v, vec3 a){
	float f=dot(v,a);
	float x=length(v-a*f);
	return smoothstep(.8,2.4,f)*exp(-.1*max(f,0.))*(1.-smoothstep(.4+.2*f,1.2+.42*f,x));
}
void vertex(){
	vec3 seed=luck(float(INSTANCE_ID)+1.);
	float size=.75+.5*seed.y;
	vec3 fall=vec3(wind,-8.6*size,wind*.4);
	vec3 eye=CAMERA_POSITION_WORLD;
	vec3 middle=eye-rush*.12;
	vec3 p=seed*BOX+fract(TIME*fall/BOX)*BOX;
	p=mod(p-middle+BOX*.5,BOX)-BOX*.5+middle;
	// Dry inside the car.
	vec3 v=p-car;
	vec2 inside=abs(vec2(dot(v.xz,normalize(vec2(aim.z,-aim.x))),dot(v.xz,normalize(aim.xz))));
	bool dry=inside.x<.95&&inside.y<2.45&&v.y<1.3&&v.y>-1.;
	vec3 streak=fall+rush;
	float pace=length(streak);
	streak/=max(pace,.01);
	vec3 side=normalize(cross(streak,p-eye)+vec3(1e-5));
	float d=distance(p,eye);
	vec3 at=p+streak*(UV.y-.5)*clamp(pace*.02,.1,.85)+side*(UV.x-.5)*(.0035+.0009*d);
	VERTEX=dry||d<.3?vec3(0.,-9999.,0.):(inverse(MODEL_MATRIX)*vec4(at,1.)).xyz;
	vec3 sky=(hour==1?vec3(.007,.011,.019):(hour==2?vec3(.11,.116,.125):vec3(.036,.049,.072)))*brightness;
	float beam=cone(v,aim)*lamp+cone(p-other,other_aim)*.8;
	tone=sky+vec3(1.,.8,.55)*beam*.34;
	fade=(1.-smoothstep(6.,10.,d))*smoothstep(.3,1.1,d);
}
void fragment(){
	float across=1.-abs(UV.x*2.-1.);
	ALBEDO=tone*fade*across*(.35+.65*sin(UV.y*3.1416));
}
