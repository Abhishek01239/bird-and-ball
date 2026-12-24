shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0); uniform vec3 glow_col : source_color = vec3(1.0,0.4,0.1);
uniform float glow = 2.0; uniform float charge = 0.0; uniform float scale_tile = 1.0; uniform float scale_amt = 0.6; uniform float rough = 0.55;
uniform float rim = 0.35; uniform float fade = 1.0; uniform int skin = 0; // 0 scales, 1 fur, 2 smooth
uniform sampler2D scales : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D fur : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap;
void fragment(){
	if(fade<0.99){ if(fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.98,78.23)))*43758.5)>fade) discard; }
	vec3 c = pow(max(COLOR.rgb*tint,vec3(0.0)),vec3(0.80)); float e = 1.0-COLOR.a; float a = scale_amt*(1.0-smoothstep(0.0,0.03,e));
	if(skin==0) c *= mix(1.0,mix(0.62,1.12,band(0.42,texture(scales,UV*scale_tile/9.0).b,0.08)),a);
	else if(skin==1) c *= mix(0.72,1.10,band(0.45,texture(fur,UV.yx*vec2(0.55,0.30)*scale_tile).b,0.10));
	else c *= mix(0.86,1.06,band(0.5,texture(foam_t,UV*0.11).g,0.06));
	ALBEDO = c; EMISSION = shade(c,1.0)+glow_col*e*(glow+charge*4.0)*0.6+(sky_hor.rgb*0.35+sun_col.rgb*sun_e*0.35)*rimlight(NORMAL,VIEW,0.36)*rim*1.6*step(0.0,NORMAL.y+0.3);
}
