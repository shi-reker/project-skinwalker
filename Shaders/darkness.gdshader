shader_type canvas_item;

uniform float darkness : hint_range(0.0, 1.0) = 0.0;
uniform vec4 darkness_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

uniform vec2 hole_position = vec2(0.5, 0.5);
uniform float hole_radius = 150.0;
uniform float edge_softness = 40.0;

uniform float brightness_boost : hint_range(0.0, 5.0) = 1.5;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);

    if (darkness <= 0.0) {
        COLOR = tex;
    } else {
        vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;

        float dist = distance(
            (SCREEN_UV - hole_position) * screen_size,
            vec2(0.0)
        );

        float mask = smoothstep(
            hole_radius - edge_softness,
            hole_radius,
            dist
        );

        float final_darkness = darkness * mask;

        vec3 darkened_color = mix(
            tex.rgb,
            darkness_color.rgb,
            final_darkness
        );

        vec3 compensated_color = darkened_color * brightness_boost;

        vec3 final_color = mix(
            tex.rgb,
            compensated_color,
            final_darkness
        );

        COLOR = vec4(clamp(final_color, 0.0, 1.0), tex.a);
    }
}