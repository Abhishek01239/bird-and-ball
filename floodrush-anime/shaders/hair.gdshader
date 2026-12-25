shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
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
// The one light every surface shares: a lit tone, a coloured shadow tone and a narrow soft edge between them.
global uniform vec3 amb_col; global uniform vec3 sun_dir; global uniform vec4 sun_col : source_color; global uniform float sun_e; global uniform vec4 sky_hor : source_color;
const vec3 INDOOR = vec3(0.20,0.23,0.34);
// shadow tone of a colour; open = share of sky seen (0 inside tunnels)
vec3 shade(vec3 c, float open){ float l = dot(c,vec3(0.3,0.59,0.11)); vec3 a = mix(INDOOR,amb_col,smoothstep(0.0,0.55,open)); float al = dot(a,vec3(0.3,0.59,0.11)); float warm = smoothstep(0.05,0.45,c.r-min(c.b,c.g*0.9)); a = mix(a,al*vec3(1.55,0.98,0.95),warm*0.75); return max(mix(vec3(l),c,1.12),vec3(0.0))*a; }
float band(float a, float x, float w){ return smoothstep(a-w,a+w,x); }
float rimlight(vec3 n, vec3 v, float w){ return smoothstep(1.0-w,1.0-w*0.55,1.0-clamp(dot(n,v),0.0,1.0)); }
float th(vec2 q){ return fract(sin(dot(q,vec2(41.3,289.1)))*43758.5); }
float tn2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(th(i),th(i+vec2(1,0)),f.x),mix(th(i+vec2(0,1)),th(i+vec2(1,1)),f.x),f.y); }
void light(){
	float l = dot(NORMAL,LIGHT);
	if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += LIGHT_COLOR/PI*smoothstep(0.01,0.09,l)*smoothstep(0.30,0.62,ATTENUATION);
	else { float a = ATTENUATION*(0.35+0.65*max(l,0.0)); DIFFUSE_LIGHT += LIGHT_COLOR/PI*(smoothstep(0.03,0.06,a)*0.10+smoothstep(0.14,0.19,a)*0.16+a*0.35); }
}
// Anime hair: flat locks, darker in the depth, one soft-edged band of light that follows the head, and swing that grows towards the tips (UV.x = metres from the root).
uniform vec3 bend = vec3(0.0); uniform float stir = 1.0;
varying vec3 q;
vec3 swinging(vec3 v, float l){ // never into the head
	float w = l*l*5.5*mix(0.16,1.0,smoothstep(-0.10,0.06,v.z)); vec3 p = v+bend*w+vec3(sin(TIME*7.0+v.y*16.0+v.x*9.0),sin(TIME*5.7+v.x*13.0)*0.5,cos(TIME*6.3+v.y*14.0))*w*0.045*stir;
	vec3 d = (p-vec3(0.0,0.172,0.0))/vec3(0.162,0.177,0.170); float r = length(d); return r<1.0 ? mix(p,vec3(0.0,0.172,0.0)+(p-vec3(0.0,0.172,0.0))/max(r,0.2)*(1.0+0.12*(1.0-r)),smoothstep(0.0,0.06,l)) : p; }
void vertex(){ q = VERTEX; VERTEX = swinging(VERTEX,UV.x); }
void fragment(){
	vec3 c = COLOR.rgb; c *= mix(vec3(0.62,0.60,0.80),vec3(1.0),band(0.45,COLOR.a,0.10));
	vec3 nh = normalize(q-vec3(0.0,0.172,0.0)); float z = abs(fract(atan(nh.x,-nh.z)*5.1)-0.5)*0.10; float ring = band(0.66+z,nh.y,0.012)*(1.0-band(0.80-z*0.8,nh.y,0.012))*step(length((q-vec3(0.0,0.172,0.0)).xz),0.26);
	c = mix(c,c*1.40+vec3(0.05,0.07,0.10),ring*0.8*smoothstep(0.75,0.95,dot(normalize(NORMAL),normalize((VIEW_MATRIX*vec4((MODEL_MATRIX*vec4(nh,0.0)).xyz,0.0)).xyz)))); ALBEDO = c; EMISSION = shade(c,1.0)+(LN4(sky_hor).rgb*0.25+LN4(sun_col).rgb*sun_e*0.55)*rimlight(NORMAL,VIEW,0.26)*0.30;

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
