# jrc20261224a (2026-12-24): stem reserves fill grain in Triticeae cereals (stem_rsv)

Base: jrc20261215b + jrc20261222a (epco_mode) + jrc20261223a (hi_floor). Code: `pl_partition.f90`, `plant_opts_module.f90`,
`plant_module.f90`, `mgt_plantop.f90`.
**Status:** opt-in, untagged. For LRR F only (user, 2026-12-24). LRR P (frozen) and LRR H do not use it.

- Upstream: seed takes at most the day's growth, so when drought stops growth during grain fill the grain stops as well, whatever the harvest index.
- plant.bsn keyword line `stem_rsv <fraction>`: from phuacc 0.5 the shortfall of seed against the current harvest index is taken from stem mass.
  Total moved per crop <= fraction x (stem mass + mass already moved). Default 0 = off.
- Crops (fixed list): swht, wwht, dwht, barl, wbar, trit, rye, and era copies (name + digits). Rye killed as a cover crop keeps its total mass.
- It only delivers grain up to the current harvest index; hi_floor sets how far drought lowers that index. The two are independent.
- Carbon: stem 0.46 and seed 0.45 kg C/kg, so about 1 % of the moved carbon drops out of the plant total.
- Put the line before `nodorm_crops`, and only use it with an executable that knows it.

Value 0.3 (fixed, not fitted): Inoue et al. 2004 (Photosynthetica 42:99-104, Table 1), non-irrigated wheat, moved 13 of 315 and 163 of 426 g/m2
of shoot dry matter at anthesis (4 and 38 %, mean 21 % of shoot; ~30 % of stem if stem is ~70 % of shoot, ASSUMED). Wide range, one study read;
barley, triticale and rye values not found.

Checks: off = previous build, 18 LRR F cases, 666 files identical; test/jrc 10 files identical. On (0.3): Triticeae grain +3 % on average, up to
+68 % in single dry years; other crops unchanged; LRR F cases equal to the scratch prototype.
