shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_burley, specular_schlick_ggx;
// Leaf and needle clusters baked from full-resolution plant scans. COLOR.rgb = depth-in-crown occlusion x tint, COLOR.a = sway weight.
global uniform float wind; global uniform float wet; global uniform float snowfall; global uniform vec4 pusher; global uniform vec3 amb_col;
uniform sampler2D tc : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tn : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0); uniform float gain = 1.0; uniform float gray = 0.0;
uniform vec3 top_col : source_color = vec3(0.9,0.93,0.97); uniform float top_amt = 0.0;
uniform float sway = 0.35; uniform float flutter = 0.05; uniform float back = 0.45; uniform float cut = 0.42;
uniform vec3 glow_col : source_color = vec3(0.0); uniform float glow = 0.0;
varying float k0;
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz; float w = COLOR.a; k0 = fract(o.x*0.37+o.z*0.71);
	float g = 0.55+0.45*sin(TIME*0.55+o.x*0.035-o.z*0.03); // gusts travel across the landscape
	float a = (sin(TIME*1.25+k0*6.3+o.x*0.1)*0.6+0.5)*g;
	VERTEX.x += a*w*w*sway*wind; VERTEX.z += sin(TIME*0.95+k0*9.0)*g*w*w*sway*0.45*wind;
	VERTEX += vec3(sin(TIME*4.1+VERTEX.y*2.3+VERTEX.x*1.7),sin(TIME*3.3+VERTEX.z*2.1)*0.6,cos(TIME*3.7+VERTEX.x*2.0))*flutter*w*(0.3+g)*wind;
	vec3 d = VERTEX-pusher.xyz; float r = length(d.xz); float p = smoothstep(pusher.w,pusher.w*0.25,r)*smoothstep(pusher.w*1.4,0.0,abs(d.y));
	VERTEX.xz += normalize(d.xz+0.001)*p*w*2.6; VERTEX.y -= p*w*1.1; // giants push plants aside
}
void fragment(){
	vec4 t = texture(tc,UV); vec2 ts = vec2(textureSize(tc,0)); vec2 dx=dFdx(UV)*ts, dy=dFdy(UV)*ts;
	float mip = max(0.0,0.5*log2(max(dot(dx,dx),dot(dy,dy))));
	if(t.a*(1.0+mip*0.16)<cut) discard; // keeps crowns dense in the distance
	vec3 m = texture(tn,UV).rgb; float l = dot(t.rgb,vec3(0.3,0.59,0.11));
	vec3 c = mix(t.rgb,vec3(l),gray)*tint*gain*COLOR.rgb;
	vec3 b = FRONT_FACING?NORMAL:-NORMAL; vec2 q = m.xy*2.0-1.0; vec3 nn = normalize(b+(TANGENT*q.x+BINORMAL*q.y)*0.55);
	vec3 wn = (INV_VIEW_MATRIX*vec4(nn,0.0)).xyz; float cover = max(top_amt,snowfall*0.8);
	if(cover>0.01){ float s = smoothstep(0.45,0.8,wn.y*0.62+l*0.9+k0*0.12-(1.0-cover)*0.8); c = mix(c,(top_amt>0.0?top_col:vec3(0.85,0.88,0.93))*(0.55+0.45*COLOR.g),s); }
	ALBEDO = c*(1.0-wet*0.2); NORMAL = nn; ROUGHNESS = mix(0.82,0.5,wet); SPECULAR = 0.25;
	BACKLIGHT = c*back; EMISSION = glow_col*glow*l*COLOR.g+c*amb_col*0.16;
}
