shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 car;
uniform vec3 aim;
uniform vec3 vessel;
uniform vec3 other;
uniform vec3 other_aim;
uniform bool meadow = false;
uniform bool high_beam = false;
uniform bool headlights = true;
uniform bool backing = false;
uniform float lamp_power = 1.;
uniform int hour;
uniform float brightness = 1.;
uniform float warmth = 1.;
uniform float wetness = 1.;
// How hard it is raining, and how soaked the pavement is.
uniform float rain = 0.;
uniform float soak = 0.;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D town : repeat_disable,filter_linear;
#include "tracks.gdshaderinc"
#include "drops.gdshaderinc"
varying vec4 soil;
varying vec3 pos;
void vertex(){
	soil=CUSTOM0;
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float lamps(vec3 v, vec3 a, bool high){
	float f=dot(v.xz,a.xz);
	float x=abs(dot(v.xz,vec2(a.z,-a.x)));
	float center=1.-smoothstep(.45+.06*f,1.4+.16*f,abs(x-.62));
	float spill=1.-smoothstep(.7+.13*f,2.1+.4*f,x);
	float cutoff=1.-smoothstep(.5,high?4.8:2.4,abs(v.y-f*a.y));
	float distance_gain = high ? 1.-smoothstep(31.,95.,f) : 1.-smoothstep(15.,54.,f);
	return smoothstep(.4,2.,f)*distance_gain*((high?.98:.57)*center+.68*spill)*(.27+1.64*exp(-.12*f))*cutoff;
}

// A short, wide pool on the ground behind the bumper.
float backup_lamps(vec3 v, vec3 a){
	float f=-dot(v.xz,a.xz)-2.2;
	float x=abs(dot(v.xz,vec2(a.z,-a.x)));
	float width=1.-smoothstep(.5+.35*f,1.5+.75*f,x);
	float cutoff=1.-smoothstep(.6,2.2,abs(v.y-dot(v.xz,a.xz)*a.y));
	return smoothstep(-.1,.9,f)*exp(-.33*max(f,0.))*width*cutoff;
}

vec3 water(vec2 p, float n, vec3 eye) {
	vec2 dir = normalize(p-eye.xz);
	float ripple = texture(grain,p*vec2(.042,.004)+vec2(.016,.002)*TIME).r;
	float wave = texture(grain,p*vec2(.024,.002)-vec2(.009,0.)*TIME).r;
	float peak = ripple*.65+wave*.35;
	float moon = abs(dot(dir,normalize(vec2(1.,.946))));
	if(hour==2) moon=abs(dot(dir,normalize(vec2(1.,.55))));
	float path = exp(-moon*20.);
	vec3 c = mix(vec3(.005,.023,.046),vec3(.11,.132,.202),peak*peak)*(.6+.74*n);
	c += vec3(.22,.09,.085)*warmth*pow(peak,4.);
	c += vec3(1.,.71,.43)*path*(.044+1.75*smoothstep(.48,.71,peak));
	if(hour==1) c=c*vec3(.06,.14,.29)+vec3(.09,.21,.48)*path*pow(peak,3.);
	if(hour==2) c=vec3(.079,.117,.143)*(.4+peak)+vec3(.55,.29,.12)*path*(.04+peak);
	// Project lights along the opposite shore back across the ripples.
	float shore = eye.z + (228.-eye.x)*dir.y/max(.01,dir.x);
	float lights = texture(town,vec2((200.-shore+7.*(peak-.5))/2048.,.5)).r;
	float glint = smoothstep(83.,225.,p.x)*smoothstep(.43,.76,peak);
	float ship_z = eye.z + (vessel.x-eye.x)*dir.y/max(.01,dir.x) - vessel.y;
	float streak = smoothstep(-.25,.48,cos(3.08*ship_z+peak*6.));
	float range_x = vessel.x-p.x;
	float broken = smoothstep(.42,.73,peak)*streak*(1.-smoothstep(14.,23.,abs(ship_z)));
	float windows = broken*(1.-smoothstep(3.,63.,range_x))*step(0.,range_x);
	float behind = (p.y-vessel.y)*vessel.z;
	float wake = (1.-smoothstep(.32,2.4,abs(abs(range_x)-5.-.16*(behind-26.))))*smoothstep(25.,35.,behind)*(1.-smoothstep(35.,96.,behind));
	return (c+vec3(.2,.22,.24)*wake*peak)*brightness + vec3(1.6,.54,.12)*(lights*glint+.92*windows);
}
void fragment(){
	vec2 p=pos.xz;
	float t=UV.x;
	float n=texture(grain,p*.034).r;
	float q=texture(grain,p*.4).r;
	float w=texture(grain,p*vec2(.1,.8)).r;
	float dist=distance(pos,CAMERA_POSITION_WORLD);
	float beam=lamps(pos-other,other_aim,false)*.8;
	if(headlights) beam+=lamps(pos-car,aim,high_beam)*lamp_power;
	vec3 tungsten = vec3(1.,.68,.34)*vec3(warmth,1.,1.26-.26*warmth);
	float open_sky=1.-.84*COLOR.r;
	vec3 ambient = hour==1 ? vec3(.018,.034,.074) : (hour==2 ? vec3(.56,.57,.65) : vec3(.114,.175,.32));
	vec3 light=ambient*brightness*open_sky+tungsten*beam;
	if(backing) light+=vec3(1.,.95,.86)*1.2*backup_lamps(pos-car,aim);
	vec3 c;
	if(UV.y<.5){
		float edge=abs(t)+.25*q+.095*n+.065*sin(p.y*2.7)+.06*sin(p.y*.49);
		float fresh = smoothstep(.13,.81,UV2.x+.24*(q-.5));
		float joint = smoothstep(.76,.96,UV2.y+.08*(q-.5));
		float rut=abs(abs(abs(t)-1.87)-.73);
		float tire_track=1.-smoothstep(.05,.36,rut);
		float wet=smoothstep(.34,.64,n+.17*(w-.5)-.085*tire_track+.34*soak);
		float pool=smoothstep(.61,.68,n+.105*(q-.5)+.05*soak+.075*soak*tire_track);
		float reflection=pow(1.-clamp(abs(VIEW.y),0.,1.),6.);
		c=vec3(.046,.055,.074)*(.39+q)*light*(1.-.32*wet);
		vec3 sky=mix(vec3(.036,.071,.14),vec3(.24*warmth,.136,.146),smoothstep(14.,88.,dist));
		if(hour==1) sky*=vec3(.06,.14,.26);
		if(hour==2) sky=vec3(.22,.21,.24);
		c+=sky*brightness*open_sky*wetness*reflection*(.065+wet*.71+pool*.61)*(.45+w);
		c+=tungsten*beam*wetness*pool*.052*w;
		if(rain>0.) c+=drops(p,dist)*rain*(light*.5+sky*brightness*.28)*(.3+.7*pool);
		float aa=clamp(fwidth(t),.003,.12);
		// Old patch boundaries and occasional meandering tar seams.
		float crack=abs(fract(p.y*.078+.026*n+.004*q)-.5);
		float patch=abs(t-1.37-.21*sin(p.y*.87)-.24*n);
		c*=1.-.56*(1.-smoothstep(.009,.04+aa,patch))*smoothstep(.4,.6,n);
		c*=1.-.54*(1.-smoothstep(.001,.004+fwidth(p.y)*.056,crack))*(1.-smoothstep(7.,30.,dist));
		float old = 1.-smoothstep(.025,.063+aa,abs(abs(t)-3.48));
		if(meadow) old*=COLOR.a;
		c=mix(c,light*vec3(.29,.25,.16),old*.28*smoothstep(.37,.62,n));
		c=mix(c,c*.52+light*.006,fresh);
		c*=1.-joint*.63;
		float stripe=min(abs(abs(t)-.098)-.049,abs(abs(t)-3.72)-.067);
		vec3 paint=abs(t)<2.?vec3(1.,.52,.044):vec3(.9,.89,.78);
		float wear=smoothstep(.12,.32,q+.12*(n-.5));
		if(meadow) wear*=COLOR.a;
		c=mix(c,paint*light*(.34+.87*q),wear*(1.-smoothstep(-aa,aa,stripe+.022*(q-.5))));
		c=mix(c,vec3(.155,.112,.081)*(.14+q*q*1.72+n*.42)*light,smoothstep(4.19,4.31,edge));
		if (meadow) {
			// The mountain seal has no centre stripe. Let the same underlying
			// gloss reappear in gaps in the slush and between tire prints.
			if(t< -16.) c=vec3(.069,.069,.074)*(.42+q)*light+sky*wetness*wet*open_sky*reflection*.41;
			vec3 gravel=vec3(.155,.112,.081)*(.14+q*q*1.72+n*.42)*light;
			// Two damp, packed tracks in loose grit. UV.y is signed across
			// the gravel curve, independent of the highway's direction.
			float branch=1.-COLOR.a;
			float across=abs(UV.y*100.+.18*(q-.5));
			float track=1.-smoothstep(.09,.48,abs(across-.74));
			float grit=texture(grain,p*3.7).r;
			vec3 stones=mix(vec3(.13,.092,.064),vec3(.38,.32,.245),grit);
			stones*=light*(.27+.84*q+.31*n+.38*smoothstep(.61,.77,grit));
			stones*=1.-track*(.23+.18*n);
			stones+=sky*brightness*open_sky*wetness*reflection*track*wet*.23;
			gravel=mix(gravel,stones,branch);
			c=mix(c,gravel,clamp(COLOR.b/max(.001,1.-COLOR.g),0.,1.));
			// Soft hollows, amber seed heads and drier grass on the ridges.
			float field=texture(grain,p*.014).r;
			float fleck=texture(grain,p*vec2(2.7,1.45)).r;
			vec3 turf=mix(vec3(.064,.112,.037),vec3(.278,.264,.078),smoothstep(.29,.79,field+.24*(n-.5)));
			float moss=smoothstep(5.,24.,-t)*smoothstep(.14,.64,COLOR.r);
			turf=mix(turf,mix(vec3(.052,.085,.027),vec3(.139,.086,.045),n),moss);
			turf*=.46+.68*q+.48*fleck;
			vec3 face=normalize(cross(dFdx(pos),dFdy(pos)));
			float slope=face.x*sign(face.y);
			turf*=clamp(1.+slope*1.8,.5,1.45);
			turf=mix(turf,vec3(.13,.106,.081)*(.42+q),1.-smoothstep(.5,4.,pos.y));
			float verge=clamp(COLOR.g+.52*(q-.5)*COLOR.g*(1.-COLOR.g),0.,1.);
			verge=max(verge,branch*(1.-smoothstep(.06,.34,across))*smoothstep(.5,.74,field)*smoothstep(9.,23.,-t)*.82);
			float press=print_at(p);
			c=mix(c,turf*(ambient*(open_sky*brightness+.085)+tungsten*beam*.62),verge);
			float loose=soil.x+soil.y+soil.z;
			vec3 earth=mix(vec3(.092,.052,.031),vec3(.27,.148,.071),q)*(.52+.51*n+.48*fleck);
			vec3 litter=mix(vec3(.084,.037,.013),vec3(.39,.174,.042),fleck*fleck+.34*n);
			vec3 mud=earth*.38*light+sky*wetness*(.035+.45*reflection)*pool;
			vec3 trail=(soil.x*earth+soil.y*litter)*light+soil.z*mud;
			c=c*(1.-loose)+trail;
			c*=1.-press*(.38*verge+.33*loose);
			if(soil.w>.0001){
				float depth=soil.w+(.021*(n-.5)+.013*(q-.5))*smoothstep(0.,.02,soil.w);
				float powder=smoothstep(.003,.057,depth*(1.-press*.59));
				float bank=clamp(.87+face.x*sign(face.y)*.62+.18*(field-.5),.54,1.14);
				float exposure=hour==2?.34:(hour==1?.88:.67);
				vec3 shade=vec3(.56,.73,.96)*ambient*brightness*(open_sky+.14)*bank*exposure;
				vec3 warm=tungsten*beam/(1.+beam*1.94);
				vec3 snow=(shade+warm*(hour==2?.21:.46))*(.82+.19*q+.15*grit);
				float line=1.-smoothstep(.17,.59,abs(across-.76));
				// The lane has a denser base under fresh fallen snow. Leave
				// the narrow dark tracks to the tires that actually pass.
				snow*=mix(.56+.07*q,1.,smoothstep(.05,.9,verge));
				snow*=1.-line*branch*.075-smoothstep(.07,.9,press)*.64;
				snow*=.81+.29*field+.095*n;
				c=mix(c,c*.58+sky*.39*reflection*wetness+warm*.17,smoothstep(0.,.018,depth));
				c=mix(c,snow,powder);
			}
		}
		vec2 a=other_aim.xz;
		vec2 dv=p-other.xz;
		float spec=abs(abs(dot(dv,vec2(a.y,-a.x)))-.58);
		c+=vec3(1.,.53,.2)*exp(-spec*4.)*smoothstep(0.,2.,dot(dv,a))*(1.-smoothstep(2.,19.,dot(dv,a)))*w*wetness;
	}else if(UV.y<1.5){
		c=mix(vec3(.055,.038,.022),vec3(.062,.105,.045),smoothstep(.24,.74,n))*light*(.14+n+q*.38);
		float lane=min(abs(p.y+692.+(t-5.)*.37),abs(p.y+1236.+(t-5.)*.58));
		float drive=(1.-smoothstep(2.2,2.8,lane+.38*(n-.5)))*(1.-smoothstep(15.,21.,t))*step(0.,t);
		c=mix(c,vec3(.19,.136,.086)*(.16+q*1.17)*light,drive);
	}else{
		if(UV.y<2.5){
			c=water(p,n,CAMERA_POSITION_WORLD);
		}else{
			vec2 dir=normalize(p-CAMERA_POSITION_WORLD.xz);
			float ripple=texture(grain,p*vec2(.009,.095)+vec2(.003,-.009)*TIME).r;
			float across=dot(dir,normalize(vec2(-1.,.41)));
			float shine=pow(max(0.,across),28.)*smoothstep(.44,.75,ripple+.12*(n-.5));
			vec3 reflected=mix(vec3(.018,.044,.077),vec3(.155,.242,.32),.24+.62*ripple);
			reflected+=vec3(.28,.13,.079)*warmth*shine;
			if(hour==1) reflected*=vec3(.08,.18,.34);
			if(hour==2) reflected*=1.43;
			float shore=length((p-vec2(-730.,-82.))/vec2(46.,58.));
			float ice=smoothstep(.83,.99,shore+.075*(n-.5));
			float treeline=texture(grain,dir*.95+.022*ripple).r;
			reflected*=1.-.48*smoothstep(.53,.86,shore+.22*treeline)*(.4+treeline);
			reflected*=hour==2?.35:.52;
			c=mix(reflected*brightness,ambient*vec3(.21,.28,.34)*(.54+.46*q),ice)+beam*vec3(.12,.083,.065);
		}
	}
	// Ground the body and four contact patches on the actual road surface.
	// Soft edges follow the crown and gravel instead of a flat shadow card.
	if (UV.y<1.5) {
		vec2 delta = p-car.xz;
		vec2 local = abs(vec2(dot(delta,vec2(aim.z,-aim.x)),dot(delta,aim.xz)));
		float body = (1.-smoothstep(.64,1.14,local.x))*(1.-smoothstep(1.62,2.43,local.y));
		float contact = 1.-smoothstep(.05,.27,length((local-vec2(.775,1.21))*vec2(1.2,.85)));
		c *= (1.-.83*body)*(1.-.93*contact);
	}
	ALBEDO=c;
}
