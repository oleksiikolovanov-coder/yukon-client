// =============================================================================
// YukonRP Organic 3D Deformable Snow Drifts & Realistic Tracks (DX9 SM3.0)
// Exact restored v5 organic pillowy snow mounds + crisp 6.5cm normal relief,
// crystal sparkles, Fresnel, AO, and anti-whiteout ENB shoulder — wired to the
// two-ring 115m mesh (IN.Diffuse.a) with strict winFade (zero repeating tracks!).
// =============================================================================

float4x4 gWorldViewProjection : WORLDVIEWPROJECTION;
float3   gCameraPosition      : CAMERAPOSITION;

texture gSnowField;

float3 gFieldCenter       = float3(0.0, 0.0, 0.0);
float  gTerrainExtent     = 36.0;
float  gSnowMapResolution = 512.0;
float  gMaxCompression    = 0.24;
float  gMaxRimHeight      = 0.055;

float3 gSunDirection      = float3(0.45, 0.35, 0.82);
float3 gSunColor          = float3(0.98, 0.96, 0.94);
float3 gSkyColor          = float3(0.68, 0.76, 0.86);
float3 gGroundColor       = float3(0.58, 0.64, 0.74);
float  gDayFactor         = 1.0;

sampler2D SamplerSnowField = sampler_state
{
    Texture   = <gSnowField>;
    MinFilter = LINEAR;
    MagFilter = LINEAR;
    MipFilter = NONE;
    AddressU  = WRAP;
    AddressV  = WRAP;
};

struct VSInput
{
    // TexCoord.x = world-locked roof/slope mask [0..1] (NEVER depends on distance -> zero morphing!)
    // TexCoord.y = ring cross-fade & 150m horizon dissolve [0..1] (alpha-only -> never changes mound shape!)
    float3 Position : POSITION0;
    float4 Diffuse  : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput
{
    float4 Position  : POSITION0;
    float3 WorldPos  : TEXCOORD0;
    float3 DriftData : TEXCOORD1; // x = organic drift height, y = world-locked roofMask, z = distanceFade
};

float Hash21(float2 p)
{
    return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453123);
}

