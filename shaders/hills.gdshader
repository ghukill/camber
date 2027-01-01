shader_type spatial;
render_mode unshaded,cull_back,fog_disabled;
// The mountains around the lake, past the ground that is loaded.
uniform int hour;
uniform float brightness = 1.;
uniform float warmth = 1.;
uniform float haze = 1.;
uniform float level;
uniform vec3 fog_tint;
uniform float fog_density = .001;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
// One texel per tile, lit where the detailed ground is in place.
uniform sampler2D loaded : repeat_disable,filter_nearest;
uniform vec4 loaded_grid;
// How wooded each part of the land is.
uniform sampler2D woods : repeat_disable,filter_linear;
uniform vec4 hills_grid;
uniform float overcast = 0.;
uniform float murk = 0.;
varying vec3 pos;
varying vec3 up;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up=NORMAL;
}
void fragment(){
	vec2 cell=(pos.xz-loaded_grid.xy)/loaded_grid.zw;
	if(all(greaterThan(cell,vec2(0.))) && all(lessThan(cell,vec2(1.))) && texture(loaded,cell).r>.5) discard;
	float d=distance(pos,CAMERA_POSITION_WORLD);
	float fine=texture(grain,pos.xz*.019).r;
	float crowns=texture(grain,pos.xz*vec2(.11,.087)).r;
	float broad=texture(grain,pos.xz*.002).r;
	vec3 n=normalize(up);
	// Dark firs with the ribs of the mountain showing through.
	vec3 c=mix(vec3(.011,.026,.022),vec3(.034,.062,.048),crowns*.55+fine*.45);
	c=mix(c,vec3(.085,.082,.084)*(.5+fine),(1.-smoothstep(.58,.74,n.y))*smoothstep(.35,.6,fine+.3*broad));
	float trees=texture(woods,(pos.xz-hills_grid.xy)*hills_grid.zw).r;
	vec3 fields=mix(vec3(.05,.072,.03),vec3(.15,.145,.06),texture(grain,pos.xz*.006).r);
	c=mix(fields*(.75+.5*fine),c,smoothstep(.25,.6,trees+.3*(crowns-.5)));
	// A little old snow on the highest ground.
	c=mix(c,vec3(.34,.4,.5),smoothstep(1150.,1420.,pos.y+190.*(broad-.5)+70.*(fine-.5))*smoothstep(.5,.8,n.y)*.75);
	float side=clamp(.52+.55*n.y*.5+.5*n.x,.2,1.2);
	c*=1.-.25*overcast;
	vec3 light=hour==1?vec3(.03,.052,.1):(hour==2?vec3(.62,.6,.64):vec3(.25,.34,.52));
	c*=light*side*brightness*1.7;
	float low=exp(-max(0.,pos.y-level-20.)*.012);
	float veil=1.-exp(-fog_density*(min(d,1000.)+max(0.,d-1000.)*mix(.34,1.,murk))*(1.+low*haze*.7));
	vec3 air=fog_tint*mix(1.,.72,smoothstep(0.,900.,pos.y-level)*(1.-murk));
	float clear=(1.-overcast)*(1.-murk);
	if(hour==0) air+=clear*vec3(.05,.014,.02)*warmth*brightness*smoothstep(2000.,9000.,d);
	if(hour==2) air+=clear*vec3(.11,.06,.03)*warmth*brightness*smoothstep(2000.,9000.,d);
	ALBEDO=mix(c,air,veil);
}
