shader_type sky;

uniform sampler2D cloud_map : repeat_enable, filter_linear_mipmap;
uniform int hour;
uniform float brightness = 1.;
uniform float warmth = 1.;
// A lid of cloud, and fog over that. Air is the color the fog is.
uniform float overcast = 0.;
uniform float murk = 0.;
uniform vec3 air;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(41.31,153.7)))*43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y,0.);
	float west = .58 + .42*d.x;
	float r = distance(d, normalize(vec3(.946,.281,-1.)));
	float halo = exp(-r*11.);
	vec3 base = mix(vec3(.113,.173,.29),vec3(.006,.022,.075),smoothstep(.0,.30,h));
	base = mix(base,vec3(.001,.004,.017),smoothstep(.24,.62,h));
	vec3 sunset = vec3(.71,.191,.06)*west*warmth;
	base += sunset*exp(-h*13.);
	base += vec3(.064,.021,.018)*warmth*exp(-abs(h-.093)*25.);
	// A high ragged veil and a low shelf of long, thin clouds.
	vec2 uv = d.xz / (.085+h);
	float veil = textureLod(cloud_map,uv*.062,0.).r;
	float cloud = textureLod(cloud_map,uv*vec2(.052,.18)+.21,0.).r;
	float detail = textureLod(cloud_map,uv*.32,0.).r;
	float cover = smoothstep(.42,.73,cloud*.7 + veil*.3 + .11*(detail-.5));
	cover *= smoothstep(.015,.1,h) * (1.-smoothstep(.28,.61,h));
	vec3 shadow = vec3(.014,.029,.065)+.20*base;
	vec3 rim = vec3(.24,.088,.055)*warmth*exp(-abs(h-.12)*15.);
	base = mix(base,shadow,cover*.84)+rim*cover*(1.-cover)*1.8;
	base += vec3(.016,.025,.045)*smoothstep(.46,.74,veil);
	vec2 p=d.xz/(.5+h)*162.;
	float star = smoothstep(.976,1.,hash(floor(p)));
	float size = length(fract(p)-.5);
	base += star*(1.-smoothstep(.0,.27,size))*smoothstep(.09,.33,h)*(1.-cover)*.91;
	base += vec3(1.,.79,.57)*halo*(.11+.23*cover);
	base += vec3(1.,.91,.72)*(1.-smoothstep(.016,.0175,r))*(2.5-1.6*cover);
	if(hour==1){
		// Sparse harbor light below a dark shelf of clouds.
		base=mix(vec3(.012,.032,.075),vec3(.001,.003,.014),smoothstep(0.,.34,h));
		base+=vec3(.089,.024,.009)*exp(-h*23.)*west*warmth;
		base+=vec3(.26,.44,.82)*star*(1.-smoothstep(.0,.27,size))*smoothstep(.025,.23,h)*(1.-cover);
		base=mix(base,vec3(.008,.016,.036),cover*.69);
		base+=vec3(.36,.59,1.)*halo*.13;
		base+=vec3(.8,.86,1.)*(1.-smoothstep(.011,.012,r))*(2.8-1.8*cover);
	}else if(hour==2){
		float east=distance(d,normalize(vec3(.55,.133,-1.)));
		base=mix(vec3(.189,.217,.3),vec3(.038,.125,.24),smoothstep(.0,.48,h));
		base+=vec3(.64,.216,.058)*warmth*exp(-h*8.6);
		base=mix(base,vec3(.124,.133,.18)+vec3(.29,.112,.056)*exp(-h*6.),cover*.8);
		base+=vec3(1.,.64,.27)*exp(-east*9.)*.48;
		base+=vec3(2.5,1.7,1.1)*(1.-smoothstep(.019,.022,east));
	}
	if(overcast>0.||murk>0.){
		vec3 lid=hour==1?vec3(.0065,.0095,.016):(hour==2?vec3(.15,.168,.192):vec3(.052,.071,.108));
		float folds=.62*veil+.38*detail;
		lid*=mix(.66,1.34,smoothstep(.28,.72,folds))*(1.-.28*h);
		lid+=(hour==2?vec3(.03,.022,.016):vec3(.035,.014,.008)*(hour==0?1.:.2))*warmth*west*exp(-h*9.);
		base=mix(base,lid,overcast);
		base=mix(base,air/max(brightness,.01),murk*(1.-.14*smoothstep(.1,.9,h)));
	}
	COLOR = base * brightness;
}
