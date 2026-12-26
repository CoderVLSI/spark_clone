shader_type sky;
float hash(vec2 p){
	return fract(sin(dot(p,vec2(125.7,315.4)))*4315.91);
}
void sky(){
	vec3 d=EYEDIR;
	float h=max(0.0,d.y);
	vec3 c=mix(vec3(1.0,.79,.61),vec3(.94,.55,.51),smoothstep(.0,.13,h));
	c=mix(c,vec3(.16,.21,.43),smoothstep(.06,.295,h));
	c=mix(c,vec3(.035,.045,.18),smoothstep(.31,.85,h));
	vec2 p=d.xz*420.0/(1.0+h);
	float star=hash(floor(p));
	float r=length(fract(p)-.5);
	c+=smoothstep(.12,.42,h)*step(.95,star)*(1.0-smoothstep(.035,.18,r))*star;
	vec3 moon=normalize(vec3(.36,.177,-1.0));
	float dist=length(d-moon);
	c+=vec3(.55,.28,.12)*exp(-dist*9.0);
	float flecks=hash(floor(d.xy*95.0));
	c=mix(c,mix(vec3(1.,.72,.48),vec3(1.,.97,.75),smoothstep(.02,.38,h)+flecks*.15),1.-smoothstep(.102,.104,dist));
	COLOR=c;
}
