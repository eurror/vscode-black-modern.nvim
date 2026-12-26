#language slang 2026

import kitty_custom_shader_types;

static const int GLOW_RADIUS = 6;
static const float GLOW_STRENGTH = 0.8f;

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float pixel = 1.f / float(d.viewport_size_pixels.y);
    float3 light = float3(0.f);
    float total = 0.f;
    for (int i = -GLOW_RADIUS; i <= GLOW_RADIUS; i++) {
        float offset = 2.f * float(i) / float(GLOW_RADIUS);
        float weight = exp(-0.5f * offset * offset);
        float3 encoded = t.a.Sample(t.pos + float2(0.f, float(i) * pixel)).rgb;
        light += weight * encoded * encoded;
        total += weight;
    }
    float ink = saturate(max(color.r, max(color.g, color.b)));
    return float4(color.rgb + GLOW_STRENGTH * light / total * (1.f - ink), color.a);
}
