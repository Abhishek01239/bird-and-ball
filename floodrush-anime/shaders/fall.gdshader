shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, ambient_light_disabled, shadows_disabled;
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
// Falling water in drawn strands: blue sheet, pale streaks, white threads, torn edges. UV.x metres across, UV.y metres fallen. COLOR r density, g edge softness, a sky.
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap; uniform float speed = 7.0;
void fragment(){
	float y = UV.y; float t = TIME*speed; float a = texture(foam_t,vec2(UV.x*0.42,(y-t)*0.022)).r, b = texture(foam_t,vec2(UV.x*1.10,(y-t*1.15)*0.016)).g, d2 = texture(foam_t,vec2(UV.x*0.13,(y-t*0.8)*0.012)+0.6).g;
	float torn = smoothstep(0.5,6.0,y); float s = a*0.45+b*0.60+d2*0.30; float k = COLOR.r*0.22+torn*0.10; float pale = band(0.70-k,s,0.03), white = band(0.90-k,s,0.03);
	vec3 c = mix(vec3(0.10,0.50,0.72),vec3(0.55,0.85,0.95),pale); c = mix(c,vec3(0.97,0.99,1.0),white); float edge = band(0.42,COLOR.g+(s-0.75)*0.6,0.06);
	ALBEDO = c; EMISSION = shade(c,COLOR.a)+c*0.05; NORMAL = vec3(0.0,0.7,0.7); ALPHA = clamp(mix(0.72,0.30,torn)+pale*0.25+white*0.5,0.0,0.97)*edge;

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
