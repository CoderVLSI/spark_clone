shader_type sky;
// All motion is provided by the simulation clock. No wall-clock animation.
uniform vec3 solar;
uniform vec3 lunar;
uniform float sun_radius;
uniform float moon_radius;
uniform float cover;
uniform float daylight;
uniform float glow;
uniform float shadow;
uniform float spin;
uniform float clock;

float hash2(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 a=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(a),hash2(a+vec2(1.,0.)),f.x),
		mix(hash2(a+vec2(0.,1.)),hash2(a+vec2(1.)),f.x),f.y);
}
float mist(vec2 p) {
	mat2 turn=mat2(vec2(1.7,1.17),vec2(-1.17,1.7));
	p+=.38*noise2(p*.7);
	return .49*noise2(p)+.27*noise2(turn*p)+.16*noise2(turn*turn*p)+.08*noise2(turn*turn*turn*p);
}
float stars(vec2 p,float threshold) {
	vec2 cell=floor(p);
	float b=hash2(cell);
	vec2 origin=vec2(hash2(cell+91.2),hash2(cell+38.9))*.64+.18;
	float r=distance(fract(p),origin);
	return smoothstep(threshold,1.,b)*(1.-smoothstep(0.,.145,r));
}
float point_star(vec2 p,vec2 a) {
	float r=distance(p,a);
	return 1.-smoothstep(.0008,.0036,r)+.46*exp(-105.*r);
}
float line_star(vec2 p,vec2 a,vec2 b) {
	vec2 v=b-a;
	float t=clamp(dot(p-a,v)/dot(v,v),0.,1.);
	return .12*(1.-smoothstep(0.,.0012,distance(p,a+t*v)))+point_star(p,b);
}
// Stylised Saptarishi and Krittika on a rotating stereographic star field.
float patterns(vec2 p) {
	float c=0.;
	if (distance(p,vec2(.05,-.52))<.29) {
		vec2 a=vec2(-.17,-.46), b=vec2(-.11,-.53), d=vec2(-.025,-.54);
		vec2 e=vec2(.05,-.55), f=vec2(.10,-.645), g=vec2(.228,-.626), h=vec2(.217,-.505);
		c=point_star(p,a)+line_star(p,a,b)+line_star(p,b,d)+line_star(p,d,e)
			+line_star(p,e,f)+line_star(p,f,g)+line_star(p,g,h)+line_star(p,h,e)-point_star(p,e);
	}
	if(distance(p,vec2(-.4,.42))<.13) {
		p+=vec2(.4,-.42);
		c=point_star(p,vec2(-.053,.023))+point_star(p,vec2(-.019,.013))+point_star(p,vec2(-.021,-.015))+
			point_star(p,vec2(.004,-.005))+point_star(p,vec2(.016,.031))+point_star(p,vec2(.048,-.02))+
			point_star(p,vec2(.049,-.034))+.2*exp(-25.*length(p));
	}
	return c;
}

void sky() {
	vec3 ray=EYEDIR;
	float h=max(0.,ray.y);
	float sd=distance(ray,solar);
	float md=distance(ray,lunar);
	float twilight=glow*(1.-shadow);
	float day=daylight;
	float night=1.-smoothstep(.015,.48,day);
	vec3 horizon=mix(vec3(.145,.175,.33),vec3(.76,.884,.978),day);
	horizon=mix(horizon,vec3(1.,.742,.48),twilight);
	vec3 middle=mix(vec3(.052,.068,.18),vec3(.312,.623,.87),day);
	middle=mix(middle,vec3(.825,.413,.425),.93*twilight);
	vec3 zenith=mix(vec3(.009,.016,.061),vec3(.055,.222,.56),day);
	zenith=mix(zenith,vec3(.125,.102,.303),twilight);
	vec3 c=mix(horizon,middle,smoothstep(-.035,.18,h));
	c=mix(c,zenith,smoothstep(.1,.78,h));
	if(night>.001 && h>0.) {
		vec2 p=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*ray.xz/(1.+h);
		float band=exp(-9.*abs(p.y+.36*p.x-.11));
		float dust=noise2(p*23.);
		c+=night*smoothstep(.025,.19,h)*(band*(dust+.48)*vec3(.12,.095,.16)+
			(stars(p*314.,.9)*.8+stars(p*136.,.945)+patterns(p))*vec3(.9,.94,1.25));
	}
	// Forward scattering, a defined solar disc and an annulus at totality.
	float visible=smoothstep(-.19,.03,solar.y);
	c+=visible*vec3(1.,.571,.26)*(.45*exp(-4.5*sd)+.58*exp(-19.*sd))*(1.-.85*shadow);
	c+=vec3(.94,.95,1.)*shadow*exp(-52.*abs(sd-sun_radius));
	c=mix(c,vec3(1.,.985,.83),1.-smoothstep(sun_radius-.001,sun_radius+.001,sd));
	float limb=clamp(.5-.5*dot(lunar,solar),0.,1.);
	c+=vec3(.4,.52,.86)*exp(-14.*md)*limb*.65;
	if(md<moon_radius+.002) {
		vec3 offset=ray-lunar;
		vec3 tangent=(offset-lunar*dot(offset,lunar))/moon_radius;
		vec3 n=tangent-lunar*sqrt(max(0.,1.-dot(tangent,tangent)));
		float lit=smoothstep(-.06,.08,dot(n,solar));
		float maria=mist(n.xy*6.+n.z*2.);
		vec3 disk=mix(mix(c*.72,vec3(.012,.015,.035),shadow),vec3(.84,.936,1.)*(.66+.54*maria),lit);
		c=mix(c,disk,1.-smoothstep(moon_radius-.001,moon_radius+.001,md));
	}
	if (h>.005) {
		// A low stratified layer with denser shaded centres and lit edges.
		vec2 uv=ray.xz/(h+.135)*1.55+vec2(sin(clock),1.-cos(clock))*12.;
		float cloud=mist(uv);
		float edge=.78-.47*cover;
		float amount=smoothstep(edge-.1,edge+.105,cloud)*smoothstep(.005,.095,h);
		vec3 base=mix(vec3(.08,.1,.19),vec3(.78,.842,.908),day);
		base=mix(base,vec3(.75,.429,.48),twilight);
		base*=1.-.36*smoothstep(edge+.06,edge+.36,cloud);
		base+=vec3(.965,.815,.686)*(.22+.48*exp(-4.*sd))*day*(1.-smoothstep(edge-.1,edge+.15,cloud));
		c=mix(c,base,amount*(.67+.26*cover));
	}
	COLOR=c;
}
