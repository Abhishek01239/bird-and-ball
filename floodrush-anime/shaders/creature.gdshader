shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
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
uniform vec3 tint : source_color = vec3(1.0); uniform vec3 glow_col : source_color = vec3(1.0,0.4,0.1);
uniform float glow = 2.0; uniform float charge = 0.0; uniform float scale_tile = 1.0; uniform float scale_amt = 0.6; uniform float rough = 0.55;
uniform float rim = 0.35; uniform float fade = 1.0; uniform int skin = 0; // 0 scales, 1 fur, 2 smooth
uniform sampler2D scales : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D fur : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap;
void fragment(){
	if(fade<0.99){ if(fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.98,78.23)))*43758.5)>fade) discard; }
	vec3 c = pow(max(COLOR.rgb*LN3(tint),vec3(0.0)),vec3(0.80)); float e = 1.0-COLOR.a; float a = scale_amt*(1.0-smoothstep(0.0,0.03,e));
	if(skin==0) c *= mix(1.0,mix(0.62,1.12,band(0.42,texture(scales,UV*scale_tile/9.0).b,0.08)),a);
	else if(skin==1) c *= mix(0.72,1.10,band(0.45,texture(fur,UV.yx*vec2(0.55,0.30)*scale_tile).b,0.10));
	else c *= mix(0.86,1.06,band(0.5,texture(foam_t,UV*0.11).g,0.06));
	ALBEDO = c; EMISSION = shade(c,1.0)+LN3(glow_col)*e*(glow+charge*4.0)*0.6+(LN4(sky_hor).rgb*0.35+LN4(sun_col).rgb*sun_e*0.35)*rimlight(NORMAL,VIEW,0.36)*rim*1.6*step(0.0,NORMAL.y+0.3);

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
