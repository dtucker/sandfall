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
                             constant WellUniforms &u [[buffer(0)]]) {
    constexpr sampler crisp(filter::nearest, address::clamp_to_edge);
    float4 g = sand.sample(crisp, in.uv);
    if (g.a > 0.5) return float4(g.rgb, 1);
    // stripes: lines where x + (side - y) is a multiple of 9, i.e. x - y measured from the bottom left
    float2 pt = in.uv * u.side;
    float t = fmod(pt.x + pt.y, 9.0);         // lines x + y = 9k run bottom left to top right
    float d = min(t, 9.0 - t) / 1.41421356;   // distance to the nearest line, in points
    float aa = 0.5 / max(u.scale, 1.0);
    float on = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, d);  // 2 pt wide
    return mix(u.well, u.wellLine, on);
}
