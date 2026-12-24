shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, shadows_disabled;
// Coat in shells: the skin is drawn again a little further out each time, keeping only the hairs that reach that far.
// Hairs are cells of a tiling 3D block looked up where the hair grows, so no texture layout is needed. COLOR.a = open sky, UV.x = length, INSTANCE_CUSTOM.x = layer 0..1.
global uniform vec4 sky_hor : source_color; global uniform vec3 amb_col; global uniform vec4 sun_col : source_color; global uniform vec3 sun_dir; global uniform float sun_e;
uniform sampler3D hair : repeat_enable, filter_linear; uniform float freq = 15.0; uniform float puff = 1.0; uniform vec3 blow = vec3(0.0); uniform float dim = 1.0;
varying vec3 q; varying flat float L;
void vertex(){ L = INSTANCE_CUSTOM.x; q = VERTEX; float l = UV.x*puff; VERTEX += NORMAL*l*L*0.9 + (vec3(0.0,-0.55,0.55)+blow)*l*L*L*0.6; NORMAL = normalize(NORMAL+vec3(0.0,-0.10,0.12)*L*step(0.001,l)); }
void fragment(){
	vec2 t = texture(hair,q*freq).rg; float clump = texture(hair,q*freq*0.23).g;
	if(L>0.0 && (t.r<L*0.98 || UV.x<0.0015)) discard;
	float hairy = smoothstep(0.0,0.008,UV.x); vec3 c = max(mix(vec3(dot(COLOR.rgb,vec3(0.3,0.59,0.11))),COLOR.rgb,1.2),vec3(0.0))*0.92;
	c *= mix(1.0,mix(0.36,1.22,smoothstep(0.0,0.9,L))*(0.74+0.42*t.g)*(0.80+0.40*clump),hairy);
	ALBEDO = c; ROUGHNESS = mix(0.45,0.78,hairy); SPECULAR = mix(0.5,0.28,hairy); AO = COLOR.a; AO_LIGHT_AFFECT = 0.35;
	float f = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0); vec3 sv = normalize((VIEW_MATRIX*vec4(sun_dir,0.0)).xyz);
	// sun through the tips of the coat
	EMISSION = dim*(c*amb_col*0.22*COLOR.a + f*(sky_hor.rgb*0.20+sun_col.rgb*sun_e*0.20*(0.35+0.65*clamp(1.0-dot(sv,VIEW),0.0,1.0)))*mix(vec3(1.0),c*3.0,0.55)*mix(0.35,1.0,L)*COLOR.a);
}
