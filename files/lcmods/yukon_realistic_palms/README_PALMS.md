# YukonRP Realistic Palms

This loose-file LC Mods package upgrades every palm model used by the VCS map
without modifying the 4.3 GB base archive. The override contains 37 palm DFFs,
8 matching TXDs, and the complete stock-compatible `vegepart.col`.

## Map coverage

- 17 distinct palm types used by the custom VCS IPL files.
- 1,516 placed palm instances covered.
- GTA V-style high-detail foliage and 512-1024 px textures for the large palms.
- Repaired double-sided geometry and remastered high-resolution textures for the
  small/potted palms.

The collision archive deliberately retains the game's simplified trunk and pot
collisions. The downloaded full-mesh COL gave the two most common palms 1,895
and 6,415 collision faces, including leaves. That would cause snagging and poor
physics performance; the visually detailed DFF should not be the physics mesh.

## Sources

- Palm Foliage Improvement / GTA V Foliage by Firefly / Rockstar North:
  https://libertycity.net/files/gta-san-andreas/146731-palm-foliage-enhancement-gta-v-foliage.html
  - Archive SHA-256: `EE2A8462981F481DECE4A6EAF05911274BC384E82AEBBD6097DEBB2981933F66`
- New Palm Trees / all palms fixed by decipher mods / Doomer Mod's:
  https://libertycity.net/files/gta-san-andreas-ios-android/151414-new-palm-trees.html
  - Archive SHA-256: `278922D3475C318B0C486BD2D8F135A154460B9C2BE76247AA1A4BE657BC1C98`
- `yuka256`, `plantc256`, and `kb_teracota_pot2_64` were remastered specifically
  for this package while preserving the legacy UV layouts.

## Validation

- All 37 DFF files parse as RenderWare 3.6 (`0x36003`).
- Every DFF texture reference resolves in the IDE-selected TXD.
- All 8 TXDs round-trip through DragonFF and use power-of-two textures with mipmaps.
- All 17 active map types have a matching collision entry.
- Representative tall, clustered, and potted palms were rendered in Blender 4.3
  to verify UVs, alpha, scale, and material assignment.

## Rollback

Restore the dated `.order.palms-before-*.bak` file beside `lcmods/.order`, or
remove `yukon_realistic_palms` from `.order`. The base VCS archive is untouched.
