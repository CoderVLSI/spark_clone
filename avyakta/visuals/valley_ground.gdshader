shader_type spatial;
render_mode cull_disabled;
varying vec3 at;
float hash(vec2 p) {
    vec3 k = fract(p.xyx*vec3(.1031,.11369,.13787));
    k += dot(k,k.yzx+19.19);
    return fract((k.x+k.y)*k.z);
}
float grain(vec2 p) {
    vec2 i=floor(p), u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),u.x),u.y);
}
void vertex() {
    at = VERTEX;
}
void fragment() {
    vec2 p = at.xz+at.y*vec2(.39,.75);
    float flecks = .66+.30*grain(p*1.3)+.14*grain(p*.16)+.24*grain(p*12.3);
    ALBEDO = COLOR.rgb*flecks;
    ROUGHNESS = .9;
}
