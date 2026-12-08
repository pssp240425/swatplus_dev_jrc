      module hydro_opts_module
!!    jrc20261202a: optional hydrology options (file hydro_opts.bsn; absent = all off, outputs unchanged)
!!
!!    dyn_cn = 1: dynamic runoff curve number. The CN2 set by the inputs (cntable via landuse, or a later cnup
!!    schedule / decision-table action) is the BASE value for a bare, freshly consolidated surface with no residue.
!!    Each day the effective CN2 is
!!        cn2_eff = cn2_base - cn_res * cov - cn_rough * rough - cn_cons * cons        (bounded 35-98)
!!      cov   = 1 - exp(-cov_k * surface residue Mg/ha)                    residue cover fraction (Gregory 1982 form)
!!              jrc20261202d: residue + cov_live * living above-ground biomass (Mg/ha); cov_live 0 (default) = 02c
!!      rough = tillage roughness, set to max(rough, effmix) at each tillage pass and decayed by rain:
!!              rough = rough * exp(-precip_eff / rough_p)                 (RUSLE2-style roughness decay)
!!      cons  = undisturbed-surface (macropore/aggregate) status, cut to cons * (1 - effmix) at tillage and
!!              rebuilt toward 1 with time constant cons_tau years
!!    cn2_eff goes through curno (moisture condition I/III and the cn3_swf shape) as any CN change does, so the
!!    daily soil-moisture adjustment (sq_dailycn) is unchanged. A cnup or decision-table CN change is detected
!!    (cn2 differs from the last value set here) and becomes the new base.
!!
!!    hydro_opts.bsn: title line, then 'key value' lines in any order:
!!      dyn_cn 1 | cn_res 6. | cov_k 0.5 | cn_rough 3. | rough_p 60. | cn_cons 4. | cons_tau 3.
!!    Output: daily cn (hru_wb) is the moisture-adjusted value of cn2_eff as before.
!!
!!    jrc20261202b: water parameters by topsoil texture. A 'key sand_value clay_value' line sets that hydrology.hyd
!!    parameter for every HRU from its topsoil clay content (thickness-weighted over the top tex_depth mm):
!!        f = (clay - clay_lo) / (clay_hi - clay_lo), clipped to 0-1;   value = sand_value + f * (clay_value - sand_value)
!!      esco_tex s c | epco_tex s c | perco_tex s c | cn3swf_tex s c | esd_tex s c (mm, evaporation depth; default 500)
!!      clay_range lo hi (5 40 %) | tex_depth mm (100) | tex_basis 0|1 (0 = clay, 1 = silt + clay; clay_range applies)
!!    NOTE esco in this SWAT+ acts as sev = evz - evzp * (1 - esco) per layer: higher esco = MORE evaporation from depth,
!!    and its effect grows with the number of layers above esd (8 with the calibration layering), so useful values ~0-0.1.
!!    A parameter without a line keeps its hydrology.hyd value. Tiled HRUs keep the tile settings for perco and
!!    cn3_swf (topohyd_init). Applied once after soils_init (before plants copy epco and before cn2_init_all), so
!!    perco_lim and the CN shape use the new values. Each HRU's clay and values are echoed in diagnostics.out.
!!
!!    jrc20261202c: tillage effect by soil. The dynamic-CN tillage terms are multiplied per HRU by a soil factor
!!    till_f (0-1.5), so the no-till vs tillage CN contrast can be large on sandy / freely drained soils and small on
!!    soils whose runoff is controlled by a shallow restrictive layer (fragipan) rather than by the surface.
!!      cn_b x        CN points added to the base (bare, freshly consolidated surface) in dynamic mode (default 0)
!!      till_tex lo hi f_hi        topsoil fines (silt + clay %, top tex_depth mm): factor 1 at fines <= lo,
!!                                 f_hi at fines >= hi, linear between
!!      till_ksat k_lo k_hi f_lo depth   minimum layer ksat (mm/h) among layers starting above depth (mm):
!!                                 f_lo at kmin <= k_lo, 1 at kmin >= k_hi, linear in log(ksat) between
!!      till_terms n  which terms the factor scales, sum of 1 cn_cons, 2 cn_rough, 4 cn_res, 8 cn_b (default 11)
!!    With both till_tex and till_ksat the two factors multiply. No till_* line = factor 1 (02b behaviour).
!!        cn2_eff = cn2_base + fb*cn_b - fr*cn_res*cov - fo*cn_rough*rough - fc*cn_cons*cons
!!    Each HRU's fines, kmin and factor are echoed in diagnostics.out ('hydro till soil').
!!
!!    jrc20261203a: smoothing. 'cn_lag d' (days, default 0 = off) passes the daily CN2 target through a first-order
!!    lag:  cn_s = cn_s + (target - cn_s) * (1 - exp(-1/d)),  so tillage, harvest residue and cnup steps arrive
!!    gradually (63 % after d days) instead of in one day. The first day starts at the target.

      implicit none

      integer :: dyn_cn = 0           !! 1 = dynamic curve number on
      real :: cn_res = 6.             !! CN points at full residue cover
      real :: cov_k = 0.5             !! ha/Mg, residue mass -> cover coefficient
      real :: cov_live = 0.           !! weight of living above-ground biomass in the cover mass (0 = residue only)
      real :: cn_rough = 3.           !! CN points at full tillage roughness
      real :: rough_p = 60.           !! mm effective rain for roughness to decay by 1/e
      real :: cn_cons = 4.            !! CN points for a fully undisturbed (long no-till) surface
      real :: cons_tau = 3.           !! yr, rebuild time constant of the undisturbed-surface status
      real :: cn_lag = 0.             !! days, first-order lag on the CN2 target (0 = off)
      integer :: wlyr_out = 0         !! jrc20261203b: 1 = daily per-layer soil water and root uptake (hru_wlyr_day.txt)
      integer :: wlyr_unit = 0

      real, dimension (:), allocatable :: cn2_base, cn_last, rough_st, cons_st, cn_sm

      !! jrc20261202c: tillage effect by soil
      real :: cn_b = 0.                                !! CN points added to the base in dynamic mode
      real :: till_tx(3) = -1.                         !! fines_lo, fines_hi, factor at fines_hi (<0 = off)
      real :: till_kx(4) = -1.                         !! k_lo, k_hi (mm/h), factor at k_lo, depth mm (<0 = off)
      integer :: till_terms = 11                       !! 1 cons, 2 rough, 4 res, 8 cn_b
      real, dimension (:), allocatable :: till_f       !! per-HRU soil factor (allocated only if a till_* line is set)

      !! texture-dependent water parameters: (1) sand value, (2) clay value; negative = not set
      real :: esco_tx(2) = -1., epco_tx(2) = -1., perco_tx(2) = -1., swf_tx(2) = -1., esd_tx(2) = -1.
      real, dimension (:), allocatable :: esd_hru     !! mm, per-HRU soil evaporation depth (et_act; default 500)
      real :: clay_lo = 5., clay_hi = 40., tex_depth = 100.
      integer :: tex_basis = 0      !! 0 = clay %, 1 = fines % (silt + clay = 100 - sand); clay_range applies to it

      contains

      subroutine hydro_opts_read
      logical :: i_exist
      integer :: iu, eof, k
      real :: x, x2(2)
      character(len=200) :: line
      inquire (file="hydro_opts.bsn", exist=i_exist)
      if (i_exist) then
        open (newunit=iu, file="hydro_opts.bsn", iostat=eof)
        read (iu, '(a)', iostat=eof) line
        do
          read (iu, '(a)', iostat=eof) line
          if (eof /= 0) exit
          line = adjustl(line)
          k = index(line, " ")
          if (k < 2) cycle
          select case (line(1:k-1))
          case ("till_tex")
            read (line(k:), *, iostat=eof) till_tx
            if (eof /= 0 .or. till_tx(2) <= till_tx(1) .or. till_tx(1) < 0. .or. till_tx(3) < 0. .or. till_tx(3) > 1.5) till_tx = -1.
            eof = 0; cycle
          case ("till_ksat")
            read (line(k:), *, iostat=eof) till_kx
            if (eof /= 0 .or. till_kx(1) <= 0. .or. till_kx(2) <= till_kx(1) .or. till_kx(3) < 0. .or. till_kx(3) > 1.5 &
                .or. till_kx(4) <= 0.) till_kx = -1.
            eof = 0; cycle
          case ("esco_tex", "epco_tex", "perco_tex", "cn3swf_tex", "clay_range", "esd_tex")
            read (line(k:), *, iostat=eof) x2
            if (eof /= 0 .or. minval(x2) < 0.) then
              eof = 0; cycle
            end if
            select case (line(1:k-1))
            case ("esco_tex");   if (maxval(x2) <= 1.) esco_tx = x2
            case ("epco_tex");   if (maxval(x2) <= 1.) epco_tx = x2
            case ("perco_tex");  if (maxval(x2) <= 1.) perco_tx = x2
            case ("cn3swf_tex"); if (maxval(x2) <= 1.) swf_tx = x2
            case ("esd_tex");    if (minval(x2) >= 10.) esd_tx = x2
            case ("clay_range"); if (x2(2) > x2(1)) then
                                   clay_lo = x2(1); clay_hi = x2(2)
                                 end if
            end select
            cycle
          end select
          read (line(k:), *, iostat=eof) x
          if (eof /= 0) then
            eof = 0; cycle
          end if
          select case (line(1:k-1))
          case ("dyn_cn");   if (x == 0. .or. x == 1.) dyn_cn = nint(x)
          case ("cn_res");   if (x >= 0. .and. x <= 40.) cn_res = x
          case ("cov_k");    if (x > 0.) cov_k = x
          case ("cov_live"); if (x >= 0. .and. x <= 2.) cov_live = x
          case ("cn_rough"); if (x >= 0. .and. x <= 40.) cn_rough = x
          case ("rough_p");  if (x > 0.) rough_p = x
          case ("cn_cons");  if (x >= 0. .and. x <= 40.) cn_cons = x
          case ("cons_tau"); if (x > 0.) cons_tau = x
          case ("cn_lag");   if (x >= 0. .and. x <= 365.) cn_lag = x
          case ("wlyr_out"); wlyr_out = nint(x)
          case ("tex_depth"); if (x > 0.) tex_depth = x
          case ("tex_basis"); if (x == 0. .or. x == 1.) tex_basis = nint(x)
          case ("cn_b");     if (x >= -20. .and. x <= 20.) cn_b = x
          case ("till_terms"); if (x >= 0. .and. x <= 15.) till_terms = nint(x)
          end select
        end do
        close (iu)
      end if
      write (9001,'(a,i2,6(a,f7.3))') " hydro opts: dyn_cn ", dyn_cn, "  cn_res ", cn_res, "  cov_k ", cov_k, &
           "  cn_rough ", cn_rough, "  rough_p ", rough_p, "  cn_cons ", cn_cons, "  cons_tau ", cons_tau
      if (cn_lag > 0.) write (9001,'(a,f7.2)') " hydro opts cn_lag (days, lag on dynamic CN2): ", cn_lag
      if (cov_live > 0.) write (9001,'(a,f7.3)') " hydro opts cov_live (living biomass weight in cover): ", cov_live
      write (9001,'(a,i2)') " hydro opts texture basis (0 clay, 1 silt+clay): ", tex_basis
      write (9001,'(a,8f7.3,a,2f7.1,a,2f6.1,a,f6.0)') " hydro opts texture (sand, clay; <0 = input): esco/epco/perco/cn3_swf ", &
           esco_tx, epco_tx, perco_tx, swf_tx, "  esd_mm ", esd_tx, "  clay_range ", clay_lo, clay_hi, "  tex_depth ", tex_depth
      write (9001,'(a,f7.2,a,3f8.2,a,4f8.2,a,i3)') " hydro opts till soil: cn_b ", cn_b, "  till_tex ", till_tx, &
           "  till_ksat ", till_kx, "  till_terms ", till_terms
      end subroutine hydro_opts_read

      subroutine till_soil_init
      !! jrc20261202c: per-HRU soil factor on the dynamic-CN tillage terms (after soils_init)
      use soil_module
      use hydrograph_module, only : sp_ob
      integer :: j, l
      real :: fn, dz, top, zsum, kmin, f, g
      if (till_tx(1) < 0. .and. till_kx(1) < 0.) return
      allocate (till_f(sp_ob%hru), source = 1.)
      do j = 1, sp_ob%hru
        fn = 0.; zsum = 0.; top = 0.
        do l = 1, soil(j)%nly
          dz = min(soil(j)%phys(l)%d, tex_depth) - top
          if (dz <= 0.) exit
          fn = fn + dz * (soil(j)%phys(l)%clay + soil(j)%phys(l)%silt)
          zsum = zsum + dz; top = top + dz
        end do
        if (zsum > 0.) fn = fn / zsum
        kmin = 1.e6; top = 0.
        do l = 1, soil(j)%nly
          if (top >= till_kx(4) .and. till_kx(1) > 0.) exit
          kmin = min(kmin, max(1.e-3, soil(j)%phys(l)%k))
          top = soil(j)%phys(l)%d
        end do
        f = 1.
        if (till_tx(1) >= 0.) then
          g = max(0., min(1., (fn - till_tx(1)) / (till_tx(2) - till_tx(1))))
          f = f * (1. + g * (till_tx(3) - 1.))
        end if
        if (till_kx(1) > 0.) then
          g = max(0., min(1., (log(kmin) - log(till_kx(1))) / (log(till_kx(2)) - log(till_kx(1)))))
          f = f * (till_kx(3) + g * (1. - till_kx(3)))
        end if
        till_f(j) = f
        if (j <= 50) write (9001,'(a,i6,a,f6.1,a,f9.2,a,f6.3)') " hydro till soil hru ", j, "  fines_top % ", fn, &
             "  kmin_mm_h ", kmin, "  till_f ", f
      end do
      end subroutine till_soil_init

      subroutine hydro_tex_init
      !! jrc20261202b: set esco, epco, perco, cn3_swf per HRU from topsoil clay (after soils_init)
      use hru_module, only : hru
      use soil_module
      use hydrograph_module, only : sp_ob
      integer :: j, l
      real :: cl, dz, top, zsum, f, perc_ln_func, esd_j
      if (max(esco_tx(1), epco_tx(1), perco_tx(1), swf_tx(1), esd_tx(1)) < 0.) return
      if (esd_tx(1) > 0.) allocate (esd_hru(sp_ob%hru), source = 500.)
      do j = 1, sp_ob%hru
        cl = 0.; zsum = 0.; top = 0.
        do l = 1, soil(j)%nly
          dz = min(soil(j)%phys(l)%d, tex_depth) - top
          if (dz <= 0.) exit
          if (tex_basis == 1) then
            cl = cl + dz * (soil(j)%phys(l)%clay + soil(j)%phys(l)%silt)
          else
            cl = cl + dz * soil(j)%phys(l)%clay
          end if
          zsum = zsum + dz; top = top + dz
        end do
        if (zsum > 0.) cl = cl / zsum
        f = max(0., min(1., (cl - clay_lo) / (clay_hi - clay_lo)))
        if (esco_tx(1) >= 0.) hru(j)%hyd%esco = esco_tx(1) + f * (esco_tx(2) - esco_tx(1))
        if (epco_tx(1) >= 0.) hru(j)%hyd%epco = epco_tx(1) + f * (epco_tx(2) - epco_tx(1))
        if (esd_tx(1) > 0.) esd_hru(j) = esd_tx(1) + f * (esd_tx(2) - esd_tx(1))
        if (hru(j)%tiledrain == 0) then
          if (swf_tx(1) >= 0.) hru(j)%hyd%cn3_swf = swf_tx(1) + f * (swf_tx(2) - swf_tx(1))
          if (perco_tx(1) >= 0.) then
            hru(j)%hyd%perco = perco_tx(1) + f * (perco_tx(2) - perco_tx(1))
            if (hru(j)%hyd%perco > 1.e-9) then
              perc_ln_func = 1.0052 * log(-log(hru(j)%hyd%perco - 1.e-6)) + 5.6862
              hru(j)%hyd%perco_lim = min(1., exp(-perc_ln_func))
            else
              hru(j)%hyd%perco_lim = 0.
            end if
          end if
        end if
        esd_j = 500.
        if (allocated(esd_hru)) esd_j = esd_hru(j)
        if (j <= 50) write (9001,'(a,i6,a,f6.1,a,4f7.3,a,f7.1)') " hydro texture hru ", j, " texture_top % ", cl, &
             "  esco epco perco cn3_swf ", hru(j)%hyd%esco, hru(j)%hyd%epco, hru(j)%hyd%perco, hru(j)%hyd%cn3_swf, &
             "  esd_mm ", esd_j
      end do
      end subroutine hydro_tex_init

      subroutine cn_dyn_alloc
      use hru_module, only : cn2
      integer :: n
      n = size(cn2)
      allocate (cn2_base(n), cn_last(n), rough_st(n), cons_st(n), cn_sm(n))
      cn2_base = 0.; cn_last = -99.; rough_st = 0.; cons_st = 0.; cn_sm = -99.
      end subroutine cn_dyn_alloc

      subroutine cn_dyn_till (j, effmix)
      !! called at each tillage pass (not biological mixing)
      integer, intent (in) :: j
      real, intent (in) :: effmix
      real :: e
      if (dyn_cn /= 1) return
      if (.not. allocated(cn2_base)) call cn_dyn_alloc
      e = max(0., min(1., effmix))
      rough_st(j) = max(rough_st(j), e)
      cons_st(j) = cons_st(j) * (1. - e)
      end subroutine cn_dyn_till

      subroutine cn_dyn_day (j)
      !! before sq_dailycn: set today's CN2 from the state, then advance the state with today's rain
      use hru_module, only : cn2, precip_eff
      use organic_mineral_mass_module, only : pl_mass
      integer, intent (in) :: j
      real :: cov, cne, f, fc, fo, fr, fb
      external :: curno
      if (dyn_cn /= 1) return
      if (.not. allocated(cn2_base)) call cn_dyn_alloc
      if (abs(cn2(j) - cn_last(j)) > 1.e-4) cn2_base(j) = cn2(j)    !! first day, cnup or decision-table change
      cov = 1. - exp(-cov_k * max(0., pl_mass(j)%abg_rsd_tot%m + cov_live * pl_mass(j)%ab_gr_com%m) / 1000.)
      f = 1.
      if (allocated(till_f)) f = till_f(j)
      fc = 1.; fo = 1.; fr = 1.; fb = 1.
      if (btest(till_terms, 0)) fc = f
      if (btest(till_terms, 1)) fo = f
      if (btest(till_terms, 2)) fr = f
      if (btest(till_terms, 3)) fb = f
      cne = cn2_base(j) + fb * cn_b - fr * cn_res * cov - fo * cn_rough * rough_st(j) - fc * cn_cons * cons_st(j)
      cne = max(35., min(98., cne))
      if (cn_lag > 0.) then
        if (cn_sm(j) < 0.) cn_sm(j) = cne
        cn_sm(j) = cn_sm(j) + (cne - cn_sm(j)) * (1. - exp(-1. / cn_lag))
        cne = cn_sm(j)
      end if
      if (abs(cne - cn2(j)) > 0.05) call curno (cne, j)
      cn_last(j) = cn2(j)
      rough_st(j) = rough_st(j) * exp(-max(0., precip_eff) / rough_p)
      cons_st(j) = cons_st(j) + (1. - cons_st(j)) * (1. - exp(-1. / (365. * cons_tau)))
      end subroutine cn_dyn_day

      subroutine wlyr_write (j)
      !! jrc20261203b diagnostic: daily soil water above wilting point (st, mm) and root uptake (mm, all plants)
      !! for every layer, written after plant growth (hru_control). Layer bottoms (mm) in the header.
      use soil_module
      use plant_module
      use time_module
      integer, intent (in) :: j
      integer :: k, ipl
      real :: up(soil(j)%nly)
      if (wlyr_unit == 0) then
        open (newunit=wlyr_unit, file="hru_wlyr_day.txt", recl=8000)
        write (wlyr_unit,'(a,50f9.1)') "layer_bottom_mm ", (soil(j)%phys(k)%d, k = 1, soil(j)%nly)
        write (wlyr_unit,'(a,50f9.2)') "fc_mm           ", (soil(j)%phys(k)%fc, k = 1, soil(j)%nly)
        write (wlyr_unit,'(a)') "yr day hru st(1..nly) uptake(1..nly)"
      end if
      up = 0.
      do ipl = 1, pcom(j)%npl
        if (allocated(pcom(j)%plcur(ipl)%uptake)) up = up + pcom(j)%plcur(ipl)%uptake(1:soil(j)%nly)
      end do
      write (wlyr_unit,'(i5,i4,i6,100f9.3)') time%yrc, time%day, j, (soil(j)%phys(k)%st, k = 1, soil(j)%nly), up
      end subroutine wlyr_write

      end module hydro_opts_module
