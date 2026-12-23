shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
// Vertex colour carries albedo; alpha below 1 marks glowing parts. UV2.x = wind sway weight.
uniform sampler2D detail : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D detail_n : repeat_enable, filter_linear_mipmap; uniform float pbr = 0.0; // normal xy + roughness
uniform float detail_amt = 0.0;
uniform float detail_tile = 1.0;
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform float glow = 2.5;
uniform float sway = 0.0;
uniform vec3 top_col : source_color = vec3(1.0);
uniform float top_amt = 0.0;
varying float up;
void vertex(){
	if(sway>0.0){ vec3 w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float k = UV2.x*sway;
		VERTEX.x += sin(TIME*1.7+w.x*0.3+w.z*0.25)*k; VERTEX.z += cos(TIME*1.3+w.x*0.2)*k*0.6; }
	up = normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz).y;
}
void fragment(){
	vec3 c = COLOR.rgb;
	if(detail_amt>0.0){ vec3 t = texture(detail,UV*detail_tile).rgb; c *= mix(vec3(1.0), t*2.4, detail_amt); }
	c = mix(c, top_col, top_amt*smoothstep(0.35,0.75,up));
	ALBEDO = c; ROUGHNESS = rough; if(pbr>0.5){ vec3 q = texture(detail_n,UV*detail_tile).rgb; NORMAL_MAP = vec3(q.xy,1.0); NORMAL_MAP_DEPTH = 1.1; ROUGHNESS = q.z; } METALLIC = metal; SPECULAR = 0.35;
	EMISSION = COLOR.rgb*(1.0-COLOR.a)*glow;
	if(sway>0.0 && !FRONT_FACING) NORMAL = -NORMAL; // foliage keeps its soft outward normals
}
