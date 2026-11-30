shader_type spatial;
// 3D version of outline.gdshader for Sprite3D / AnimatedSprite3D.
// Applied as material_override only while an animal is highlighted, so the
// sprite uses its normal built-in material the rest of the time.
//
// A custom material replaces the sprite's own one, so two things the sprite
// normally does for us happen here instead:
//   - texture_albedo: the whole sprite sheet (set from script). Frames are
//     AtlasTextures of that sheet, so UV already points at the right frame.
//   - billboarding: matches the sprite's "Billboard" (full) mode.

uniform sampler2D texture_albedo : source_color, filter_nearest;
uniform bool billboard = true;
uniform bool enabled = true;
uniform vec4 outline_color : source_color = vec4(1.0);
uniform float alpha_threshold : hint_range(0.0, 1.0) = 0.6;

void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}

void fragment() {
	vec4 tex = texture(texture_albedo, UV);
	vec3 col = tex.rgb * COLOR.rgb;
	float a = tex.a;

	if (enabled && tex.a < alpha_threshold) {
		vec2 px = 1.0 / vec2(textureSize(texture_albedo, 0));
		float neighbour = max(
			max(texture(texture_albedo, UV + vec2(px.x, 0.0)).a, texture(texture_albedo, UV - vec2(px.x, 0.0)).a),
			max(texture(texture_albedo, UV + vec2(0.0, px.y)).a, texture(texture_albedo, UV - vec2(0.0, px.y)).a));
		if (neighbour >= alpha_threshold) {
			col = outline_color.rgb;
			a = 1.0;
		}
	}

	// Same as the sprite's "Alpha Cut: Discard".
	if (a < 0.5) {
		discard;
	}
	ALBEDO = col;
}
