shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){ float x = abs(UV.x*2.0-1.0); float a = pow(1.0-x,1.6)*pow(1.0-UV.y,0.8)*0.10*(0.85+0.15*sin(TIME*0.7+UV.y*5.0)); ALBEDO = COLOR.rgb*a; }
