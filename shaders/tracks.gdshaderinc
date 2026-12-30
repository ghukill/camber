uniform sampler2DArray tracks : filter_linear, repeat_disable;
uniform vec4 track_grid = vec4(0.);
float print_at(vec2 p){
	vec2 xy=(p-track_grid.xy)/64.;
	if(any(lessThan(xy,vec2(0.))) || any(greaterThanEqual(xy,track_grid.zw))) return 0.;
	return textureLod(tracks,vec3(fract(xy),floor(xy.x)+floor(xy.y)*track_grid.z),0.).r;
}
