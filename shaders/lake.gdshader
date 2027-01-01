shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
// Deep, clear water. It shows the stones at the edge, then reflects the sky
// and the mountains, which it finds by stepping across the height map.
uniform int hour;
uniform float brightness = 1.;
uniform float warmth = 1.;
uniform float overcast = 0.;
uniform vec3 fog_tint;
uniform float fog_density = .001;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D hills : repeat_disable,filter_linear;
uniform vec4 hills_grid;
uniform sampler2D depth_map : hint_depth_texture,repeat_disable,filter_nearest;
varying vec3 pos;
void vertex(){ pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
vec3 sky_at(vec3 d){
	float h=max(d.y,0.);
	float west=.58+.42*d.x;
	vec3 base=mix(vec3(.113,.173,.29),vec3(.006,.022,.075),smoothstep(0.,.3,h));
	base=mix(base,vec3(.001,.004,.017),smoothstep(.24,.62,h));
	base+=vec3(.71,.191,.06)*west*warmth*exp(-h*13.);
	vec3 moon=normalize(vec3(.946,.281,-1.));
	vec3 glow=vec3(1.,.79,.57);
	float gain=1.;
	if(hour==1){
		base=mix(vec3(.012,.032,.075),vec3(.001,.003,.014),smoothstep(0.,.34,h));
		base+=vec3(.089,.024,.009)*exp(-h*23.)*west*warmth;
		glow=vec3(.36,.59,1.); gain=.55;
	}else if(hour==2){
		base=mix(vec3(.189,.217,.3),vec3(.038,.125,.24),smoothstep(0.,.48,h));
		base+=vec3(.64,.216,.058)*warmth*exp(-h*8.6);
		moon=normalize(vec3(.55,.133,-1.)); glow=vec3(1.,.64,.27); gain=1.5;
	}
	float r=distance(d,moon);
	if(overcast>0.){
		vec3 lid=hour==1?vec3(.0065,.0095,.016):(hour==2?vec3(.15,.168,.192):vec3(.052,.071,.108));
		base=mix(base,lid*(1.-.28*h),overcast);
		gain*=1.-overcast;
	}
	return (base+glow*gain*(.16*exp(-r*9.)+1.3*exp(-r*r*900.)))*brightness;
}
void fragment(){
	vec3 eye=CAMERA_POSITION_WORLD;
	vec3 v=normalize(pos-eye);
	float d=distance(pos,eye);
	// Wind lanes, with fine ripple close by.
	vec2 p=pos.xz;
	float calm=texture(grain,p*.002+vec2(.0006)*TIME).r;
	vec2 a=p*.061+vec2(.011,.019)*TIME;
	vec2 b=p*.23-vec2(.024,.013)*TIME;
	float e=.012;
	vec2 slope=vec2(texture(grain,a+vec2(e,0.)).r-texture(grain,a-vec2(e,0.)).r,texture(grain,a+vec2(0.,e)).r-texture(grain,a-vec2(0.,e)).r)*.55;
	slope+=vec2(texture(grain,b+vec2(e,0.)).r-texture(grain,b-vec2(e,0.)).r,texture(grain,b+vec2(0.,e)).r-texture(grain,b-vec2(0.,e)).r)*.35*exp(-d*.02);
	slope*=mix(.16,1.,smoothstep(.36,.62,calm))*mix(1.,.32,smoothstep(60.,1500.,d));
	vec3 n=normalize(vec3(slope.x,1.,slope.y));
	vec3 r=reflect(v,n);
	r.y=abs(r.y)+.004;
	vec3 seen=sky_at(normalize(r));
	// Step outward until the ray goes under a mountain.
	float step_size=26.;
	float gone=0.;
	float hit=0.;
	for(int i=0;i<17;i++){
		gone+=step_size;
		step_size*=1.31;
		vec3 at=pos+r*gone;
		vec2 uv=(at.xz-hills_grid.xy)*hills_grid.zw;
		// Trees stand about thirty metres over the bare ground.
		float top=textureLod(hills,uv,0.).r+(textureLod(hills,uv,0.).r>pos.y+1.?27.:0.);
		hit=max(hit,smoothstep(0.,9.+gone*.02,top-at.y)*exp(-gone*.00002));
		if(hit>.99) break;
	}
	vec3 woods=(hour==1?vec3(.0011,.0025,.0055):(hour==2?vec3(.03,.045,.05):vec3(.0075,.0155,.024)))*brightness;
	woods=mix(woods,fog_tint,(1.-exp(-fog_density*gone*.55))*.8);
	seen=mix(seen,woods,hit);
	float cosine=clamp(dot(-v,n),0.,1.);
	float fresnel=.02+.98*pow(1.-cosine,5.);
	vec3 deep=(hour==1?vec3(.0006,.003,.006):(hour==2?vec3(.008,.062,.078):vec3(.002,.019,.032)))*brightness;
	vec3 c=mix(deep,seen,fresnel);
	c=mix(c,fog_tint,1.-exp(-fog_density*d*.55));
	float raw=texture(depth_map,SCREEN_UV).r;
	vec4 under=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
	float thick=length(under.xyz/under.w-VERTEX);
	ALBEDO=c;
	ALPHA=clamp(max(1.-exp(-thick*.55),fresnel)*smoothstep(0.,.16,thick),0.,1.);
}
