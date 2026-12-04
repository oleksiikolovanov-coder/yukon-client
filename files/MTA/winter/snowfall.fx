// =============================================================================
// YukonRP Realistic Multi-Layer 3D Falling Snow (DirectX 9 / SM 3.0)
// Real organic soft snow clumps/flakes (NO cartoon 6-point star art!):
// - 2,200 3D snowflakes across 3 depth/size layers in 1 single draw call.
// - Irregular fluffy organic snow silhouette + optical bokeh defocus when close
//   to the camera + gusting wind & turbulent flutter + hardware Z-test.
// =============================================================================

float4x4 gWorldViewProjection : WORLDVIEWPROJECTION;
float3   gCameraPosition      : CAMERAPOSITION;
float3   gCamRight            = float3(1.0, 0.0, 0.0);
float3   gCamUp               = float3(0.0, 0.0, 1.0);
float    gTime                = 0.0;

float    gBoxSize           = 28.0;
float    gBoxHeight         = 18.0;
float    gFallSpeed         = 2.15;
float    gFallSpeedVariance = 0.85;
float    gSizeMin           = 0.028;
float    gSizeMax           = 0.085;
float    gSwayAmplitude     = 0.55;
float    gSwaySpeed         = 1.45;
float2   gWind              = float2(1.05, 0.55);
float3   gFlakeColor        = float3(0.92, 0.95, 0.99);
float    gOpacity           = 0.90;

struct VSInput
{
    float3 Position : POSITION0;
    float4 Diffuse  : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput
{
    float4 Position  : POSITION0;
    float2 Corner    : TEXCOORD0;
    float3 FlakeInfo : TEXCOORD1; // x = fade, y = seedAngle, z = nearBokeh
};

float Hash11(float n)
{
    return frac(sin(n * 78.233) * 43758.5453123);
}

float ModPos(float x, float y)
{
    return x - y * floor(x / y);
}

PSInput VS_Snowfall(VSInput IN)
{
    PSInput OUT;

    float id = IN.Position.x;
    float r1 = Hash11(id * 1.17);
    float r2 = Hash11(id * 2.31 + 11.0);
    float r3 = Hash11(id * 3.71 + 23.0);
    float r4 = Hash11(id * 5.13 + 41.0);
    float r5 = Hash11(id * 7.19 + 67.0);

    float gust = 1.0 + 0.28 * sin(gTime * 0.35 + r5 * 2.0);
    float fallSpeed = gFallSpeed + (r3 - 0.5) * 2.0 * gFallSpeedVariance;

    float3 p;
    p.x = r1 * gBoxSize   + gWind.x * gust * gTime;
    p.y = r2 * gBoxSize   + gWind.y * gust * gTime;
    p.z = r4 * gBoxHeight - fallSpeed * gTime;

    p.x = ModPos(p.x - gCameraPosition.x + gBoxSize * 0.5,   gBoxSize)   + gCameraPosition.x - gBoxSize * 0.5;
    p.y = ModPos(p.y - gCameraPosition.y + gBoxSize * 0.5,   gBoxSize)   + gCameraPosition.y - gBoxSize * 0.5;
    p.z = ModPos(p.z - gCameraPosition.z + gBoxHeight * 0.5, gBoxHeight) + gCameraPosition.z - gBoxHeight * 0.5;

    float swayPhase = gTime * gSwaySpeed * (0.7 + 0.6 * r5) + r1 * 6.2831853;
    p.x += sin(swayPhase) * gSwayAmplitude;
    p.y += cos(swayPhase * 0.83 + r2 * 3.14) * gSwayAmplitude * 0.65;

    float2 corner   = IN.Position.yz;
    float  size     = lerp(gSizeMin, gSizeMax, r3 * r3);
    float3 worldPos = p + (gCamRight * corner.x + gCamUp * corner.y) * size;

    float distToCam = length(p - gCameraPosition);
    float nearFade  = smoothstep(0.60, 1.90, distToCam);
    float farFade   = 1.0 - smoothstep(gBoxSize * 0.34, gBoxSize * 0.49, distToCam);
    float nearBokeh = 1.0 - smoothstep(1.6, 5.5, distToCam);
    float spin      = gTime * (0.8 + 1.4 * (r5 - 0.5)) + r4 * 6.2831853;

    OUT.Position  = mul(float4(worldPos, 1.0), gWorldViewProjection);
    OUT.Corner    = corner;
    OUT.FlakeInfo = float3(nearFade * farFade * (0.62 + 0.38 * r3), spin, nearBokeh);
    return OUT;
}

float4 PS_Snowfall(PSInput IN) : COLOR0
{
    float d = length(IN.Corner);
    clip(1.0 - d);

    // Organic irregular fluffy snow clump (asymmetric soft lobes, NOT a vector star)
    float ang   = atan2(IN.Corner.y, IN.Corner.x) + IN.FlakeInfo.y;
    float clump = 0.86 + 0.14 * sin(ang * 2.0 + 0.7) * cos(ang * 3.0 - 1.1);
    float rd    = d / clump;
    float puff  = smoothstep(1.0, 0.15, rd);
    puff        = puff * puff * (1.25 - 0.25 * rd);
    float bokeh = smoothstep(1.0, 0.0, d) * (0.70 + 0.30 * (1.0 - d * d));

    float shape = lerp(puff, bokeh, IN.FlakeInfo.z * 0.75);
    float alpha = saturate(shape) * gOpacity * IN.FlakeInfo.x;
    clip(alpha - 0.02);

    return float4(gFlakeColor, alpha);
}

technique Snowfall3D
{
    pass P0
    {
        ZEnable          = true;
        ZWriteEnable     = false;
        AlphaBlendEnable = true;
        SrcBlend         = SrcAlpha;
        DestBlend        = InvSrcAlpha;
        CullMode         = None;
        VertexShader     = compile vs_3_0 VS_Snowfall();
        PixelShader      = compile ps_3_0 PS_Snowfall();
    }
}
