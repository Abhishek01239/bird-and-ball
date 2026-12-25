shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define OLD_GL
#endif
#ifdef OLD_GL
vec3 dec(vec3 c){ return c*(c*(c*0.305306011+0.682171111)+0.012522878); }
vec4 dec4(vec4 c){ return vec4(dec(c.rgb),c.a); }
vec3 enc(vec3 c){ return max(1.055*pow(max(c,vec3(0.0)),vec3(0.416666667))-0.055,vec3(0.0)); }
#define LN3(c) dec(c)
#define LN4(c) dec4(c)
#define LNG(c,g) mix(dec4(c),c,g)
#else
#define LN3(c) c
#define LN4(c) c
#define LNG(c,g) c
#endif
// Thin coloured contour: the shape again, a little larger and turned inside out, about the same width on screen at any distance. swing 1 follows hair.gdshader, 2 scarf.gdshader.
uniform float width = 0.0016; uniform vec4 ink : source_color = vec4(0.10,0.07,0.16,1.0); uniform float most = 0.020; uniform int swing = 0; uniform vec3 bend = vec3(0.0); uniform float stir = 1.0;
vec3 swinging(vec3 v, float l){ // never into the head
	float w = l*l*5.5*mix(0.16,1.0,smoothstep(-0.10,0.06,v.z)); vec3 p = v+bend*w+vec3(sin(TIME*7.0+v.y*16.0+v.x*9.0),sin(TIME*5.7+v.x*13.0)*0.5,cos(TIME*6.3+v.y*14.0))*w*0.045*stir;
	vec3 d = (p-vec3(0.0,0.172,0.0))/vec3(0.162,0.177,0.170); float r = length(d); return r<1.0 ? mix(p,vec3(0.0,0.172,0.0)+(p-vec3(0.0,0.172,0.0))/max(r,0.2)*(1.0+0.12*(1.0-r)),smoothstep(0.0,0.06,l)) : p; }
void vertex(){
	vec3 p = VERTEX;
	if(swing==1) p = swinging(VERTEX,UV.x);
	if(swing==2){ float w = UV.x; float a = TIME*(6.0+4.0*stir)-w*13.0+VERTEX.x*2.0; p += bend*w*w*2.2+vec3(sin(a*0.8+1.0)*0.55,sin(a),0.0)*w*0.19*(0.35+stir*0.65); }
	vec4 v = MODELVIEW_MATRIX*vec4(p,1.0); vec3 n = normalize((MODELVIEW_MATRIX*vec4(NORMAL,0.0)).xyz); v.xyz += n*clamp(-v.z*width,0.0015,most); POSITION = PROJECTION_MATRIX*v;
}
void fragment(){ ALBEDO = mix(LN4(ink).rgb,COLOR.rgb*0.20,0.5); 
#ifdef OLD_GL
	ALBEDO = enc(ALBEDO);
#endif
}
