shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// One cherry petal: spins as it falls, light on one side.
void vertex(){ float a = TIME*3.1+float(INSTANCE_ID)*2.3; float b = TIME*2.3+float(INSTANCE_ID)*1.1; mat3 m = mat3(vec3(cos(a),sin(a),0.0),vec3(-sin(a)*cos(b),cos(a)*cos(b),sin(b)),vec3(sin(a)*sin(b),-cos(a)*sin(b),cos(b))); VERTEX = m*VERTEX; }
void fragment(){ vec2 p = UV*2.0-1.0; float d = length(vec2(p.x*(1.0+0.25*p.x),p.y)); if(d>1.0||(p.x>0.72&&abs(p.y)<0.16)) discard; ALBEDO = mix(vec3(1.0,0.42,0.60),vec3(1.0,0.72,0.82),FRONT_FACING?1.0:0.0); }
