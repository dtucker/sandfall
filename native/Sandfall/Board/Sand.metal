#include <metal_stdlib>
using namespace metal;

// The picture well: the sand texture (one texel per grain, drawn crisp) over the empty well's diagonal stripes.
// Port of the web's render(): CV.well fill, CV.wellLine strokes 2 px wide every 9 px from bottom left to top right,
// then the sand image scaled up with smoothing off.

struct WellUniforms {
    float4 well;
    float4 wellLine;
    float side;      // the picture's side in points
    float scale;     // pixels per point
    float reveal;    // the finished picture fading back in: 0...1 (0 = not yet)
    float revealDY;  // ...dropping into place from this far down, in points
    float sheenX;    // centre of the sheen sweeping across it, in points (far outside = none)
};

struct VOut { float4 pos [[position]]; float2 uv; };

vertex VOut sandVertex(uint vid [[vertex_id]]) {
    // one triangle strip covering the view
    float2 p = float2((vid & 1) ? 1.0 : -1.0, (vid & 2) ? -1.0 : 1.0);
    VOut o;
    o.pos = float4(p, 0, 1);
    o.uv = float2((p.x + 1) * 0.5, (1 - p.y) * 0.5);
    return o;
}

fragment float4 sandFragment(VOut in [[stage_in]],
                             texture2d<float> sand [[texture(0)]],
                             texture2d<float> start [[texture(1)]],
                             constant WellUniforms &u [[buffer(0)]]) {
    constexpr sampler crisp(filter::nearest, address::clamp_to_edge);
    float2 pt = in.uv * u.side;
    float4 c;
    float4 g = sand.sample(crisp, in.uv);
    if (g.a > 0.5) c = float4(g.rgb, 1);
    else {
        // stripes: lines x + y = 9k, 2 pt wide, bottom left to top right
        float t = fmod(pt.x + pt.y, 9.0);
        float d = min(t, 9.0 - t) / 1.41421356;
        float aa = 0.5 / max(u.scale, 1.0);
        float on = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, d);
        c = mix(u.well, u.wellLine, on);
    }
    if (u.reveal > 0) {
        // the finished picture comes back whole (the sand as it started), with a sheen sweeping across it
        float2 sp = float2(pt.x, pt.y - u.revealDY);
        if (sp.y >= 0 && sp.y < u.side) {
            float4 s = start.sample(crisp, sp / u.side);
            c.rgb = mix(c.rgb, s.rgb, s.a * u.reveal);
        }
        if (abs(pt.x - u.sheenX) < 14) c.rgb = mix(c.rgb, float3(1), 0.4);
    }
    return c;
}
