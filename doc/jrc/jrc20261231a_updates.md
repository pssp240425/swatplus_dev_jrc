# jrc20261231a (2026-12-31): tillage factor in partly tilled layers

Code: `mgt_tillfactor.f90`. Patch: `jrc20261231a_till_partial.patch`. Base: jrc20261230a.
**Status:** always on, no switch. The fault is also upstream.

- Fault 1: in a layer the implement only partly reaches, the tillage factor was multiplied by the share NOT tilled. Now the tilled share.
- Fault 2: a shallow pass erased the factor left in deeper layers by an earlier, deeper pass. Now those layers keep it.
- Parameter sets calibrated before this build were fitted with the fault in: use the fix only with a refit. Exception: LRR F 2026.12d was fitted with it.

Checks (Mac arm64, gcc 13.4): test/jrc yields identical; single carbon and water values change by up to 10 % (Gibbs CT) and 5 % (Shorter NT),
so test/jrc/*/expected was refreshed from this build. A clean build equals the executable of the LRR F final fit: 96 output files on 4 fields identical.
