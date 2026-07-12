//
//  Shaders.metal
//  MossLightTales
//
//  Look-prototype shaders: linger/bloom compute, ground, props, billboard sprites.
//

#include <metal_stdlib>
using namespace metal;

// The linger texture maps world XZ in [-kWorldHalf, kWorldHalf] to UV [0, 1].
// Keep in sync with Renderer.worldHalf.
constant float kWorldHalf = 12.0;

struct Uniforms {
    float4x4 viewProj;
    float4   cameraPosTime;  // xyz = camera position, w = time
    float4   cameraRight;    // xyz = camera right (billboard axis)
    float4   wizardPos;      // xyz = wizard position, w = light count
    float4   sunDir;         // xyz = direction sunlight travels, w = nightness 0..1
    float4   sunColor;       // rgb premultiplied by intensity (zero at night)
    float4   ambient;        // rgb ambient for the current time of day
    float4   fogColor;       // rgb fog/sky for the current time of day
};

// ---------------------------------------------------------------------------
// Linger update: decay light residue (R), grow moss (G) where residue is strong.
// ---------------------------------------------------------------------------

struct Splat {
    float4 data; // xy = world xz, z = radius, w = strength
};

kernel void lingerUpdate(texture2d<float, access::read>  src [[texture(0)]],
                         texture2d<float, access::write> dst [[texture(1)]],
                         constant Splat*  splats     [[buffer(0)]],
                         constant uint&   splatCount [[buffer(1)]],
                         constant float&  dt         [[buffer(2)]],
                         uint2 gid [[thread_position_in_grid]])
{
    uint w = dst.get_width(), h = dst.get_height();
    if (gid.x >= w || gid.y >= h) return;

    float2 uv = (float2(gid) + 0.5) / float2(w, h);
    float2 world = uv * (kWorldHalf * 2.0) - kWorldHalf;

    float4 v = src.read(gid);
    float r = v.r * exp(-dt * 0.35); // linger fades
    float g = v.g;                   // moss persists

    for (uint i = 0; i < splatCount; i++) {
        float4 s = splats[i].data;
        float d = distance(world, s.xy);
        r = max(r, smoothstep(s.z, s.z * 0.25, d) * s.w);
    }

    // Where light has lingered strongly, moss blooms — and stays.
    if (r > 0.45) g = min(1.0, g + dt * 0.9 * (r - 0.45) / 0.55);

    dst.write(float4(r, g, 0, 1), gid);
}

// ---------------------------------------------------------------------------
// Shared lighting
// ---------------------------------------------------------------------------

static float3 applyLights(float3 worldPos, float3 normal,
                          constant float4* lights, uint count)
{
    float3 sum = 0;
    for (uint i = 0; i < count; i++) {
        float4 lp = lights[i * 2];      // xyz pos, w intensity
        float4 lc = lights[i * 2 + 1];  // rgb color
        float3 toL = lp.xyz - worldPos;
        float  dist = length(toL);
        float  att = lp.w / (1.0 + dist * dist * 0.18);
        float  ndl = saturate((dot(normal, toL / max(dist, 1e-4)) + 0.25) / 1.25);
        sum += lc.rgb * att * ndl;
    }
    return sum;
}

static float3 applyFog(float3 color, float3 worldPos, float3 cameraPos, float3 fogColor)
{
    float fog = saturate((distance(worldPos, cameraPos) - 16.0) / 20.0);
    return mix(color, fogColor, fog);
}

static float3 sceneLight(float3 worldPos, float3 normal,
                         constant Uniforms& u, constant float4* lights)
{
    float3 sun = u.sunColor.rgb * saturate(dot(normal, -u.sunDir.xyz));
    return u.ambient.rgb + sun + applyLights(worldPos, normal, lights, uint(u.wizardPos.w));
}

