shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;
// Fine ink on scenery, top level only: found where the depth of the picture breaks. Flat surfaces give exactly nothing.
uniform sampler2D dep : hint_depth_texture, repeat_disable, filter_nearest; uniform vec4 ink : source_color = vec4(0.13,0.10,0.24,1.0); uniform float amt = 0.62;
void vertex(){ POSITION = vec4(VERTEX.xy*2.0,1.0,1.0); }
float d(vec2 u){ return textureLod(dep,u,0.0).r; }
void fragment(){
	vec2 p = 1.0/VIEWPORT_SIZE*max(VIEWPORT_SIZE.y/1500.0,1.0); vec2 u = SCREEN_UV; float c = d(u); if(c<0.0002) discard;
	float a = abs(d(u+vec2(p.x,0.0))+d(u-vec2(p.x,0.0))-2.0*c)+abs(d(u+vec2(0.0,p.y))+d(u-vec2(0.0,p.y))-2.0*c); vec4 q = INV_PROJECTION_MATRIX*vec4(0.0,0.0,c,1.0); float z = -q.z/q.w;
	float e = smoothstep(0.010,0.030,a/c); ALBEDO = ink.rgb; ALPHA = e*amt*smoothstep(75.0,14.0,z);
}
