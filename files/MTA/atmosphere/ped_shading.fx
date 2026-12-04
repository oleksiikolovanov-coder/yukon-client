// ============================================================================
// YukonRP :: Light Volumetric Character / Ped Skin Shading (WITH & WITHOUT ENB)
//
// Why this stays bright and natural while adding soft 3D volume:
// - Custom vertex shaders override D3D9 fixed-function ped lighting, which can
//   leave IN.Diffuse dark; clamping a daytime floor preserves natural brightness.
// - Front-facing normal correction ensures normals always face outward.
// - Soft Half-Lambert sun wrap + gentle cool shadow (0.80..1.12) + subtle
//   Fresnel rim-light gives clean 3D depth without darkening the character.
// ============================================================================

float4x4 gWorld               : WORLD;
float4x4 gWorldViewProjection : WORLDVIEWPROJECTION;
float3   gCameraPosition      : CAMERAPOSITION;

texture gTexture0 < string textureState = "0,Texture"; >;

float3 gSunDir      = float3(0.3, 0.8, 0.5);
float3 gSunTint     = float3(1.06, 1.02, 0.96);
float3 gShadowTint  = float3(0.84, 0.89, 0.98);
float3 gRimTint     = float3(0.98, 0.99, 1.00);
float  gIntensity   = 1.0; // 1.0 without ENB, 0.55 with ENB
float  gDayFactor   = 1.0;

sampler2D Sampler0 = sampler_state
{
    Texture = <gTexture0>;
    MinFilter = ANISOTROPIC;
    MagFilter = LINEAR;
    MipFilter = LINEAR;
    MaxAnisotropy = 4;
};

struct VSInput
{
    float3 Position : POSITION0;
    float3 Normal   : NORMAL0;
    float4 Diffuse  : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput
{
    float4 Position    : POSITION0;
    float4 Diffuse     : COLOR0;
    float2 TexCoord    : TEXCOORD0;
    float3 WorldPos    : TEXCOORD1;
    float3 WorldNormal : TEXCOORD2;
    float3 ViewDir     : TEXCOORD3;
};

PSInput VS_Ped(VSInput IN)
{
    PSInput OUT;
    float4 worldPos = mul(float4(IN.Position, 1.0), gWorld);
    OUT.Position    = mul(float4(IN.Position, 1.0), gWorldViewProjection);
    OUT.Diffuse     = IN.Diffuse;
    OUT.TexCoord    = IN.TexCoord;
    OUT.WorldPos    = worldPos.xyz;
    OUT.WorldNormal = mul(IN.Normal, (float3x3)gWorld);
    OUT.ViewDir     = normalize(gCameraPosition - worldPos.xyz);
    return OUT;
}

float4 PS_Ped(PSInput IN) : COLOR0
{
    float4 texColor = tex2D(Sampler0, IN.TexCoord);
    float3 V = normalize(IN.ViewDir);

    // Use vertex normal if valid, else geometric normal; always orient toward camera
    float3 geoN = cross(ddx(IN.WorldPos), ddy(IN.WorldPos));
    float3 N;
    if (dot(IN.WorldNormal, IN.WorldNormal) > 0.01)
        N = normalize(IN.WorldNormal);
    else if (dot(geoN, geoN) > 1e-10)
        N = normalize(geoN);
    else
        N = float3(0.0, 0.0, 1.0);

    if (dot(N, V) < 0.0)
        N = -N;

    // 1. Soft Half-Lambert wrapped sun lighting (gentle 3D sculpting on face, arms & clothes)
    float NdotL = dot(N, gSunDir);
    float wrapLight = pow(saturate(NdotL * 0.5 + 0.5), 1.25);

    // 2. Soft hemisphere ambient (top catches skylight, chin/undersides get light shadow)
    float hemi = saturate(N.z * 0.5 + 0.5);
    float shadowMask = saturate(wrapLight * 0.72 + hemi * 0.28);

    // Keep overall brightness airy and clean: light shadow ~0.78, sunlit side ~1.12
    float3 shadowCol = lerp(float3(0.84, 0.88, 0.95), gShadowTint, 0.65) * 0.80;
    float3 litCol    = lerp(float3(1.04, 1.02, 0.99), gSunTint, 0.65) * 1.12;
    float3 volumeMod = lerp(shadowCol, litCol, shadowMask);

    // 3. Subtle Fresnel rim-light along shoulders/silhouette
    float fresnel = pow(1.0 - saturate(dot(N, V)), 3.0);
    float rimStrength = fresnel * (0.30 + 0.70 * wrapLight) * (0.14 * gIntensity) * (0.35 + 0.65 * gDayFactor);

    // Prevent custom VS from dropping ped brightness below natural daytime/night ambient
    float minAmbient = lerp(0.45, 0.86, gDayFactor);
    float3 baseLight = max(IN.Diffuse.rgb, float3(minAmbient, minAmbient, minAmbient));
    float3 baseColor = texColor.rgb * baseLight;

    float3 shaded = baseColor * lerp(float3(1.0, 1.0, 1.0), volumeMod, gIntensity);
    shaded += texColor.rgb * gRimTint * rimStrength;

    return float4(saturate(shaded), texColor.a * IN.Diffuse.a);
}

technique YukonPedShading
{
    pass P0
    {
        VertexShader = compile vs_3_0 VS_Ped();
        PixelShader  = compile ps_3_0 PS_Ped();
    }
}
