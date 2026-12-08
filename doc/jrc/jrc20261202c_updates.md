# jrc20261202c — tillage effect by soil in the dynamic curve number (built 2026-12-02 on 02b)

Includes 02a (dynamic CN) and 02b (texture water parameters). Off unless hydro_opts.bsn has a `till_*` or `cn_b` line:
with no such line, outputs are identical to 02b (Holly Springs NT, static and dyn_cn 1; all output files bar the header
build stamp). Patch vs 02b: jrc20261202c_till_soil.patch (hydro_opts_module.f90, proc_hru.f90).

## What it does
Four runoff records show the no-till vs tillage runoff contrast is large on sandy / freely drained soils (Gibbs, Tifton
LS: ST −41 %; Watkinsville P1, Cecil SL: CN 81 → 58) and small on fragipan silt loams (Nelson, Grenada SiL −22 %;
Holly Springs, Providence SiL −21 %). One set of dynamic-CN terms cannot fit both. A per-HRU soil factor till_f now
scales the tillage terms:

    cn2_eff = cn2_base + fb*cn_b - fr*cn_res*cov - fo*cn_rough*rough - fc*cn_cons*cons      (bounded 35-98)

Keys (hydro_opts.bsn):
- `cn_b x` — CN points added to the base in dynamic mode (default 0). Replaces editing cntable by b, so the offset can
  scale with soil.
- `till_tex lo hi f_hi` — topsoil fines (silt + clay %, top tex_depth mm): factor 1 at fines <= lo, f_hi at >= hi.
- `till_ksat k_lo k_hi f_lo depth` — lowest layer ksat (mm/h) among layers starting above depth mm: f_lo at <= k_lo,
  1 at >= k_hi, linear in log ksat.
- `till_terms n` — which terms the factor scales: 1 cn_cons + 2 cn_rough + 4 cn_res + 8 cn_b (default 11).
Both rule lines together multiply. Computed once after soils_init (till_soil_init, proc_hru); diagnostics.out echoes
the options and, for the first 50 HRUs, fines, kmin and till_f.

## Fit (SE_round1/tune/till_soil_fit.py, report_G/till_soil.md)
Rule till_ksat 10.5 30 f 800 (= till_tex 40 75 f at these sites: Gibbs, P1 → 1; Nelson, Holly Springs → f).
Best: cn_b 6, cn_cons 16, cn_res 14, cov_k 0.5, cn_rough 3, cons_tau 3, f 0.25, terms 11:
- Gibbs CT 273 / ST 158 mm/yr (obs 269 / 158), r 0.61; P1 CN 74.7 / 57.8 (obs 81.1 / 57.7) — unchanged (f = 1).
- Nelson NT − CT −63 mm/yr (obs −57), cn3_swf 0.25; Holly Springs NT vs CT −17 % (obs −21 %), cn3_swf 0.
- Without the factor (f 1): Nelson −162, Holly Springs −41 %.
f 0.25 suits Nelson, 0.35 Holly Springs; 0.3 is the recommended value.

## Choosing the rule form
At the four runoff sites the two forms are interchangeable. Elsewhere they differ: Dothan (Headland) has plinthite at
9.7 mm/h within 800 mm, so till_ksat calls it small-effect while till_tex (fines 33 %) calls it large-effect; Marvyn
(Old Rotation, kmin 18) is intermediate under till_ksat. Neither has runoff data. Recommended default: till_tex 40 75 0.3
(the evidence is two loess fragipan silt loams; it does not depend on SSURGO ksat of plinthic layers).

## Not addressed
Holly Springs level is still low (CT 31 % of rain vs 48 %); the no-till history effect (CT after 11-yr NT 35 % vs 48 %)
and winter-cover effect are not represented (cov counts surface residue only, not live cover).
