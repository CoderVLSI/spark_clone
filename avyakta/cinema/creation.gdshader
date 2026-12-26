shader_type canvas_item;
uniform float phase = 0.0;
uniform float clock = 0.0;

float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.113,.127,.119));
	q+=dot(q,q.yzx+31.3);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float clouds(vec2 p){
	float k=0.;
	float a=.5;
	for(int i=0;i<5;i++){
		k+=a*noise(p);
		p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p+4.;
		a*=.5;
	}
	return k;
}
float stars(vec2 p,float t){
	float v=hash(floor(p));
	float d=length(fract(p)-.5);
	return smoothstep(.94,1.,v)*(.6+.4*sin(t+v*749.))*(1.-smoothstep(.01,.14,d));
}
void fragment(){
	vec2 p=(UV-.5)*vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
	float r=length(p);
	float t=clock;
	float a=atan(p.y,p.x+.00001);
	float birth=smoothstep(.23,1.42,phase);
	float many=smoothstep(1.1,2.95,phase);
	float fire=smoothstep(2.65,3.4,phase);
	float water=smoothstep(3.35,4.18,phase);
	float end=smoothstep(4.42,5.42,phase);
	vec3 gold=vec3(1.,.6,.21);
	vec3 dark=vec3(.007,.009,.032);
	vec3 col=dark;
	float k=1.+3.*many+fire*2.;
	for (int i=1;i<4;i++){
		float z=float(i)*.5;
		col+=birth*stars((p+vec2(.0,t*.0006))*150.*z/k,t*z)*mix(vec3(.55,.8,1.),gold,z*.56);
	}
	float whirl=a+3.2*log(.04+r)-t*.18;
	vec2 swirl=vec2(cos(whirl),sin(whirl));
	float dust=clouds(swirl*1.5+p*5.+t*.017);
	float arm=pow(.5+.5*cos(whirl*3.+dust*4.),2.);
	float density=dust*(.26+arm)*exp(-r*2.);
	col+=mix(vec3(.29,.38,1.),gold,fire)*density*many*1.9;
	float ring=abs(r-.16*phase*phase);
	col+=gold*exp(-ring*90.)*birth*.55;
	float pulse=.95+.08*sin(t*2.);
	col+=gold*(.004+.073*many)*birth*pulse/(r+.003);
	float radius=.0001+.012*birth+.193*fire;
	vec2 q=p/radius;
	float z=sqrt(max(0.,1.-dot(q,q)));
	vec3 n=vec3(q,z);
	float land=clouds(vec2(atan(n.x,n.z+.001)+t*.105,asin(clamp(n.y,-1.,1.)))*3.);
	vec3 rock=mix(vec3(.01,.18,.32),vec3(.31,.66,.43),smoothstep(.51,.535,land));
	rock=mix(rock,vec3(.85,.92,1.),smoothstep(.64,.76,land));
	vec3 planet=mix(gold*(.78+land),rock,water);
	planet*=.12+1.2*max(0.,dot(n,normalize(vec3(.8,-.45,.26))));
	planet+=pow(1.-z,3.)*mix(gold,vec3(.25,.78,1.),water);
	col=mix(col,planet,(1.-smoothstep(radius-.001,radius+.001,r))*fire);
	col+=vec3(.96,.73,.37)*exp(-abs(r-radius)*55.)*fire*.29;
	COLOR=vec4(col,1.-end);
}
