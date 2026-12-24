shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
// Loose ends of the scarf: a wave runs down the cloth, stronger towards the ends.
uniform vec3 bend = vec3(0.0); uniform float stir = 1.0;
void vertex(){ float w = UV.x; float a = TIME*(6.0+4.0*stir)-w*13.0+VERTEX.x*2.0; VERTEX += bend*w*w*2.2+vec3(sin(a*0.8+1.0)*0.55,sin(a),0.0)*w*0.19*(0.35+stir*0.65); NORMAL = normalize(NORMAL-vec3(0.0,0.0,cos(a)*0.9*sign(NORMAL.y))); }
void fragment(){ vec3 c = COLOR.rgb; vec3 n = FRONT_FACING?NORMAL:-NORMAL; NORMAL = n; ALBEDO = c; EMISSION = shade(c,1.0)+(sun_col.rgb*sun_e*0.4)*rimlight(n,VIEW,0.3)*0.4; }
