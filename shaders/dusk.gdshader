shader_type sky;

uniform sampler2D cloud_map : repeat_enable, filter_linear_mipmap;
uniform float brightness = 1.;
uniform float warmth = 1.;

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
	COLOR = base * brightness;
}
