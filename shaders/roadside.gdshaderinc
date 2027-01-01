// Shared by the pavement strip and the surveyed ground along a real road, so
// the two match where they meet. The lamps match shaders/surface.gdshader.
uniform vec3 car;
uniform vec3 aim;
uniform vec3 other;
uniform vec3 other_aim;
uniform bool high_beam = false;
uniform bool headlights = true;
uniform bool backing = false;
uniform float lamp_power = 1.;
uniform int hour;
uniform float brightness = 1.;
uniform float warmth = 1.;
uniform float wetness = 1.;
// How hard it is raining, from 0 to 1, and how soaked the ground is.
uniform float rain = 0.;
uniform float soak = 0.;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;

#include "drops.gdshaderinc"

float lamps(vec3 v, vec3 a, bool high){
	float f=dot(v.xz,a.xz);
	float x=abs(dot(v.xz,vec2(a.z,-a.x)));
	float center=1.-smoothstep(.45+.06*f,1.4+.16*f,abs(x-.62));
	float spill=1.-smoothstep(.7+.13*f,2.1+.4*f,x);
	float cutoff=1.-smoothstep(.5,high?4.8:2.4,abs(v.y-f*a.y));
	float distance_gain = high ? 1.-smoothstep(31.,95.,f) : 1.-smoothstep(15.,54.,f);
	return smoothstep(.4,2.,f)*distance_gain*((high?.98:.57)*center+.68*spill)*(.27+1.64*exp(-.12*max(f,0.)))*cutoff;
}
float backup_lamps(vec3 v, vec3 a){
	float f=-dot(v.xz,a.xz)-2.2;
	float x=abs(dot(v.xz,vec2(a.z,-a.x)));
	float width=1.-smoothstep(.5+.35*f,1.5+.75*f,x);
	float cutoff=1.-smoothstep(.6,2.2,abs(v.y-dot(v.xz,a.xz)*a.y));
	return smoothstep(-.1,.9,f)*exp(-.33*max(f,0.))*width*cutoff;
}
float beams(vec3 pos){
	float beam=lamps(pos-other,other_aim,false)*.8;
	if(headlights) beam+=lamps(pos-car,aim,high_beam)*lamp_power;
	return beam;
}
vec3 skylight(){
	return (hour==1 ? vec3(.018,.034,.074) : (hour==2 ? vec3(.56,.57,.65) : vec3(.114,.175,.32)))*brightness;
}
vec3 tungsten(){ return vec3(1.,.68,.34)*vec3(warmth,1.,1.26-.26*warmth); }

// Needles, moss and fern on the slopes, bare rock where it's too steep to
// hold them, and a dark wet band of stones at the waterline.
vec3 forest_floor(vec3 pos, vec3 n, float cover, float beam, float level, float open_land){
	vec2 p=pos.xz;
	float broad=texture(grain,p*.011).r;
	float mid=texture(grain,p*.071+.3).r;
	float fine=texture(grain,p*.63).r;
	float fleck=texture(grain,p*vec2(2.3,1.7)).r;
	vec3 duff=mix(vec3(.041,.027,.016),vec3(.15,.083,.036),fleck*.6+.4*fine);
	vec3 moss=mix(vec3(.024,.046,.012),vec3(.098,.139,.033),fine);
	vec3 c=mix(duff,moss,smoothstep(.36,.62,mid*.6+broad*.4+.1*(fine-.5)));
	vec3 fern=mix(vec3(.018,.043,.011),vec3(.088,.152,.041),fleck);
	c=mix(c,fern,smoothstep(.5,.64,texture(grain,p*.13+.7).r)*.8);
	// Look across the face of a cliff, not down on it.
	vec2 wall=vec2(abs(n.x)>abs(n.z)?p.y:p.x,pos.y);
	float strata=texture(grain,wall*vec2(.06,.31)).r;
	float chip=texture(grain,wall*.47).r;
	vec3 rock=vec3(.118,.112,.104)*(.3+.85*strata+.5*chip);
	rock=mix(rock,moss*.9,smoothstep(.52,.72,texture(grain,wall*.12).r)*.75);
	float steep=1.-smoothstep(.62,.8,n.y+.16*(fine-.5));
	c=mix(c,rock,steep);
	// Grass in the clearings and fields, drier on the rises.
	if(open_land>0.){
		float field=texture(grain,p*.014).r;
		vec3 turf=mix(vec3(.05,.083,.03),vec3(.158,.158,.064),smoothstep(.3,.85,field+.3*(mid-.5)+.3*(fleck-.5)));
		turf*=.45+.55*fine+.6*fleck;
		c=mix(c,turf*.92,smoothstep(.25,.7,open_land+.35*(mid-.5))*(1.-steep));
	}
	float above=pos.y-level;
	vec3 stones=mix(vec3(.06,.061,.058),vec3(.2,.19,.17),fleck)*(.5+fine);
	c=mix(c,stones,1.-smoothstep(.35,1.15,above+.5*(mid-.5)));
	c*=mix(.38,1.,smoothstep(.0,.28,above+.14*(fine-.5)));
	c*=1.-.3*soak;
	float open=1.-.74*cover;
	float facing=clamp(.42+.58*n.y+.2*n.x,.2,1.1);
	return c*(skylight()*open*facing*(.62+.75*fine)+tungsten()*beam*(.55+.6*steep)*(.5+fleck));
}

// Streets that meet the highway. They only have to look right in passing.
vec3 side_street(vec2 p, vec3 light, float sheen){
	float q=texture(grain,p*.4).r;
	float n=texture(grain,p*.034).r;
	return vec3(.052,.056,.066)*(.45+q)*light*(.8+.4*n)+sheen*skylight()*.05;
}
