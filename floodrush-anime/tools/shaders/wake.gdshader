shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, ambient_light_disabled, shadows_disabled;
#include "res://shaders/toon.gdshaderinc"
// Trail behind the tube: two curling white crests with a pale turquoise band between, breaking into drawn lace. UV.x across, UV.y age 0..1, COLOR.r strength.
uniform sampler2D foam_t : repeat_enable, filter_linear_mipmap; uniform float open = 1.0; uniform float deep = 1.0;
void vertex(){ vec3 e = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz-VERTEX; VERTEX += normalize(e)*min(0.45,length(e)*0.12)*smoothstep(0.02,0.22,UV.y); }
void fragment(){
	float a = UV.y; float x = abs(UV.x*2.0-1.0); vec2 q = vec2((UV.x-0.5)*(0.5+a*0.7),UV2.y*0.20); float w = texture(foam_t,q).r, w2 = texture(foam_t,q*vec2(2.3,2.1)+0.3).r, g = texture(foam_t,q*0.45+0.1).g; float web = w*0.5+w2*0.3+g*0.45;
	float r = (x-0.72+(g-0.45)*0.35)/mix(0.16,0.26,a); float crest = exp(-r*r); float churn = (1.0-smoothstep(0.30,0.90,x))*mix(1.0,0.30,smoothstep(0.0,0.4,a)); float s = max(crest*0.92,churn*0.60)*COLOR.r*pow(1.0-a,1.5);
	float white = band(1.06-s*0.60,web,0.035), pale = band(0.88-s*0.66,web,0.04)*step(0.05,s); vec3 c = mix(vec3(0.45,0.88,0.94),vec3(1.0),white); ALBEDO = c; EMISSION = shade(c,open)+c*0.06; NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	ALPHA = clamp(white*0.95+pale*0.42,0.0,0.95)*smoothstep(1.0,0.90,x);
}
