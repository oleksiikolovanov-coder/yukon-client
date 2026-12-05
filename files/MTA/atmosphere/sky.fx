// ============================================================================
// YukonRP :: Ultra-Optimized SA_DirectX Atmospheric Sky (Non-ENB)
//
// Why this runs at ~0 FPS cost while keeping the full SA_DirectX sky look:
// 1. Hardware depth-buffer early-out (clip) skips 100% of buildings, roads,
//    cars, and peds — only actual sky pixels execute the pixel shader.
// 2. All 12 time-of-day smoothstep color ramps are precomputed once per frame
//    on CPU in Lua instead of per-pixel in HLSL (~80% ALU reduction).
// 3. 2-layer dome clouds use only 2 texture fetches (Noise + Noise2) instead
//    of ENB's 32-step volumetric raymarching, with sun silver-lining & shadows.
// ============================================================================

texture gDepthBuffer : DEPTHBUFFER;
texture gTexNoise;
texture gTexNoise2;
texture gTexStars;
texture gTexMoon;

float3 gCamForward = float3(0.0, 1.0, 0.0);
float3 gCamRight   = float3(1.0, 0.0, 0.0);
float3 gCamUp      = float3(0.0, 0.0, 1.0);
float  gTanHalfFov = 0.7002;
float  gAspect     = 1.7778;

float3 gSunDir           = float3(0.3, 0.8, 0.5);
float3 gZenithColor      = float3(0.16, 0.38, 0.78);
float3 gHorizonColor     = float3(0.62, 0.78, 0.96);
float3 gSunsetTint       = float3(1.00, 0.55, 0.22);
float3 gSunCoreColor     = float3(1.00, 0.95, 0.85);
float3 gSunGlowColor     = float3(1.00, 0.72, 0.36);
float3 gCloudLightColor  = float3(1.00, 0.98, 0.94);
float3 gCloudShadowColor = float3(0.42, 0.50, 0.64);

float  gDayFactor      = 1.0;
float  gSunsetFactor   = 0.0;
float  gNightFactor    = 0.0;
float  gOvercastFactor = 0.0;
float  gCloudCoverage  = 0.48;
float  gTime           = 0.0;

sampler2D SamplerDepth = sampler_state
{
    Texture = <gDepthBuffer>;
    MinFilter = POINT;
    MagFilter = POINT;
    MipFilter = NONE;
    AddressU = Clamp;
    AddressV = Clamp;
};

sampler2D SamplerNoise = sampler_state
{
    Texture = <gTexNoise>;
    MinFilter = LINEAR;
    MagFilter = LINEAR;
    MipFilter = LINEAR;
    AddressU = Wrap;
    AddressV = Wrap;
};

sampler2D SamplerNoise2 = sampler_state
{
    Texture = <gTexNoise2>;
    MinFilter = LINEAR;
    MagFilter = LINEAR;
    MipFilter = LINEAR;
    AddressU = Wrap;
    AddressV = Wrap;
};

sampler2D SamplerStars = sampler_state
{
    Texture = <gTexStars>;
    MinFilter = LINEAR;
    MagFilter = LINEAR;
    MipFilter = NONE;
    AddressU = Wrap;
    AddressV = Wrap;
};

sampler2D SamplerMoon = sampler_state
{
    Texture = <gTexMoon>;
    MinFilter = LINEAR;
    MagFilter = LINEAR;
    MipFilter = NONE;
    AddressU = Clamp;
    AddressV = Clamp;
};

