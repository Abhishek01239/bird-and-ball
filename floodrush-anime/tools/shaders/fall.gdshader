shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, ambient_light_disabled, shadows_disabled;
#include "res://shaders/toon.gdshaderinc"
// Falling water in drawn strands: blue sheet, pale streaks, white threads, torn edges. UV.x metres across, UV.y metres fallen. COLOR r density, g edge softness, a sky.
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap; uniform float speed = 7.0;
void fragment(){
	float y = UV.y; float t = TIME*speed; float a = texture(foam_t,vec2(UV.x*0.42,(y-t)*0.022)).r, b = texture(foam_t,vec2(UV.x*1.10,(y-t*1.15)*0.016)).g, d2 = texture(foam_t,vec2(UV.x*0.13,(y-t*0.8)*0.012)+0.6).g;
	float torn = smoothstep(0.5,6.0,y); float s = a*0.45+b*0.60+d2*0.30; float k = COLOR.r*0.22+torn*0.10; float pale = band(0.70-k,s,0.03), white = band(0.90-k,s,0.03);
	vec3 c = mix(vec3(0.10,0.50,0.72),vec3(0.55,0.85,0.95),pale); c = mix(c,vec3(0.97,0.99,1.0),white); float edge = band(0.42,COLOR.g+(s-0.75)*0.6,0.06);
	ALBEDO = c; EMISSION = shade(c,COLOR.a)+c*0.05; NORMAL = vec3(0.0,0.7,0.7); ALPHA = clamp(mix(0.72,0.30,torn)+pale*0.25+white*0.5,0.0,0.97)*edge;
}
