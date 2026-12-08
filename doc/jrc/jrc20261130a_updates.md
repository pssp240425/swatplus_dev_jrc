# jrc20261130a — buried-residue decay with respiration; abco2 file value in all layers (built 2026-11-30 on 29d)

Both options are off unless the optional file carbon_opts.bsn is present (title line, then 'key value' lines):

    carbon_opts.bsn
    soil_rsd_decay  1
    soil_resp_frac  0.3
    abco2_file      1

Echoed to diagnostics.out ("carbon opts: ..."). Without the file, outputs are byte-identical to jrc20261129d
(checked: Florence 50R, Headland small-plot SBR1_ST, Macon Ridge NT_wheat_90).

## soil_rsd_decay / soil_resp_frac (cbn_rsd_transfer.f90)
Before: buried residue (dead roots, root turnover, tilled-in and decayed-in surface residue) moved into metabolic and
structural litter in full every day the layer was above 0 C, with no respiration - so buried residue skipped the
breakdown stage that surface residue goes through (cbn_surfrsd_decomp + surf_resp_frac). That asymmetry favoured
conventional tillage over strip/no-till.
With soil_rsd_decay = 1, each plant's buried residue in each layer decays daily at
    rate = plnt_decomp x min(C:N factor, C:P factor) x sqrt(temperature factor x water factor)   (floor decr_min, cap 1)
(the surface formulas, with the layer's temperature and water; x lignin factor when surf_lig_k > 0). A fraction
soil_resp_frac of the decomposed C (and mass) is respired and added to soil respiration (hsc rsp_c); the remaining C
and all N and P are split into metabolic/structural litter by the CENTURY lignin/N rule. Undecomposed residue stays
in the residue pool, which is NOT part of the total-C or sequestered-C outputs (like coarse residue removed by a
2-mm sieve).
Note: soil_resp_frac and a1co2 (litter -> microbial respiration) trade off in total efficiency; calibrate together.

## abco2_file (cbn_zhang2.f90)
Before: microbial -> slow/passive respiration abco2 came from carbon_lyr.bsn in layer 1 only; layers 2..n were
overwritten with the CENTURY texture formula 0.17 + 0.0068 x sand % (0.71-0.77 on Coastal Plain sands vs 0.55 in the
file), so file and calibration values for layers 2..n had no effect. abco2_file = 1 keeps the carbon_lyr.bsn value in
every layer.

Patch vs 29d: jrc20261130a_soilrsd_abco2.patch.
