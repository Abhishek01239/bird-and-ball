shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 q = vec2(UV.x*0.16,(UV.y-TIME*1.6)*0.05); float h = texture(foam_t,q).g*0.6+texture(foam_t,q*vec2(2.3,1.8)+0.4).r*0.35+texture(foam_t,q*0.5+0.7).g*0.35;
	vec3 c = mix(vec3(0.16,0.02,0.05),vec3(0.80,0.06,0.02),band(0.42,h,0.03)); c = mix(c,vec3(1.3,0.32,0.02),band(0.60,h,0.03)); ALBEDO = mix(c,vec3(1.7,1.0,0.25),band(0.80,h,0.03));
}
