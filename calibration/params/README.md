# params/ — released, versioned parameter sets

This folder holds the parameter sets that requests and services use. Calibration work lives in
`regions/<LRR>/calibration/`; a finished, validated round is *released* here.

## Layout
```
params/
├── shared/                 defaults common to all regions (process parameters kept equal across LRRs)
└── <LRR>/                  LRR_P, LRR_M, LRR_F
    ├── CURRENT             one line: the version folder requests use (e.g. 2026.12-roundI)
    └── <version>/          e.g. 2026.12-roundI  (YYYY.MM-<calibration round>)
        ├── ensemble.csv    resampled posterior sets (~200, equal weight) — uncertainty bounds
        ├── point.csv       one representative set (posterior median / best) — single runs
        ├── model.json      exe version + patch, carbon_opts, eras, input files/keys changed,
        │                   settings the csip service cannot carry yet
        ├── validation.md   calibration fit, held-out results, calibration domain
        │                   (soils, crops, practices, years)
        └── CHANGELOG.md    what changed from the previous version and why
```

## Rules
- Never edit a released version folder; make a new version and move `CURRENT`.
- A region file overrides `shared/` only for parameters it lists.
- Field results record the version they used, so they can be traced and re-run.
- Small text files only — this folder goes into git with the model fork.
