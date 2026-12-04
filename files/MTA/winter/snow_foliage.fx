// =============================================================================
// YukonRP Permanent Winter Foliage Shader (DirectX 9 / SM 2.0)
// Includes full VertexShader + PixelShader (matching ped_shading.fx) so MTA/D3D9
// reliably frosts 100% of GTA:SA & VCS palms, trees & bushes loaded from
// untouched Bin\models\gta3.img (100% MTA AC clean & ENB compatible!).
// =============================================================================

float4x4 gWorldViewProjection : WORLDVIEWPROJECTION;

texture gTexture0 < string textureState = "0,Texture"; >;

sampler2D MainSampler = sampler_state
{
    Texture   = <gTexture0>;
    MinFilter = LINEAR;
    MagFilter = LINEAR;
    MipFilter = LINEAR;
};

struct VSInput
{
    float3 Position : POSITION0;
    float4 Diffuse  : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput
{
    float4 Position : POSITION0;
    float4 Diffuse  : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

PSInput VS_WinterFoliage(VSInput IN)
{
    PSInput OUT;
    OUT.Position = mul(float4(IN.Position, 1.0), gWorldViewProjection);
    OUT.Diffuse  = IN.Diffuse;
    OUT.TexCoord = IN.TexCoord;
    return OUT;
}

float4 PS_WinterFoliage(PSInput IN) : COLOR0
{
    float4 tex = tex2D(MainSampler, IN.TexCoord);
    clip(tex.a - 0.12);

    float luma = dot(tex.rgb, float3(0.299, 0.587, 0.114));
    // Half-snow / half-green look: crisp snow resting on top ~50% of fronds & sunlit leaf tips,
    // while the lower/shaded half preserves natural winter green so palms & trees aren't solid white!
    float topMask = smoothstep(0.72, 0.14, frac(IN.TexCoord.y));
    float isLeaf  = saturate((tex.g - tex.b * 0.85) * 3.5 + 0.30);
    float frost   = saturate(topMask * 0.68 + luma * 0.38 - 0.14) * lerp(0.40, 1.0, isLeaf);
    float3 snowCol = float3(0.70, 0.75, 0.82);

    float3 rgb = lerp(tex.rgb, snowCol, frost * 0.82);
    float3 lit = rgb * max(IN.Diffuse.rgb, float3(0.32, 0.35, 0.42)) * 1.12;

    // Anti-whiteout shoulder above 0.76 so ENB noon never blows out palm fronds to flat white
    float3 over = max(lit - 0.76, 0.0);
    lit = min(lit, 0.76) + over / (1.0 + over * 2.2);

    return float4(lit, tex.a * IN.Diffuse.a);
}

technique WinterFoliage
{
    pass P0
    {
        VertexShader = compile vs_2_0 VS_WinterFoliage();
        PixelShader  = compile ps_2_0 PS_WinterFoliage();
    }
}
