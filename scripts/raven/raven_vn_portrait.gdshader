shader_type canvas_item;
// One character drawing that is alive: a sigh lifts the chest, a nod moves the head, and
// an expression, closed eyelids and an open mouth are laid over the face. Everything on
// the face is read at the same moved point, so it can never slide off.

uniform float lift = 0.0;            // chest of a sigh, part of the picture height
uniform vec2 head = vec2(0.0);       // head shift, part of the picture size
uniform sampler2D faces : source_color, filter_linear_mipmap, hint_default_transparent;
uniform vec4 face_at = vec4(0.0);    // place on the drawing: x, y, width, height
uniform vec4 face_cut = vec4(0.0);   // place in the sheet of faces
uniform vec4 lids_at = vec4(0.0);
uniform vec4 lids_cut = vec4(0.0);
uniform vec4 mouth_at = vec4(0.0);
uniform vec4 mouth_cut = vec4(0.0);
uniform float lids = 0.0;
uniform float mouth = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec4 over(vec4 under, vec2 uv, vec4 at, vec4 cut, float amount) {
	vec2 inside = (uv - at.xy) / max(at.zw, vec2(0.0001));
	vec4 top = texture(faces, cut.xy + clamp(inside, vec2(0.0), vec2(1.0)) * cut.zw);
	vec2 in_place = step(vec2(0.0), inside) * step(inside, vec2(1.0));
	return vec4(mix(under.rgb, top.rgb, top.a * amount * in_place.x * in_place.y * step(0.0001, at.z)), under.a);
}

void fragment() {
	vec2 uv = UV;
	float above_waist = smoothstep(0.52, 0.22, UV.y);
	float above_neck = smoothstep(0.225, 0.165, UV.y);
	uv.y += lift * above_waist;
	uv.x = 0.5 + (uv.x - 0.5) * (1.0 - lift * 1.6 * above_waist * (1.0 - above_neck));
	uv -= head * above_neck;
	vec4 color = texture(TEXTURE, uv);
	color = over(color, uv, face_at, face_cut, 1.0);
	color = over(color, uv, lids_at, lids_cut, lids);
	color = over(color, uv, mouth_at, mouth_cut, mouth);
	COLOR = color * tint;
}
