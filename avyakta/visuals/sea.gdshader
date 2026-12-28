shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float clock;
varying vec2 point;
void vertex(){point=VERTEX.xz;}
void fragment(){
	vec2 p=point;
	float t=clock;
	float d=length(CAMERA_POSITION_WORLD.xz-p);
	float wave=sin(p.y*.63+t+sin(p.x*.38+t*.47))*.36+sin(p.x*.4-p.y*.33+t*1.45)*.23;
	wave+=.22*sin(4.*p.x+.6*p.y+t*2.+sin(p.y*3.-t))*(1.-smoothstep(38.,135.,d));
	float gloss=pow(1.-max(0.,dot(normalize(NORMAL),VIEW)),3.);
	vec3 sea=mix(vec3(.014,.25,.31),vec3(.012,.12,.21),smoothstep(200.,2000.,d));
	ALBEDO=mix(sea,vec3(.45,.72,.79),gloss*.76)+vec3(.16,.29,.3)*wave*.32;
	ALBEDO+=smoothstep(.66,.8,wave)*.37;
	ROUGHNESS=.37;
}
