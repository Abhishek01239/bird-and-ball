shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Photographed facades on modelled buildings. UV is in facade repeats; tc.a stores (1 - window light).
global uniform float night; global uniform float wet;
uniform sampler2D tc : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D tn : filter_linear_mipmap, repeat_enable;
uniform float glass = 0.0; uniform vec3 tint : source_color = vec3(1.0); uniform float gain = 1.0; uniform float lit = 1.6; uniform float cells = 8.0;
varying float sd;
float h(vec2 q){ return fract(sin(dot(q,vec2(12.9898,78.233)))*43758.5453); }
void vertex(){ sd = floor(INSTANCE_CUSTOM.x*8.0); }
void fragment(){
	vec2 u = UV+vec2(sd*0.25,sd*0.125); vec4 t = texture(tc,u); vec3 m = texture(tn,u).rgb;
	vec3 c = t.rgb*COLOR.rgb*tint*gain; float win = 1.0-smoothstep(0.25,0.6,m.z);
	float on = (1.0-t.a)*step(0.35,h(floor(u*cells)+sd));
	NORMAL_MAP = vec3(m.xy,1.0); ALBEDO = c; ROUGHNESS = clamp(m.z,0.07,1.0)*(1.0-wet*0.25);
	METALLIC = win*glass; SPECULAR = 0.55;
	EMISSION = t.rgb*on*lit*(0.25+night*1.4);
}
