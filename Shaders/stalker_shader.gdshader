
shader_type canvas_item;

uniform float contrast : hint_range(0.0, 3.0) = 1.5;
uniform float brightness : hint_range(-1.0, 1.0) = 0.0;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);

    vec3 color = tex.rgb;

    // Increase contrast around the midpoint.
    color = (color - vec3(0.5)) * contrast + vec3(0.5);

    // Adjust brightness.
    color += vec3(brightness);

    COLOR = vec4(clamp(color, 0.0, 1.0), tex.a) * COLOR;
}
