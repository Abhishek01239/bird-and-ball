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
// Painted surfaces on modelled geometry. UV in metres. tc = grey brushwork (or a coloured picture when full = 1). COLOR = tint x occlusion, a = visible sky.
global uniform float wet;
uniform sampler2D tc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float grey = 0.0; uniform float tile = 0.5; uniform vec3 tint = vec3(1.0); uniform float full = 0.0; uniform float paint = 1.0; uniform float grime = 1.0; uniform float wetup = 1.0; uniform vec3 vein = vec3(0.0); uniform float lum = 0.0;
varying vec3 wp; varying vec3 wnrm;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wnrm = normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
void fragment(){
	vec3 t = LNG(texture(tc,UV*tile),grey).rgb; vec3 v = max(COLOR.rgb,vec3(0.0)); vec3 c;
	if(full>0.5) c = t*tint*v;
	else { float k = smoothstep(0.07,0.42,t.r); c = tint*v*mix(vec3(1.0),mix(vec3(0.52,0.54,0.72),vec3(1.30,1.25,1.12),k),paint); }
	float w = tn2(wp.xz*0.16+wp.y*0.23)*0.65+tn2(vec2((wp.x+wp.z)*1.1,wp.y*0.35))*0.35; c *= mix(vec3(1.0),mix(vec3(0.86,0.88,0.97),vec3(1.08,1.06,1.0),band(0.5,w,0.16)),grime);
	float up = smoothstep(0.7,0.95,wnrm.y)*wet*wetup; c = mix(c,c*0.82+LN4(sky_hor).rgb*0.10,up*0.6*band(0.52,tn2(wp.xz*0.5),0.03));
	ALBEDO = c; EMISSION = shade(c,COLOR.a)+c*lum;
	if(vein.x+vein.y>0.0){ float x = 1.0-smoothstep(0.02,0.045,abs(tn2(UV*0.42)*0.7+tn2(UV*1.3)*0.3-0.5)); EMISSION += vein*x*smoothstep(0.35,0.62,tn2(UV*0.09+7.0))*smoothstep(90.0,25.0,-VERTEX.z); }

#ifdef OLD_GL
	EMISSION = enc(EMISSION); ALBEDO = enc(ALBEDO);
#endif
}
