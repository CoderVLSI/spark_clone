shader_type spatial;
render_mode cull_disabled;
uniform bool falling = false;
uniform float clock;
varying vec3 world;
void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    if (!falling) {
        VERTEX.y += 0.04*sin(world.z*2.7-clock*3.+world.x)+0.02*sin(world.x*4.+clock);
    }
}
void fragment() {
    vec2 p = world.xz;
    float t = clock;
    vec3 foam = vec3(.82,.98,.94);
    float a = sin(4.5*p.x+2.0*sin(p.y*2.-t*3.))+sin(7.2*p.y-t*8.+p.x*1.4);
    float b = sin(p.x*10.+cos(p.y*6.-t)*2.)*sin(p.y*9.-t*5.+sin(p.x*3.));
    float froth = smoothstep(1.77,2.55,a+b);
    if (falling) {
        float stripe = sin(world.x*13.+sin(world.y*.83+t*6.)*.4)+sin(world.x*22.+world.y*.24+t*2.);
        float white = smoothstep(-1.45,1.9,stripe+sin(t*12.+world.y*1.42+world.x*2.));
        ALBEDO = mix(vec3(.15,.53,.59),foam,white);
        EMISSION = ALBEDO*.14;
    } else {
        float fresnel = pow(1.-abs(dot(normalize(NORMAL),VIEW)),3.);
        vec3 water = mix(vec3(.012,.24,.25),vec3(.13,.55,.55),.48+.18*a+.09*b);
        ALBEDO = mix(mix(water,vec3(.47,.78,.86),fresnel),foam,froth);
        ROUGHNESS = .24;
        SPECULAR = .78;
    }
}
