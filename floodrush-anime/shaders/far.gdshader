shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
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
// Distant ranges painted in a few flat tones that pale with distance.
global uniform vec4 haze : source_color;
uniform sampler2D tn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 rock_col : source_color = vec3(0.5); uniform vec3 top_col : source_color = vec3(0.9); uniform vec3 low_col : source_color = vec3(0.3);
uniform float snow_h = 120.0; uniform float veg = 0.0; uniform float dens = 0.0011; uniform float vis = 1.0;
varying float hh; varying float dist; varying vec3 rad;
void vertex(){ hh = VERTEX.y; rad = normalize(vec3(VERTEX.x,0.0,VERTEX.z)); dist = length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz); }
void fragment(){
	vec3 m = texture(tn,UV,1.0).rgb; vec2 q = m.xy*2.0-1.0; float up = sqrt(max(0.02,1.0-dot(q,q))); vec3 r = normalize(rad); vec3 side = vec3(-r.z,0.0,r.x); vec3 nw = normalize(side*q.x+r*q.y+vec3(0.0,up,0.0));
	vec3 c = mix(LN3(rock_col),LN3(low_col),veg*band(0.74,up,0.05)); float s = band(0.5,(hh-snow_h)/90.0+(up-0.62)*2.4,0.06); c = mix(c,LN3(top_col),s*step(snow_h,900.0));
	float l = dot(nw,sun_dir); c = shade(c,1.0)+c*LN4(sun_col).rgb*sun_e*(band(0.42,l,0.05)*0.75+band(0.72,l,0.05)*0.25);
	float f = 1.0-exp(-dist*dens*mix(1.6,0.7,clamp(hh/260.0,0.0,1.0))); ALBEDO = mix(c,LN4(haze).rgb,clamp(f+(1.0-vis),0.0,1.0));

#ifdef OLD_GL
	ALBEDO = enc(ALBEDO);
#endif
}
