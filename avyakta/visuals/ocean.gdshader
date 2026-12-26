shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 point;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=point.xz;
	float t=TIME;
	float d=length(p);
	float chop=sin(p.x*.7+sin(p.y*2.)+t)*.55+sin(p.y*3.2+t*.8+p.x*.45)*.36+sin(p.y*9.-t)*.2;
	vec3 deep=mix(vec3(.025,.35,.5),vec3(.36,.61,.74),smoothstep(60.,210.,d));
	vec3 c=mix(vec3(.075,.81,.76),deep,smoothstep(50.,84.,d+chop*7.));
	c+=.085*chop;
	float ripples=sin(d*3.6+t*1.8+chop*2.);
	c+=smoothstep(.85,1.,ripples)*.45*(1.-smoothstep(52.,58.,d));
	c+=vec3(.98,.79,.6)*smoothstep(.74,.95,chop)*.65*(1.-smoothstep(55.,145.,d));
	ALBEDO=c;
}
