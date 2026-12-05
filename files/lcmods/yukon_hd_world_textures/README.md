# Yukon HD World Textures — Batch 1

This LC Mods package improves high-frequency Vice City Stories map materials with original HD remasters generated from the stock texture layouts.

## Included textures

- `BEACHTXD28.txd`: `beach2320`, `beach267`
- `BEACHTXD12.txd`: `beach267`, `beach284`
- `BEACHTXD7.txd`: `beach872`
- `MAINLATXD24.txd`: `mainla445`

Every replacement is 1024×1024 RGBA8888 with a complete 11-level mip chain. The remaining textures and TXD metadata are preserved from the original archives so unrelated map assets continue to work.

## Why these replacements exist

The original low-resolution materials become visibly blurred and repetitive on large world geometry. These remasters add realistic wood grain, peeling paint, masonry variation, and aged industrial metal while retaining the material identity and UV-compatible structure of the stock assets.

## Validation

- Parsed every rebuilt TXD and verified texture counts, dimensions, format, and mip levels.
- Extracted the rebuilt textures again to confirm round-trip readability.
- Checked 3×3 tile previews for visible edge discontinuities.
- Rendered representative DFF models (`beach3490`, `beach1826`, `beach1283`, `beach1319`, and `mainla3200`) in Blender to verify UV scale and material placement.
- Rejected three otherwise attractive Mainland textures after model rendering showed that their apparent facade layout was used on a tall pole.

## Rollback

Remove `yukon_hd_world_textures` from `Bin/lcmods/.order`, or restore the dated `.order.world-hd-before-*.bak` file stored beside it.
