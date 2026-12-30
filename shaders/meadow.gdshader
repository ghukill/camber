shader_type spatial;
render_mode cull_disabled;
#include "tracks.gdshaderinc"
uniform vec3 car;
uniform vec3 aim;
void vertex(){
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 to_car = root.xz-car.xz;
	vec2 local = abs(vec2(dot(to_car,vec2(aim.z,-aim.x)),dot(to_car,aim.xz)));
	float press = (1.-smoothstep(.68,1.04,local.x))*(1.-smoothstep(1.75,2.37,local.y));
	press=max(press,.76*print_at(root.xz));
	float fade = 1.-smoothstep(47.,78.,distance(root,CAMERA_POSITION_WORLD));
	VERTEX.y *= (1.-.91*press)*fade;
	VERTEX.x += -UV.y*(.036*sin(TIME*1.1+root.x*.66+root.z*.47)+press*.12);
}
void fragment(){
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .96;
	SPECULAR = .1;
}
