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
// Flat painted colour: paint, cloth, plastic, metal, glass. COLOR.a = visible sky.
uniform float rough = 0.6; uniform float metal = 0.0; uniform float glow = 0.0; uniform float wear = 0.3; uniform float spec = 0.5; uniform float glassy = 0.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec3 c = pow(max(COLOR.rgb,vec3(0.0)),vec3(0.82)); vec3 wn = (INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz; vec3 V = (INV_VIEW_MATRIX*vec4(VIEW,0.0)).xyz;
	float hi = 0.0;
	if(glassy>0.5){ // window: sky colour in slanted bands
		vec3 R = reflect(-V,wn); float d = fract((wp.x+wp.z)*0.35+wp.y*0.42); float b = step(0.30,d)*step(d,0.52)+step(0.60,d)*step(d,0.66);
		c = mix(vec3(0.05,0.13,0.26)+c*0.35,LN4(sky_hor).rgb,(0.22+0.42*clamp(R.y,0.0,1.0))*(0.75+0.6*b)*smoothstep(0.0,0.4,COLOR.a)); }
	else { vec3 H = normalize(sun_dir+V); hi = band(mix(0.985,0.90,rough),dot(wn,H),0.006)*(1.0-smoothstep(0.45,0.62,rough))*step(0.02,sun_e)*COLOR.a; }
	ALBEDO = c; EMISSION = shade(c,COLOR.a)+c*glow+hi*vec3(0.75,0.75,0.70)*(0.4+metal*0.4);

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
