shader_type spatial;
// 3D version of outline.gdshader for Sprite3D / AnimatedSprite3D.
// Applied as material_override only while an animal is highlighted, so the
// sprite uses its normal built-in material the rest of the time.
//
// A custom material replaces the sprite's own one, so the things the sprite
// normally does for us happen here instead (all set from animal_3d.gd):
//   - texture: the current frame's image, or the whole sheet if the frame is an
//     AtlasTexture, so UV already points at the right place. It goes in
//     texture_smooth or texture_pixel, to match the sprite's Texture Filter.
//   - billboarding: matches the sprite's "Billboard" (full) mode.

uniform sampler2D texture_pixel : source_color, filter_nearest, repeat_disable;
uniform sampler2D texture_smooth : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_smooth = false;
uniform bool billboard = true;
uniform bool enabled = true;
uniform vec4 outline_color : source_color = vec4(1.0);
/** Outline thickness in image pixels. */
uniform float outline_width = 1.0;
uniform float alpha_threshold : hint_range(0.0, 1.0) = 0.6;

void vertex() {
	if (billboard) {
		// Face the camera, but keep the sprite's own scale.
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
			INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
			INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
			MODEL_MATRIX[3]);
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}

vec4 sample_sprite(vec2 uv) {
	return use_smooth ? texture(texture_smooth, uv) : texture(texture_pixel, uv);
}

void fragment() {
	vec4 tex = sample_sprite(UV);
	vec3 col = tex.rgb * COLOR.rgb;
	float a = tex.a;

	vec2 size = vec2(use_smooth ? textureSize(texture_smooth, 0) : textureSize(texture_pixel, 0));
	vec2 px = outline_width / size;
	float neighbour = max(
		max(sample_sprite(UV + vec2(px.x, 0.0)).a, sample_sprite(UV - vec2(px.x, 0.0)).a),
		max(sample_sprite(UV + vec2(0.0, px.y)).a, sample_sprite(UV - vec2(0.0, px.y)).a));
	// Thick outlines also check the diagonals, or corners would have gaps.
	if (outline_width > 1.0) {
		vec2 d = px * 0.7071;
		neighbour = max(neighbour, max(
			max(sample_sprite(UV + d).a, sample_sprite(UV - d).a),
			max(sample_sprite(UV + vec2(d.x, -d.y)).a, sample_sprite(UV + vec2(-d.x, d.y)).a)));
	}

	if (enabled && tex.a < alpha_threshold && neighbour >= alpha_threshold) {
		col = outline_color.rgb;
		a = 1.0;
	}

	// Same as the sprite's "Alpha Cut: Discard".
	if (a < 0.5) {
		discard;
	}
	ALBEDO = col;
}
