# Yukon HD World Textures — Batches 1–4

This LC Mods package improves high-frequency Vice City Stories map materials with original HD remasters generated from the stock texture layouts.

## Included textures

- `BEACHTXD28.txd`: `beach2320`, `beach267`, `beach985`
- `BEACHTXD12.txd`: `beach267`, `beach284`, `beach726`, `beach727`
- `BEACHTXD7.txd`: `beach872`
- `BEACHTXD23.txd`: `beach381`, `beach863`, `beach872`, `beach957`
- `MAINLATXD24.txd`: `mainla445`
- `MAINLATXD6.txd`: `mainla398`, `mainla623`, `mainla851`, `mainla1001`
- `MALLTXD3.txd`: `mall265`, `mall416`

Every replacement is 1024×1024 DXT1 with a complete 11-level mip chain (~8× smaller VRAM/streaming footprint than uncompressed RGBA8888 while preserving full 1024×1024 HD detail). The remaining textures and TXD metadata are preserved from the original archives so unrelated map assets continue to work.

## Why these replacements exist

The original low-resolution materials become visibly blurred and repetitive on large world geometry. These remasters add realistic wood grain, peeling paint, masonry variation, and aged industrial metal while retaining the material identity and UV-compatible structure of the stock assets.

## Validation

- Parsed every rebuilt TXD and verified texture counts, dimensions, format, and mip levels.
- Extracted the rebuilt textures again to confirm round-trip readability.
- Checked 3×3 tile previews for visible edge discontinuities.
- Rendered representative DFF models (`beach3490`, `beach1826`, `beach1283`, `beach1319`, `mainla3200`, `beach1818`, `beach1817`, `beach3457`, `mall616`, `mainla852`, `mainla878`, `mainla862`, `beach3093`, `beach3075`, `mainla982`, `mainla1000`, `beach3088`, and `mall709`) in Blender to verify UV scale and material placement.
- Rejected three otherwise attractive Mainland textures after model rendering showed that their apparent facade layout was used on a tall pole.

## Batch history

- Batch 1 adds realistic pier wood, painted boards, aged masonry, and industrial steel.
- Batch 2 adds a damp concrete pillar, woven surface, Art Deco exterior trim, and weathered painted metal.
- Batch 3 adds detailed commercial HVAC units, coastal stucco, and weathered red brick.
- Batch 4 adds service cabinets, a rooftop concrete housing, a streetlamp base, and aged brass lamp tubing.

## Rollback

Remove `yukon_hd_world_textures` from `Bin/lcmods/.order`, or restore the dated `.order.world-hd-before-*.bak` file stored beside it.