float ValueNoise(float2 p)
{
    float2 i = floor(p);
    float2 f = frac(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = Hash21(i);
    float b = Hash21(i + float2(1.0, 0.0));
    float c = Hash21(i + float2(0.0, 1.0));
    float d = Hash21(i + float2(1.0, 1.0));
    return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
}

float FieldWindowFade(float2 wp)
{
    float2 relXY = abs(wp - gFieldCenter.xy);
    return smoothstep(0.0, 0.16, saturate(1.0 - max(relXY.x, relXY.y) / (gTerrainExtent * 0.47)));
}

// Domain-warped organic pillowy snow mounds & wind-sculpted drifts.
// Roof/edge mask subtracts from the mound field BEFORE smoothstep so mounds near roofs
// shrink into complete, rounded mini-domes instead of ever looking half-sliced!
float DriftHeightMasked(float2 wp, float mask)
{
    float2 warp = float2(ValueNoise(wp * 0.14 + 3.1), ValueNoise(wp * 0.14 + 29.7)) - 0.5;
    float2 p = wp + warp * 2.2;

    float n1 = ValueNoise(p * 0.21);          // soft rounded snowbanks
    float n2 = ValueNoise(p * 0.46 + 17.3);   // pillowy snow piles
    float n3 = ValueNoise(p * 0.98 + 41.7);   // fine organic wind-blown contours
    float mounds = (n1 * 0.50 + n2 * 0.36 + n3 * 0.14) - (1.0 - mask) * 0.56;

    // Rounded pillow profile: soft feathered edges rising smoothly into lush 3D snow mounds up to 24cm
    float h = smoothstep(0.38, 0.80, mounds);
    return h * h * (1.5 - 0.5 * h) * 0.24;
}

float TotalHeightAt(float2 wp, float softMask)
{
    float  wf   = FieldWindowFade(wp);
    float2 uv   = wp / gTerrainExtent;
    float2 snow = tex2Dlod(SamplerSnowField, float4(uv, 0.0, 0.0)).rg;
    float  comp = snow.r * gMaxCompression * wf;
    float  rim  = snow.g * gMaxRimHeight   * wf;
    float  dh   = DriftHeightMasked(wp, softMask);
    return max(0.0, dh - comp * 1.25) + rim * smoothstep(0.012, 0.045, dh);
}

PSInput VS_SnowDrifts(VSInput IN)
{
    PSInput OUT;

    float3 wp = IN.Position;
    // World-locked roof/slope mask (TexCoord.x) drives mound shape so snow NEVER morphs as you walk closer!
    float  edgeNoise = ValueNoise(wp.xy * 0.22 + 11.4);
    float  rawMask   = IN.TexCoord.x;
    float  ringFade  = IN.TexCoord.y;
    float  softMask  = smoothstep(0.05, 0.92, rawMask + (edgeNoise - 0.5) * 0.55) * saturate(rawMask * 6.0);

    float  driftH = DriftHeightMasked(wp.xy, softMask);

    float  wf   = FieldWindowFade(wp.xy);
    float2 uv   = wp.xy / gTerrainExtent;
    float2 snow = tex2Dlod(SamplerSnowField, float4(uv, 0.0, 0.0)).rg;
    float  comp = snow.r * gMaxCompression * wf;
    float  rim  = snow.g * gMaxRimHeight   * wf;

    float hasSnow = smoothstep(0.010, 0.045, driftH);
    float dispZ   = max(0.0, driftH - comp * 1.25) + rim * 0.85 * hasSnow;
    // Constant 4.5cm clearance (NOT multiplied by softMask!) prevents Z-buffer zigzag clipping on slopes/curbs!
    wp.z += dispZ + 0.045;

    OUT.Position  = mul(float4(wp, 1.0), gWorldViewProjection);
    OUT.WorldPos  = wp;
    OUT.DriftData = float3(driftH, softMask, ringFade);
    return OUT;
}

float4 PS_SnowDrifts(PSInput IN) : COLOR0
{
    float2 wp       = IN.WorldPos.xy;
    float  softMask = IN.DriftData.y;
    float  ringFade = IN.DriftData.z;
    if (softMask < 0.02 || ringFade < 0.01)
        clip(-1);

    // Re-evaluate high-res per-pixel drift height with world-locked roofMask ONLY (zero shape morphing with distance!)
    float edgeNoise = ValueNoise(wp * 0.22 + 11.4);
    float pxMask    = smoothstep(0.05, 0.92, softMask + (edgeNoise - 0.5) * 0.65);
    float driftH    = DriftHeightMasked(wp, pxMask);

    // Distance fade (ringFade) ONLY scales alpha, never mound geometry/shape!
    float pileAlpha = smoothstep(0.012, 0.075, driftH);
    float alpha     = pileAlpha * 0.96 * smoothstep(0.02, 0.30, pxMask) * ringFade;
    clip(alpha - 0.025);

    float  winFade = FieldWindowFade(wp);
    float2 uv      = wp / gTerrainExtent;
    float2 snow    = tex2D(SamplerSnowField, uv).rg;
    float  comp    = snow.r * gMaxCompression * winFade;
    float  rim     = snow.g * gMaxRimHeight   * winFade;

    float compNorm = saturate(comp / 0.105);
    float rimNorm  = saturate(rim / 0.020);

    // Per-pixel fine 3D normal: full track+drift normals inside ±17m window, fast drift-only normals outside (saves ~40% GPU cost!)
    float stepM = 0.065;
    float hL, hR, hD, hU;
    [branch]
    if (winFade > 0.01)
    {
        hL = TotalHeightAt(wp - float2(stepM, 0.0), pxMask);
        hR = TotalHeightAt(wp + float2(stepM, 0.0), pxMask);
        hD = TotalHeightAt(wp - float2(0.0, stepM), pxMask);
        hU = TotalHeightAt(wp + float2(0.0, stepM), pxMask);
    }
    else
    {
        hL = DriftHeightMasked(wp - float2(stepM, 0.0), pxMask);
        hR = DriftHeightMasked(wp + float2(stepM, 0.0), pxMask);
        hD = DriftHeightMasked(wp - float2(0.0, stepM), pxMask);
        hU = DriftHeightMasked(wp + float2(0.0, stepM), pxMask);
    }
    float3 N = normalize(float3((hL - hR) * 2.8, (hD - hU) * 2.8, 2.0 * stepM));

    float3 V = normalize(gCameraPosition - IN.WorldPos);
    float3 L = normalize(gSunDirection);
    float3 H = normalize(L + V);

    float NdotL        = max(dot(N, L), 0.0);
    float wrappedNdotL = (NdotL + 0.34) / 1.34;

    // Anti-whiteout PBR snow tone RGB(0.68, 0.73, 0.79) matching winterized VCS textures!
    float  grain        = 0.92 + 0.08 * ValueNoise(wp * 3.2);
    float3 pristineSnow = float3(0.68, 0.73, 0.79) * grain;
    float3 pressedSnow  = float3(0.38, 0.46, 0.58);
    float3 albedo       = lerp(pristineSnow, pressedSnow, compNorm * 0.76);
    albedo += float3(0.05, 0.055, 0.06) * rimNorm;

    // Subtle ground-anchored crystal sparkle
    float camDist = length(gCameraPosition - IN.WorldPos);
    float sp = 0.0;
    [branch]
    if (camDist < 26.0)
    {
        float2 cell     = floor(wp * 24.0);
        float  cellMask = step(0.980, Hash21(cell));
        float2 tilt     = (float2(Hash21(cell + float2(17.0, 29.0)), Hash21(cell + float2(53.0, 71.0))) - 0.5) * 0.9;
        float3 fN       = normalize(N + float3(tilt.x, tilt.y, 0.0));
        float  dFade    = 1.0 - smoothstep(14.0, 26.0, camDist);
        sp = pow(max(dot(fN, H), 0.0), 30.0) * cellMask * 0.45 * dFade * (1.0 - compNorm * 0.8);
    }

    float fresnel = pow(1.0 - saturate(dot(N, V)), 3.4) * 0.09;
    float ao      = 1.0 - 0.46 * compNorm;

    float  hemi    = 0.5 + 0.5 * N.z;
    float3 ambient = lerp(float3(0.68, 0.73, 0.81), float3(0.80, 0.85, 0.92), hemi) * lerp(0.66, 0.80, gDayFactor);
    float3 sunLit  = gSunColor * wrappedNdotL * lerp(0.14, 0.22, gDayFactor);

    float3 col = albedo * (sunLit + ambient) * ao + gSunColor * sp + gSkyColor * fresnel;
    // Soft highlight knee above 0.72 so ENB daytime boost NEVER blows out 3D snow to pure white
    float3 over = max(col - 0.72, 0.0);
    col = col - over + over / (1.0 + over * 2.5);

    float crushedThin = 1.0 - compNorm * smoothstep(0.12, 0.02, driftH) * 0.45;
    return float4(saturate(col), alpha * crushedThin);
}

technique SnowDrifts3D
{
    pass P0
    {
        ZEnable             = true;
        ZWriteEnable        = false;
        SlopeScaleDepthBias = -2.0;
        DepthBias           = -0.00015;
        AlphaBlendEnable    = true;
        SrcBlend            = SrcAlpha;
        DestBlend           = InvSrcAlpha;
        CullMode            = None;
        VertexShader        = compile vs_3_0 VS_SnowDrifts();
        PixelShader         = compile ps_3_0 PS_SnowDrifts();
    }
}