static float hash21(float2 p)
{
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

// ---------------------------------------------------------------------------
// Ground
// ---------------------------------------------------------------------------

struct GroundOut {
    float4 position [[position]];
    float3 worldPos;
};

vertex GroundOut groundVertex(uint vid [[vertex_id]],
                              constant float3* verts   [[buffer(0)]],
                              constant Uniforms& u     [[buffer(1)]])
{
    GroundOut out;
    out.worldPos = verts[vid];
    out.position = u.viewProj * float4(verts[vid], 1);
    return out;
}

fragment float4 groundFragment(GroundOut in [[stage_in]],
                               constant Uniforms& u    [[buffer(0)]],
                               constant float4* lights [[buffer(1)]],
                               texture2d<float> linger [[texture(0)]])
{
    constexpr sampler smp(address::clamp_to_edge, filter::linear);

    // Pixel-quantized ground cells (8 cells per world unit) for the pixel-art read.
    float2 cell = floor(in.worldPos.xz * 8.0) / 8.0;
    float  n = hash21(cell);

    // Sample linger at the cell center so glow/moss share the pixel grid.
    float2 uv = (cell + 0.0625 + kWorldHalf) / (kWorldHalf * 2.0);
    float4 lv = linger.sample(smp, uv);

    float3 dirt = mix(float3(0.14, 0.115, 0.10), float3(0.20, 0.165, 0.13), n);
    // Dithered moss edge: cells flip to moss progressively as G rises.
    float  mossMask = step(n * 0.85 + 0.1, lv.g);
    float3 mossCol = mix(float3(0.10, 0.30, 0.14), float3(0.15, 0.42, 0.18), hash21(cell + 9.1));
    float3 base = mix(dirt, mossCol, mossMask);

    float3 lit = base * sceneLight(in.worldPos, float3(0, 1, 0), u, lights);

    // Linger is emissive: the wizard's light history glows softly — and mosslight
    // is nocturnal, so it burns brightest in the dark.
    float nocturnal = 0.35 + 0.65 * u.sunDir.w;
    float pulse = 0.55 + 0.08 * sin(u.cameraPosTime.w * 3.0 + in.worldPos.x + in.worldPos.z);
    float3 glow = float3(0.35, 0.9, 0.6) * lv.r * pulse * nocturnal;
    glow += float3(0.05, 0.22, 0.10) * lv.g * mossMask * 0.5 * nocturnal;

    return float4(applyFog(lit + glow, in.worldPos, u.cameraPosTime.xyz, u.fogColor.rgb), 1);
}

// ---------------------------------------------------------------------------
// Props (instanced cubes: monoliths, slabs, lantern post)
// ---------------------------------------------------------------------------

struct PropVertexIn {
    float3 position;
    float3 normal;
};

struct PropInstance {
    float4x4 model;
    float4   color;
};

struct PropOut {
    float4 position [[position]];
    float3 worldPos;
    float3 normal;
    float4 color;
};

vertex PropOut propVertex(uint vid [[vertex_id]],
                          uint iid [[instance_id]],
                          constant PropVertexIn* verts     [[buffer(0)]],
                          constant Uniforms& u             [[buffer(1)]],
                          constant PropInstance* instances [[buffer(2)]])
{
    PropInstance inst = instances[iid];
    float4 world = inst.model * float4(verts[vid].position, 1);
    PropOut out;
    out.position = u.viewProj * world;
    out.worldPos = world.xyz;
    out.normal = normalize((inst.model * float4(verts[vid].normal, 0)).xyz);
    out.color = inst.color;
    return out;
}

fragment float4 propFragment(PropOut in [[stage_in]],
                             constant Uniforms& u    [[buffer(0)]],
                             constant float4* lights [[buffer(1)]],
                             texture2d<float> linger [[texture(0)]])
{
    constexpr sampler smp(address::clamp_to_edge, filter::linear);
    float3 base = in.color.rgb;
    // Low stones wear mossy caps; tall tops (tower segments, roofs) stay bare so
    // an unlit dark cap doesn't make them read as hollow boxes.
    if (in.normal.y > 0.5 && in.worldPos.y < 1.2) {
        base = mix(base, float3(0.14, 0.36, 0.17), 0.4);
    }

    // Where ground moss has bloomed, it creeps up nearby prop bases.
    float2 cell = floor(in.worldPos.xz * 8.0) / 8.0;
    float2 uv = (cell + 0.0625 + kWorldHalf) / (kWorldHalf * 2.0);
    float4 lv = linger.sample(smp, uv);
    float creep = step(hash21(cell + 4.2) * 0.85 + 0.1, lv.g) * saturate(1.0 - in.worldPos.y / 0.55);
    base = mix(base, float3(0.13, 0.35, 0.16), creep * 0.85);

    float3 lit = base * sceneLight(in.worldPos, in.normal, u, lights);
    // Nearby linger casts a faint glow onto prop bases (strongest at night).
    float nocturnal = 0.35 + 0.65 * u.sunDir.w;
    lit += float3(0.35, 0.9, 0.6) * lv.r * saturate(1.0 - in.worldPos.y / 0.5) * 0.35 * nocturnal;
    return float4(applyFog(lit, in.worldPos, u.cameraPosTime.xyz, u.fogColor.rgb), 1);
}

// ---------------------------------------------------------------------------
// Billboard sprites (pixel wizard = cutout, glows = additive)
// ---------------------------------------------------------------------------

struct SpriteInstance {
    float4 center; // xyz = world center, w = uv flip (+1 / -1)
    float4 size;   // xy = world size
    float4 color;  // rgb tint, a = glow strength
};

struct SpriteOut {
    float4 position [[position]];
    float2 uv;      // 0..1 texture coords (textured)
    float2 local;   // -1..1 quad coords (glow falloff)
    float4 color;
};

constant float2 kSpriteCorners[4] = { float2(-0.5, -0.5), float2(0.5, -0.5),
                                      float2(-0.5, 0.5),  float2(0.5, 0.5) };

vertex SpriteOut spriteVertex(uint vid [[vertex_id]],
                              uint iid [[instance_id]],
                              constant SpriteInstance* instances [[buffer(0)]],
                              constant Uniforms& u               [[buffer(1)]])
{
    SpriteInstance inst = instances[iid];
    float2 c = kSpriteCorners[vid];

    float3 right = normalize(float3(u.cameraRight.x, 0, u.cameraRight.z));
    float3 world = inst.center.xyz
                 + right * (c.x * inst.size.x)
                 + float3(0, 1, 0) * (c.y * inst.size.y);

    SpriteOut out;
    out.position = u.viewProj * float4(world, 1);
    float uFlip = inst.center.w;
    float uCoord = c.x + 0.5;
    out.uv = float2(uFlip > 0.0 ? uCoord : 1.0 - uCoord, 0.5 - c.y);
    out.local = c * 2.0;
    out.color = inst.color;
    return out;
}

fragment float4 spriteCutoutFragment(SpriteOut in [[stage_in]],
                                     texture2d<float> tex [[texture(0)]])
{
    constexpr sampler smp(address::clamp_to_edge, filter::nearest);
    float4 c = tex.sample(smp, in.uv);
    if (c.a < 0.5) discard_fragment();
    return float4(c.rgb * in.color.rgb, 1);
}

fragment float4 spriteGlowFragment(SpriteOut in [[stage_in]])
{
    float d = length(in.local);
    float a = pow(saturate(1.0 - d), 2.2);
    return float4(in.color.rgb * a * in.color.a, a);
}
