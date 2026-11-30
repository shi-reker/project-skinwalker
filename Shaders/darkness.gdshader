shader_type canvas_item;

uniform float darkness : hint_range(0.0, 1.0) = 0.0;
uniform vec4 darkness_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

uniform vec2 hole_position = vec2(0.5, 0.5);
uniform float hole_radius = 150.0;
uniform float edge_softness = 40.0;

// Brightness compensation
uniform float brightness_boost : hint_range(0.0, 5.0) = 1.5;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);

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

    vec3 final_color = mix(
        tex.rgb,
        darkness_color.rgb,
        final_darkness
    );

    // Compensate for the dark WorldEnvironment adjustments.
    final_color *= brightness_boost;
    final_color = clamp(final_color, vec3(0.0), vec3(1.0));

    COLOR = vec4(final_color, tex.a);
}