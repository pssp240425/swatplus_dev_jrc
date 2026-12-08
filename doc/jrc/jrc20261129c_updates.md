# jrc20261129c — optional sorption in microbial-C leaching below layer 1 (built 2026-11-29 on jrc20261129b)

## Why
nut_orgnc2.f90 (EPIC/APEX microbial-C transport) retards leaching in layer 1 with a sorption term,
flo_loss_co = ul + 1e-4 * koc * layer C (koc = carbon.bsn koc_c, 1000), but in layers 2..n it flushes the whole
microbial pool with exp(-flow / (por * thick - wp)) and passes it down layer by layer, with no sorption. On sandy
Coastal Plain profiles this exported 230-830 kg C/ha/yr out of the profile bottom at Old Rotation (perc_c), about
11-14 % of all C inputs and rising with inputs, against ~10-50 kg C/ha/yr typical of cropland DOC leaching.
EPIC applies the Kd term in every layer.

## Change (off by default)
Layers 2..n, when lyr_sorb = 1:

    flo_loss_co = por * thick - wpmm + 1e-4 * koc * (str + meta + hp + hs + microb C of the layer)
    c_vert = microb C * (1 - exp(-flow / flo_loss_co))

## Input
carbon_init.bsn, optional 8th value (needs the 5th-7th: surf_resp_frac, surf_lig_k, surf_lig_ref):

    seq_excl_litter passive_cap mathers_fallback org_to_hs surf_resp_frac surf_lig_k surf_lig_ref lyr_sorb
                  1        0.96                0      0.68           0.35        0.0         0.12        1

Echoed to diagnostics.out. Files with 4-7 values read as before.

## Verification
- Off: byte-identical to jrc20261128a (Florence 50R, 4-value file; and surf_resp_frac 0.3 + k 0).
- On (one D+E posterior set): Old Rotation profile leaching 230-635 -> 8-14 kg C/ha/yr (1896-1994 means);
  0-30 cm gaps vs continuous cotton by 1994: clover 11.2 -> 15.0, CCN 5.0 -> 6.6, 3-yr rotation 16.4 -> 21.6 Mg C/ha;
  continuous-cotton stock 15.2 -> 16.7. Headland SBR - TR unchanged (an input problem there); Headland 0-30 cm
  levels +6 Mg C/ha (more C retained during the history).
- Changes levels and the Gibbs/Shorter fit, so it needs a recalibration before production use.
Patch vs 29b: jrc20261129c_lyrsorb.patch.

## 50-set validation, D+E posterior, option on vs off (not recalibrated)
- Old Rotation contrasts vs CC (0-20 cm, g/kg): clover 2.90 -> 3.43 (obs 5.8); N 1.39 -> 1.66 (4.2); 3-yr 3.77 -> 4.46 (7.7).
- Midville rye cover - CT 2024: 0.65 -> 0.76 Mg C/ha (obs 2.32). Headland sod - row crop 0-5 cm: 0.33 -> 0.51 (5.21).
- Macon Ridge NT - DT 0-3 in: 3.34 -> 4.21 g/kg (obs 1.01, worse); N effect -0.04 -> +0.02 (0.42).
- Florence removal slope: -1.61 -> -1.85 Mg C/ha per 100 % (obs +0.83, worse).
Recommendation: include in the next recalibration rather than switching it on under the current posterior.
