//
//shader_type canvas_item;
//
//uniform float sway_speed : hint_range(0.0, 5.0) = 1.5;
//uniform float sway_strength : hint_range(0.0, 5.0) = 1.5;
//
//// Leaf color detection
//uniform float green_threshold = 0.08;
//uniform float green_dominance = 1.15;
//
//// Sway transition
//uniform float sway_falloff : hint_range(0.0, 1.0) = 0.25;
//
//void vertex() {
    //// Sample the texture color at this vertex.
    //vec4 tex = texture(TEXTURE, UV);
    //vec3 color = tex.rgb;
//
    //// Detect green-dominant pixels.
    //float green_score = color.g - max(color.r, color.b);
//
    //float leaf_mask = smoothstep(
        //green_threshold,
        //green_threshold + 0.08,
        //green_score
    //);
//
    //// Reduce sway near the lower part of the tree.
    //leaf_mask *= smoothstep(
        //0.0,
        //sway_falloff,
        //1.0 - UV.y
    //);
//
    //float sway = sin(TIME * sway_speed);
//
    //VERTEX.x += sway * sway_strength * leaf_mask;
//}
