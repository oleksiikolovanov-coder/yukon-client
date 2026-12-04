// =============================================================================
// YukonRP Realistic Lens Snow Flakes (Real Organic Snow on Camera Lens)
// NO cartoon star art! Renders rare, soft, out-of-focus real snow clumps/specks
// landing near the outer screen edges, holding briefly as frosty snow, then
// softly melting into a faint translucent condensation/water lens droplet.
// =============================================================================

float4x4 gWorldViewProjection : WORLDVIEWPROJECTION;

float gAspect      = 1.7777;
float gDayFactor   = 1.0;
int   gActiveCount = 0;

float4 gFlakePos0  = float4(0, 0, 0, 0);
float4 gFlakePos1  = float4(0, 0, 0, 0);
float4 gFlakePos2  = float4(0, 0, 0, 0);
float4 gFlakePos3  = float4(0, 0, 0, 0);
float4 gFlakeMeta0 = float4(0, 0, 0, 0);
float4 gFlakeMeta1 = float4(0, 0, 0, 0);
float4 gFlakeMeta2 = float4(0, 0, 0, 0);
float4 gFlakeMeta3 = float4(0, 0, 0, 0);

struct VSInput
{
    float3 Position : POSITION0;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput
{
    float4 Position : POSITION0;
    float2 TexCoord : TEXCOORD0;
};

PSInput VS_LensSnow(VSInput IN)
{
    PSInput OUT;
    OUT.Position = mul(float4(IN.Position, 1.0), gWorldViewProjection);
    OUT.TexCoord = IN.TexCoord;
    return OUT;
}

// Evaluates a real soft, out-of-focus snow speck/clump on the lens (organic blobs, no vector star!)
float EvalLensSnow(float2 uv, float4 fp, float4 fm)
{
    if (fp.z <= 0.0001 || fm.w <= 0.001)
        return 0.0;

    float2 delta = uv - fp.xy;
    delta.x *= gAspect;
    float  r = length(delta) / fp.z;
    if (r >= 1.35)
        return 0.0;

    float ang  = atan2(delta.y, delta.x) + fm.x;
    float seed = fm.y * 12.0;
    float melt = fm.z;

    // Organic, slightly lumpy real snow clump silhouette (out-of-focus camera lens bokeh)
    float wobble = 0.84 + 0.12 * sin(ang * 2.0 + seed) + 0.08 * cos(ang * 3.0 - seed * 1.7) + 0.05 * sin(ang * 5.0 + seed * 0.6);
    float rn = r / wobble;

    // Soft grainy snow clump: dense frosty center + feathered blurry edge (like real snow stuck on glass)
    float snowBody  = smoothstep(1.08, 0.25, rn);
    float snowCore  = smoothstep(0.68, 0.0, rn) * 0.45;
    float frostEdge = smoothstep(0.95, 0.45, rn) * (0.85 + 0.15 * sin(delta.x * 180.0 + seed) * cos(delta.y * 180.0 - seed));
    float snowFlake = saturate((snowBody * 0.62 + snowCore) * frostEdge);

    // Melted state: soft translucent lens droplet with subtle bright rim refraction
    float dropBody = smoothstep(0.82, 0.25, r) * 0.24;
    float dropRim  = smoothstep(0.18, 0.0, abs(r - 0.62)) * 0.34;
    float droplet  = dropBody + dropRim;

    float shape = lerp(snowFlake, droplet, melt);
    return saturate(shape) * fm.w;
}

float4 PS_LensSnow(PSInput IN) : COLOR0
{
    [branch]
    if (gActiveCount <= 0)
        clip(-1);

    float accum = 0.0;
    accum += EvalLensSnow(IN.TexCoord, gFlakePos0, gFlakeMeta0);
    accum += EvalLensSnow(IN.TexCoord, gFlakePos1, gFlakeMeta1);
    accum += EvalLensSnow(IN.TexCoord, gFlakePos2, gFlakeMeta2);
    accum += EvalLensSnow(IN.TexCoord, gFlakePos3, gFlakeMeta3);

    float alpha = saturate(accum) * 0.46;
    clip(alpha - 0.01);

    float3 col = lerp(float3(0.74, 0.82, 0.92), float3(0.92, 0.95, 0.99), gDayFactor);
    return float4(col, alpha);
}

technique LensSnow
{
    pass P0
    {
        ZEnable          = false;
        ZWriteEnable     = false;
        AlphaBlendEnable = true;
        SrcBlend         = SrcAlpha;
        DestBlend        = InvSrcAlpha;
        CullMode         = None;
        VertexShader     = compile vs_3_0 VS_LensSnow();
        PixelShader      = compile ps_3_0 PS_LensSnow();
    }
}
