shader_type spatial;
render_mode specular_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D skin : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform float snap : hint_range(0.0,1.0) = 0.44;

uniform float stain = 0.0;
varying vec3 local_pos;
void vertex() {
	local_pos = VERTEX;
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// Snap projected coordinates, never world positions or collision geometry.
	if (clip.w > 0.15 && PROJECTION_MATRIX[3][3] == 0.0) {
		vec2 scale = VIEWPORT_SIZE * 0.5;
		vec2 pixel = clip.xy * scale / clip.w;
		clip.xy = mix(pixel, floor(pixel + 0.5), snap) * clip.w / scale;
	}
	POSITION = clip;
}

void fragment() {
	ALBEDO = tint.rgb * texture(skin, UV).rgb;
	if(stain > 0.0){
		vec2 p = floor(local_pos.xy*80.0)/80.0;
		float fleck = fract(sin(dot(p,vec2(98.7,39.1)))*1357.0);
		float d=length((p-vec2(.085,1.16))*vec2(1.5,.85));
		float mark=1.0-smoothstep(.06,.145,d+.076*fleck-.045*stain);
		ALBEDO=mix(ALBEDO,vec3(.105,.007,.004),mark*min(1.0,stain*2.0));
	}
	ROUGHNESS = 1.0;
}