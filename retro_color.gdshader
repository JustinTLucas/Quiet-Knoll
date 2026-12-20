shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform float grain_amount : hint_range(0.0,0.05) = 0.018;
uniform float dither_amount : hint_range(0.0,1.5) = 0.94;
const float BAYER[16] = float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);

uniform float impact = 0.0;
void fragment() {
	// One sample per world pixel, not per physical display pixel.
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE);
	ivec2 index = ivec2(mod(cell,4.0));
	float pattern = (BAYER[index.x + index.y * 4] + 0.5) / 16.0 - 0.5;
	float tick = mod(floor(TIME * 12.0), 256.0);
	vec3 seed = fract(vec3(cell, tick) * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed,seed.yzx + 33.33);
	float noise = fract((seed.x + seed.y) * seed.z) - 0.5;
	vec2 jitter = vec2(impact*impact*TEXTURE_PIXEL_SIZE.x*2.1*sin(cell.y*.16+tick),0.0);
	vec3 rgb = texture(TEXTURE, UV+jitter).rgb;
	vec2 edge = UV * 2.0 - 1.0;
	rgb=mix(rgb,vec3(.48,.035,.016),impact*.61*smoothstep(.12,1.8,dot(edge,edge)));
	rgb *= 1.0 - 0.105 * smoothstep(0.22, 1.85, dot(edge,edge));
	rgb = (rgb - 0.45) * 1.07 + 0.435;
	rgb += noise * grain_amount;
	COLOR = vec4(floor(clamp(rgb * 31.0 + 0.5 + pattern * dither_amount,0.0,31.0))/31.0, 1.0);
}