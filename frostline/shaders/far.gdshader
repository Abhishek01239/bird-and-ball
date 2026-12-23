shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Distant ranges: eroded heightfields with baked normals, lit by the same sun, seen through aerial perspective.
global uniform vec4 haze : source_color; global uniform vec3 sun_dir; global uniform vec4 sun_col : source_color; global uniform float sun_e; global uniform vec4 sky_top : source_color;
uniform sampler2D tn : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 rock_col : source_color = vec3(0.5); uniform vec3 top_col : source_color = vec3(0.9); uniform vec3 low_col : source_color = vec3(0.3);
uniform float snow_h = 120.0; uniform float veg = 0.0; uniform float dens = 0.0011; uniform float vis = 1.0;
varying float hh; varying float dist; varying vec3 rad;
void vertex(){ hh = VERTEX.y; rad = normalize(vec3(VERTEX.x,0.0,VERTEX.z)); dist = length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz); }
void fragment(){
	vec3 m = texture(tn,UV).rgb; vec2 q = m.xy*2.0-1.0; float up = sqrt(max(0.02,1.0-dot(q,q)));
	vec3 r = normalize(rad); vec3 side = vec3(-r.z,0.0,r.x);
	vec3 nw = normalize(side*q.x+r*q.y+vec3(0.0,1.0,0.0)*up);
	vec3 det = texture(rock,vec2(UV.x*46.0,hh*0.012+UV.y*5.0)).rgb; float dl = dot(det,vec3(0.33));
	vec3 c = rock_col*(0.45+dl*1.7);
	c = mix(c,low_col*(0.6+dl*1.2),veg*smoothstep(0.62,0.82,up+dl*0.15));
	float s = smoothstep(0.0,1.0,(hh-snow_h)/90.0+ (up-0.62)*2.6+(dl-0.35)*0.8); c = mix(c,top_col,s*step(0.01,1.0-step(900.0,snow_h)));
	float occ = clamp(m.z*1.5-0.1,0.25,1.1);
	vec3 l = sun_col.rgb*sun_e*max(dot(nw,sun_dir),0.0)*0.85+mix(haze.rgb,sky_top.rgb,0.5)*(0.35+0.45*up)*occ;
	c *= l;
	float f = 1.0-exp(-dist*dens*mix(1.35,0.55,clamp(hh/260.0,0.0,1.0))); 
	ALBEDO = mix(c,haze.rgb,clamp(f+(1.0-vis),0.0,1.0));
}
