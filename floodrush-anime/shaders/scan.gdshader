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
// Modelled rocks, trunks and cliffs with painted colour. COLOR = baked occlusion x instance tint.
global uniform float wet; global uniform float snowfall;
uniform sampler2D tc : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D tn : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0); uniform float gain = 1.0; uniform float gray = 0.0;
uniform vec3 top_col : source_color = vec3(0.9,0.93,0.97); uniform float top_amt = 0.0; uniform vec3 glow_col : source_color = vec3(0.0); uniform float glow = 0.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec3 t = LN4(texture(tc,UV)).rgb; vec3 m = texture(tn,UV,1.5).rgb; float l = dot(t,vec3(0.3,0.59,0.11));
	vec3 c = mix(t,vec3(l),gray)*LN3(tint)*gain*COLOR.rgb*1.7; vec2 q = (m.xy*2.0-1.0)*0.8; vec3 nn = normalize(TANGENT*q.x+BINORMAL*q.y+NORMAL*sqrt(max(0.1,1.0-dot(q,q))));
	vec3 wn = (INV_VIEW_MATRIX*vec4(nn,0.0)).xyz; float cover = max(top_amt,snowfall); EMISSION = vec3(0.0);
	if(cover>0.01){ float k = tn2(wp.xz*1.7+wp.y); float s = band(0.86,wn.y+k*0.40-(1.0-cover)*0.7,0.03); c = mix(c,snowfall>top_amt?vec3(0.90,0.94,1.0):LN3(top_col),s); }
	if(glow>0.0){ float v = 1.0-smoothstep(0.015,0.035,abs(tn2(wp.xz*0.42+wp.y*0.35)-0.5)); EMISSION += LN3(glow_col)*glow*v*smoothstep(0.6,0.0,wn.y)*smoothstep(70.0,20.0,-VERTEX.z); }
	EMISSION += shade(c,1.0); ALBEDO = c; NORMAL = nn;

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
