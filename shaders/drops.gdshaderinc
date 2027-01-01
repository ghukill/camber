// Rings where the rain lands, close enough to see.
float drops(vec2 p, float dist){
	float seen=1.-smoothstep(5.,19.,dist);
	if(seen<=0.) return 0.;
	float sum=0.;
	for(int i=0;i<2;i++){
		vec2 q=p*(i==0?8.:11.)+float(i)*.37;
		vec2 cell=floor(q);
		vec3 h=fract(vec3(mod(cell.xyx,500.))*vec3(.1031,.1030,.0973));
		h+=dot(h,h.yzx+33.33);
		vec2 luck=fract((h.xx+h.yz)*h.zy);
		float age=fract(TIME*2.3+luck.x);
		float r=length(fract(q)-.3-.4*luck);
		if(luck.y>.55) continue;
		sum+=(1.-smoothstep(.02,.07,abs(r-.36*age)))*(1.-age)*(1.-age);
	}
	return sum*seen;
}
