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
// Trail behind the tube: two curling white crests with a pale turquoise band between, breaking into drawn lace. UV.x across, UV.y age 0..1, COLOR.r strength.
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap; uniform float open = 1.0; uniform float deep = 1.0;
void vertex(){ vec3 e = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz-VERTEX; VERTEX += normalize(e)*min(0.45,length(e)*0.12)*smoothstep(0.02,0.22,UV.y); }
void fragment(){
	float a = UV.y; float x = abs(UV.x*2.0-1.0); vec2 q = vec2((UV.x-0.5)*(0.5+a*0.7),UV2.y*0.20); float w = texture(foam_t,q).r, w2 = texture(foam_t,q*vec2(2.3,2.1)+0.3).r, g = texture(foam_t,q*0.45+0.1).g; float web = w*0.5+w2*0.3+g*0.45;
	float r = (x-0.72+(g-0.45)*0.35)/mix(0.16,0.26,a); float crest = exp(-r*r); float churn = (1.0-smoothstep(0.30,0.90,x))*mix(1.0,0.30,smoothstep(0.0,0.4,a)); float s = max(crest*0.92,churn*0.60)*COLOR.r*pow(1.0-a,1.5);
	float white = band(1.06-s*0.60,web,0.035), pale = band(0.88-s*0.66,web,0.04)*step(0.05,s); vec3 c = mix(vec3(0.45,0.88,0.94),vec3(1.0),white); ALBEDO = c; EMISSION = shade(c,open)+c*0.06; NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	ALPHA = clamp(white*0.95+pale*0.42,0.0,0.95)*smoothstep(1.0,0.90,x);

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
