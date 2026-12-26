#language slang 2026

import kitty_custom_shader_types;

static const int GLOW_RADIUS = 6;
static const float2 GLOWING_SATURATION = float2(0.25f, 0.6f);
static const float2 GLOWING_BRIGHTNESS = float2(0.1f, 0.5f);

float
window_mask(float2 pos, KittyCustomShaderData d) {
    float2 low = d.active_window_geometry.xy;
    float2 high = low + d.active_window_geometry.zw;
    return all(pos >= low) && all(pos <= high) ? d.active_window_alternate_screen : 0.f;
}

float3
emitted_light(float3 color) {
    float brightest = max(color.r, max(color.g, color.b));
    float darkest = min(color.r, min(color.g, color.b));
    float saturation = (brightest - darkest) / max(brightest, 1e-4f);
    return color * smoothstep(GLOWING_SATURATION.x, GLOWING_SATURATION.y, saturation)
        * smoothstep(GLOWING_BRIGHTNESS.x, GLOWING_BRIGHTNESS.y, brightest);
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float pixel = 1.f / float(d.viewport_size_pixels.x);
    float3 light = float3(0.f);
    float total = 0.f;
    for (int i = -GLOW_RADIUS; i <= GLOW_RADIUS; i++) {
        float offset = 2.f * float(i) / float(GLOW_RADIUS);
        float weight = exp(-0.5f * offset * offset);
        float2 pos = t.pos + float2(float(i) * pixel, 0.f);
        light += weight * window_mask(pos, d) * emitted_light(t.backbuffer.Sample(pos).rgb);
        total += weight;
    }
    return float4(sqrt(light / total), 1.f);
}
