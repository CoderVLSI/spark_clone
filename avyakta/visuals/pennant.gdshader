shader_type spatial;
render_mode cull_disabled;
uniform vec4 color : source_color;
uniform float side;
uniform float clock;
void vertex(){
	float free_edge = side>0. ? UV.x : 1.-UV.x;
	VERTEX.z+=free_edge*(.22*sin(UV.x*6.+clock*2.3+UV.y)+.11*sin(UV.y*9.+clock));
	VERTEX.y-=free_edge*.12+max(0.,UV.y-.7)*abs(.5-UV.x)*3.;
}
void fragment(){
	vec2 d=(UV-vec2(.5,.39))*vec2(1.,1.74);
	float r=length(d);
	float theta=atan(d.y,d.x);
	float petal=abs(.23+.055*cos(8.*theta)-r);
	bool gold=min(UV.x,1.-UV.x)<.055||min(UV.y,1.-UV.y)<.038||petal<.014||r<.078||abs(r-.134)<.012;
	ALBEDO=gold?vec3(1.,.67,.22):color.rgb*.62;
	EMISSION=ALBEDO*.17;
}
