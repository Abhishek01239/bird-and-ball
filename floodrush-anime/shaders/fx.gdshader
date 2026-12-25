shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// old phones: adding light to bright water there turns red warnings pale yellow, so they are painted on instead (colours: see tools/build_shaders.py)
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#define OLD_GL
#else
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#endif
uniform vec4 col : source_color = vec4(1.0,0.5,0.1,1.0); uniform int mode = 0; uniform float power = 1.0; uniform float t = 0.0;
float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	float a = 0.0;
	if(mode==0){ // danger strip
		float e = max(smoothstep(0.42,0.5,abs(UV.x-0.5)),0.0); float ch = step(0.5,fract(UV.y*12.0-TIME*2.5+abs(UV.x-0.5)*2.0)); a = (0.10+0.20*ch+0.8*e)*(0.75+0.25*sin(TIME*14.0)); a*=smoothstep(0.0,0.06,UV.y)*smoothstep(1.0,0.94,UV.y);
	} else if(mode==1){ // danger ring
		float r = length(UV-0.5)*2.0; a = smoothstep(0.82,0.9,r)*smoothstep(1.0,0.96,r)+0.35*step(r,t)+0.12*step(r,0.9); a*=0.7+0.3*sin(TIME*18.0);
	} else if(mode==2){ // fire / breath column
		float k = n(vec2(UV.x*7.0,UV.y*9.0-TIME*9.0))*0.6+n(vec2(UV.x*15.0,UV.y*20.0-TIME*15.0))*0.4; a = smoothstep(0.42,0.48,k+0.25)*0.6+smoothstep(0.66,0.72,k+0.25)*0.9;
	} else if(mode==3){ // trail
		a = (1.0-UV.y)*smoothstep(0.0,0.3,UV.x)*smoothstep(1.0,0.7,UV.x);
	} else if(mode==4){ // soft bubble
		float f = 1.0-abs(dot(NORMAL,VIEW)); a = smoothstep(0.62,0.68,f)*0.55+smoothstep(0.86,0.90,f)*0.5+0.10+0.35*smoothstep(0.975,0.985,dot(NORMAL,normalize(vec3(-0.45,0.55,0.75))));
	} else { float r=length(UV-0.5)*2.0; a = pow(max(0.0,1.0-r),2.0)*2.0; }
#ifdef OLD_GL
	ALBEDO = min(col.rgb*(1.0+0.25*a)+0.12*a,vec3(1.0)); ALPHA = clamp(a*col.a,0.0,0.9);
#else
	ALBEDO = col.rgb*power*(1.0+a); ALPHA = clamp(a*col.a,0.0,1.0);
#endif
}
