# jrc20261209a (2026-12-09): transpiration-efficiency limit on daily growth (te_lim)

Base: jrc20261207b. Code: `doc/jrc/jrc20261209a_te_lim.patch` (`plant_opts_module.f90`, `pl_biomass_gro.f90`).
**Release status:** opt-in, for LRR F (semi-arid). Off by default: with no `te_lim` / `te_crop` line in plant.bsn the
outputs are identical to 07b (test/jrc Gibbs CT + Shorter NT byte-identical; an LRR F Mandan case identical with no
plant.bsn and with a suite-default plant.bsn plus `te_lim 0`). LRR P runs do not use it.

## Why
In this build `et_act.f90` sets the plant transpiration demand to ep_max = LAI x PET / 3 for every PET method (the
`if (bsn_cc%pet /= 1)` guard is commented out, so the Penman-Monteith canopy ep_max from gsi is discarded). Growth is
RUE x intercepted PAR, so nothing ties biomass to the water transpired. In the northern Great Plains (LRR F) model wheat
made ~50 kg biomass per mm transpired (~2x realistic), so dry years and annual cropping barely limited growth:
Mandan spring wheat and sunflower 2-3x measured under annual cropping, 1988 drought missed.

## Option
plant.bsn optional keyword lines (after line 3, any order):
- `te_lim <k_Pa> [vpd_min_kPa]` : k for all crops (g biomass x kPa / kg water = Pa); 0 = off. vpd_min default 0.3.
- `te_crop <name> <k_Pa>` : per-crop k, overrides te_lim (<= 0 = off for that crop); up to 50 lines.

Each day, after water uptake (pl_waterup): growth allowed by transpiration
`bio_te = 10 x k x sum(uptake) / VPD_day` (kg/ha), `VPD_day = max(vpd_min, 0.75 x (e_s(tmax) - e_s(tave) x rhum))`
(Tanner & Sinclair 1983). Daytime VPD follows Tanner & Sinclair (1983, p. 16): daytime e* taken three-quarters of the
way from e*(Tmin) to e*(Tmax); with the actual vapour pressure e near e*(Tmin) this is 0.75 x (e*(Tmax) - e), the form
coded here, with e = e*(Tave) x rhum. (They used about two-thirds where Tmin is high; Kemanian et al. 2005 used 2/3 of
the maximum saturation deficit for their literature compilation. Corrected 2026-12-19: this note previously attributed
the 0.75 to CropSyst / Kemanian et al. 2005, which do not give it.) Water stress becomes
`strsw = min(strsw, bio_te / bioday)`, so the shortfall enters reg (growth), leaf-area growth, and the harvest-index
water-stress sum like any water stress. Transpiration itself is unchanged. Skipped when epmax <= 1e-6 (no demand).
k applies to total (root + shoot) daily growth, so it is ~1.25x an above-ground k.

Note: a plant.bsn file, when present, replaces the suite defaults used when it is absent - write line 3 as
`1 1 0.15 1 0.65 0 1` (+ `graze_rsd_min 500`, `aer_rootzone 0`) to keep them.

## Checks
See LRR F round 1 `pretune/tune_te.py` (`tune_te_scores.csv`).
- LRR F adoption: `te_lim 7.5 0.3`, `te_crop sunf 14`, saff 14, corn / prso 13, with pet_co 1.0. Wheat grain / obs
  0.87-1.20 at Indian Head, Swift Current and Mandan (was up to 2x), sunflower 1.1x (was 2x), Mandan TN no N response
  (as measured). Details: ~/SWAT+Metrics/regions/LRR_F/calibration/round1/README.md.

## References
- Tanner, C.B., Sinclair, T.R., 1983. Efficient water use in crop production: research or re-search? In: Taylor, H.M.,
  Jordan, W.R., Sinclair, T.R. (Eds.), Limitations to Efficient Water Use in Crop Production. ASA-CSSA-SSSA, Madison, WI,
  pp. 1-27. (Equation Y/T = k / (e* - e); daytime e*, p. 16.)
- Kemanian, A.R., Stockle, C.O., Huggins, D.R., 2005. Transpiration-use efficiency of barley. Agric. For. Meteorol. 130,
  1-11. (Barley kc 6.6-6.9 Pa shoot + root; literature 3.0-5.9 Pa barley, 2.8-6.7 Pa wheat.)
Copies: ~/SWAT+Metrics/literature/methods/crop_growth.
