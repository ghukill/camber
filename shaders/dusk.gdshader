shader_type sky;
float hash(vec2 p){
	return fract(sin(dot(p,vec2(41.31,153.7)))*43758.5453);
}
void sky(){
	vec3 d=EYEDIR;
	float h=max(d.y,0.);
	vec3 base=mix(vec3(.105,.149,.29),vec3(.003,.010,.035),smoothstep(-.035,.32,h));
	base=mix(base,vec3(.002,.005,.021),smoothstep(.3,.83,h));
	base+=vec3(.66,.18,.052)*exp(-h*17.)*(.64+.36*d.x);
	vec2 p=d.xz/(.5+h)*210.;
	float star=hash(floor(p));
	base+=smoothstep(.985,1.,star)*(1.-smoothstep(.0,.24,length(fract(p)-.5)))*smoothstep(.07,.32,h)*1.65;
	float r=distance(d,normalize(vec3(.84,.239,-1.)));
	base+=vec3(1.,.89,.67)*(.14*exp(-r*16.)+2.*(1.-smoothstep(.019,.020,r)));
	COLOR=base;
}
