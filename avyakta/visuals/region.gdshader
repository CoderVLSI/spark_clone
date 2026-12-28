shader_type spatial;
render_mode cull_disabled;
varying vec3 point;
float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 a = floor(p), f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),
		mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.)),f.x),f.y);
}
void vertex(){
	point=VERTEX;
}
void fragment(){
	vec2 p=point.xz+point.y*vec2(.26,.22);
	float grain=noise2(p*.48)*.4 + noise2(p*3.7)*.18 + noise2(p*.068)*.42;
	vec3 turf=COLOR.rgb;
	vec3 stone=vec3(.23,.21,.18)*(.58+.64*grain);
	vec3 normal=normalize(cross(dFdx(point),dFdy(point)));
	turf=mix(turf,stone,1.-smoothstep(.36,.80,abs(normal.y)));
	turf=mix(vec3(.69,.51,.29),turf,smoothstep(1.1,7.,point.y+grain));
	turf=mix(turf,vec3(.82,.90,.97),smoothstep(820.,1040.,point.y+45.*grain)*smoothstep(.2,.75,abs(normal.y)));
	ALBEDO=turf*(.63+.76*grain);
	ROUGHNESS=.86;
}
