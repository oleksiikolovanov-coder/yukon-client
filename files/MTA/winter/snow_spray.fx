// Realistic snow spray kicked up behind moving vehicle tires in winter mode.
// Soft radial powder-snow puff with smooth alpha falloff and zero hard quad edges.

float4x4 gWorldViewProjection : WORLDVIEWPROJECTION;
float3   gSnowTint = float3(0.90, 0.94, 0.99);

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

PSInput VS_SnowSpray(VSInput IN)
{
    PSInput OUT;
    OUT.Position = mul(float4(IN.Position, 1.0), gWorldViewProjection);
    OUT.Diffuse  = IN.Diffuse;
    OUT.TexCoord = IN.TexCoord;
    return OUT;
}

float4 PS_SnowSpray(PSInput IN) : COLOR0
{
    float2 p = IN.TexCoord * 2.0 - 1.0;
    float r2 = dot(p, p);
    if (r2 >= 1.0)
        discard;

    // Soft organic powder-cloud falloff with subtle top-lit snow shading
    float soft = pow(1.0 - r2, 1.85);
    float shade = lerp(0.84, 1.05, saturate(0.5 - p.y * 0.5));
    float3 col = gSnowTint * shade;
    float alpha = soft * IN.Diffuse.a;
    return float4(col, alpha);
}

technique SnowSpray
{
    pass P0
    {
        ZEnable          = true;
        ZWriteEnable     = false;
        CullMode         = None;
        AlphaBlendEnable = true;
        SrcBlend         = SrcAlpha;
        DestBlend        = InvSrcAlpha;
        AlphaTestEnable  = false;
        VertexShader     = compile vs_2_0 VS_SnowSpray();
        PixelShader      = compile ps_2_0 PS_SnowSpray();
    }
}