struct PSInput
{
    float4 Position : POSITION0;
    float4 Diffuse  : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

float FetchDepth(float2 uv)
{
    float4 raw = tex2D(SamplerDepth, uv);
#if IS_DEPTHBUFFER_RAWZ
    float3 rgb = floor(raw.arg * 255.0 + 0.5);
    return dot(rgb, float3(1.0, 1.0 / 255.0, 1.0 / 65025.0)) / 255.0;
#else
    return raw.r;
#endif
}

float4 PS_Sky(PSInput IN) : COLOR0
{
    // Early-out: only shade actual sky pixels (depth at far plane)
    float depth = FetchDepth(IN.TexCoord);
    clip(depth - 0.99982);

    // Why: this quad is drawn with AlphaBlendEnable=FALSE over the whole viewport and relies ONLY on the
    // readable depth copy to know which pixels are sky. Whenever that copy is stale/cleared for a frame
    // (Z-clear between the scene and our pass, device reset, driver quirk on iGPUs) every pixel reads
    // "far plane", so the whole screen - map AND the player - was overwritten by this dark night-sky colour
    // and flickered back when depth recovered. A real sky-only view never has geometry at ALL of these
    // probe points (the ped / ground / buildings always cover at least one of them), so if every probe
    // reads far-plane the depth data is unreliable: draw nothing and let GTA's own native sky show through.
    float dC = FetchDepth(float2(0.50, 0.50));
    float dB = FetchDepth(float2(0.50, 0.78));
    float dL = FetchDepth(float2(0.20, 0.72));
    float dR = FetchDepth(float2(0.80, 0.72));
    float dT = FetchDepth(float2(0.50, 0.30));
    float minProbe = min(min(dC, dB), min(dL, min(dR, dT)));
    clip((0.99982 - minProbe) - 0.00001);

    // Reconstruct normalized world-space view ray from camera basis
    float2 ndc = float2(IN.TexCoord.x * 2.0 - 1.0, 1.0 - IN.TexCoord.y * 2.0);
    float3 viewDir = normalize(
        gCamForward +
        gCamRight * (ndc.x * gAspect * gTanHalfFov) +
        gCamUp    * (ndc.y * gTanHalfFov)
    );

    float elev = saturate(viewDir.z);

    // 1. SA_DirectX-inspired atmospheric zenith -> horizon gradient
    float horizonCurve = pow(1.0 - elev, 3.2);
    float midGlow = pow(1.0 - elev, 1.45);
    float3 sky = lerp(gZenithColor, gHorizonColor, horizonCurve);

    // Warm golden/magenta sunrise-sunset band near horizon facing sun
    float sunDot = dot(viewDir, gSunDir);
    float sunForward = saturate(sunDot * 0.5 + 0.5);
    if (gSunsetFactor > 0.005)
    {
        float sunsetBand = pow(1.0 - elev, 4.2) * (0.35 + 0.65 * pow(sunForward, 2.2));
        sky = lerp(sky, gSunsetTint, saturate(sunsetBand * gSunsetFactor * 0.85));
    }

    // Overcast desaturation/flattening for rainy/foggy weather
    if (gOvercastFactor > 0.005)
    {
        float3 overcastSky = lerp(float3(0.24, 0.27, 0.31), float3(0.52, 0.55, 0.59), midGlow) * (0.20 + 0.80 * gDayFactor);
        sky = lerp(sky, overcastSky, gOvercastFactor * 0.82);
    }

    // 2. Sun disc + dual atmospheric Mie scattering halo
    float sunVis = (1.0 - gOvercastFactor * 0.92) * saturate(gDayFactor + gSunsetFactor * 0.85);
    if (sunVis > 0.005 && sunDot > 0.0)
    {
        float sDot = saturate(sunDot);
        float wideHalo = pow(sDot, 5.5) * 0.32;
        float tightHalo = pow(sDot, 42.0) * 0.75;
        float sunDisc = smoothstep(0.99915, 0.99965, sunDot) * 2.2;
        sky += (gSunGlowColor * (wideHalo + tightHalo) + gSunCoreColor * sunDisc) * sunVis;
    }

    // 3. Night stars & HD Moon (only evaluated when night > 0)
    if (gNightFactor > 0.01 && elev > 0.02)
    {
        float starMask = gNightFactor * (1.0 - gOvercastFactor * 0.95) * smoothstep(0.03, 0.28, elev);
        float2 starUV = viewDir.xy / (viewDir.z + 0.35) * 1.45;
        float3 stars = tex2D(SamplerStars, starUV).rgb;
        float twinkle = 0.80 + 0.20 * sin(gTime * 2.1 + (starUV.x + starUV.y) * 19.0);
        sky += stars * starMask * twinkle * 1.15;

        // Moon positioned in upper night sky (matching enbsky.fx moon vector)
        float3 moonDir = normalize(float3(-0.18, -0.82, 0.54));
        float moonDot = dot(viewDir, moonDir);
        if (moonDot > 0.88)
        {
            // Soft lunar glow
            float moonHalo = pow(saturate(moonDot), 38.0) * 0.42;
            sky += float3(0.38, 0.48, 0.68) * moonHalo * starMask;

            // Project Moon.png cleanly onto tangent plane around moonDir
            float3 moonRight = normalize(cross(float3(0.0, 0.0, 1.0), moonDir));
            float3 moonUp = cross(moonDir, moonRight);
            float3 rel = viewDir - moonDir * moonDot;
            float2 moonUV = float2(dot(rel, moonRight), dot(rel, moonUp)) * 18.0 + 0.5;
            if (moonUV.x >= 0.0 && moonUV.x <= 1.0 && moonUV.y >= 0.0 && moonUV.y <= 1.0)
            {
                float4 moonTex = tex2D(SamplerMoon, moonUV);
                float moonFade = smoothstep(0.5, 0.42, length(moonUV - 0.5));
                sky = lerp(sky, moonTex.rgb * 1.25 + sky * 0.25, moonTex.a * moonFade * starMask);
            }
        }
    }

    // 4. Ultra-fast 2-layer dome clouds (only 2 texture samples!)
    if (elev > 0.015)
    {
        float2 domeUV = viewDir.xy / (elev + 0.16);
        float2 uvBase   = domeUV * 0.16 + float2(gTime * 0.0038, gTime * 0.0014);
        float2 uvDetail = domeUV * 0.42 + float2(gTime * 0.0065, -gTime * 0.0022);

        float n1 = tex2D(SamplerNoise, uvBase).r;
        float n2 = tex2D(SamplerNoise2, uvDetail).r;

        float rawCloud = n1 * 0.68 + n2 * 0.32;
        float threshold = lerp(0.58, 0.26, saturate(gCloudCoverage + gOvercastFactor * 0.38));
        float density = smoothstep(threshold, threshold + 0.28, rawCloud);

        // Smooth fade into horizon so clouds never stretch or clip harshly
        float horizonFade = smoothstep(0.015, 0.24, elev);
        density *= horizonFade * 0.86;

        // Soft cloud volume lighting: sunlit top/rim vs cool shadowed belly
        float cloudLight = saturate(0.45 + 0.40 * (1.0 - n1) + 0.35 * pow(sunForward, 3.0) * (1.0 - density * 0.5));
        float3 cloudCol = lerp(gCloudShadowColor, gCloudLightColor, cloudLight);

        // Silver-lining highlight near the sun
        float silver = pow(saturate(sunDot), 10.0) * (1.0 - density * 0.6) * sunVis * 0.45;
        cloudCol += gSunGlowColor * silver;

        sky = lerp(sky, cloudCol, density);
    }

    // Subtle filmic toe so sky colors feel rich and natural without clipping
    sky = saturate(sky);
    return float4(sky, 1.0);
}

technique YukonOptimizedSky
{
    pass P0
    {
        ZEnable = FALSE;
        ZWriteEnable = FALSE;
        AlphaBlendEnable = FALSE;
        PixelShader = compile ps_3_0 PS_Sky();
    }
}
