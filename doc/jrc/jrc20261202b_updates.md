# jrc20261202b — water parameters by topsoil texture (built 2026-12-02 on 02a)

Includes the jrc20261202a dynamic curve number. Off unless hydro_opts.bsn has a texture line. Without the file, and
with dyn_cn only, outputs are identical to 02a / 30c (SE_round1/tune/esco_tex_test.py, Gibbs ST, all files bar the
header build stamp). Patch vs 30c (both options): jrc20261202b_hydro.patch.

## What it does
A `key sand_value clay_value` line in hydro_opts.bsn sets that parameter for every HRU from its topsoil texture,
thickness-weighted over the top `tex_depth` mm (default 100):

    f = (T - lo) / (hi - lo), clipped 0-1;   value = sand_value + f x (clay_value - sand_value)
    T = clay %  (tex_basis 0, default)   or   silt + clay %  (tex_basis 1);   lo, hi = clay_range (default 5 40)

Keys: `esco_tex`, `epco_tex`, `perco_tex`, `cn3swf_tex` (hydrology.hyd values; 0-1) and `esd_tex` (mm, the soil
evaporation depth, hard-coded 500 in et_act until now). A parameter without a line keeps its input value. Tiled HRUs
keep the tile settings for perco and cn3_swf. Applied once after soils_init (proc_hru), before plants copy epco and
before cn2_init_all, so perco_lim and the CN shape use the new values. Diagnostics.out echoes the options and, for the
first 50 HRUs, texture and the values set.

## Behaviour to know (found while testing)
- esco in this SWAT+ is `sev = evz - evzp x (1 - esco)` per layer: higher esco = MORE soil evaporation (the reverse
  of SWAT2012's sense), and each layer whose top is above esd adds esco x the demand above it. With the calibration
  layering (8 layer tops above 500 mm) esco 0.02 adds ~55 mm/yr ET at Gibbs and 0.1 adds 80-160 mm/yr on silt loams,
  so the useful range is about 0-0.1 and the value depends on the layering.
- esd with esco 0 changes little (< 10 mm/yr): with esco 0 deep layers add only their own increment, which is small
  below ~200 mm. esd also acts in steps of the layer tops (100 and 165 mm give the same result).
- Topsoil clay alone does not separate silt loams from sands well (Macon Ridge 16.5 %, Gibbs 6.5 %); silt + clay
  does (Macon Ridge 86 %, MS-Tippah 82 %, Gibbs 16 %, Midville 14 %), so tex_basis 1 is the better default.

## Smoke test (report_G/esco_tex_test.md; round G top set, no spin-up)
tex_basis 1, clay_range 20 80, esco_tex 0 0.05: sands unchanged; Macon Ridge ET 761 -> 874, percolation 397 -> 300;
MS-Tippah ET 666 -> 782 mm/yr. Values are illustrative, not fitted.
