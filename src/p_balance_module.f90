      module p_balance_module
!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    Per-layer and profile soil phosphorus budget (kg P/ha) for every HRU.
!!
!!    Control volume = the soil layers:
!!      mineral P   : mp%wsol + mp%lab + mp%act + mp%sta
!!      organic P   : hact, hsta, hs, hp, microb, meta, str, man, water
!!                    (lig and nonlig are sub-pools of str and are NOT added again;
!!                     tot and seq are diagnostic sums and are NOT added)
!!      residue P   : soil1%pl(ipl)%rsd(ly) (abg + blg) for every plant
!!    Surface residue (pl_mass%abg_rsd) and living plants are OUTSIDE the volume.
!!
!!    Every flux is booked by the routine that moves the P (see pbal_add calls).
!!    resid = dS - (inputs - outputs) per layer; it holds what is not instrumented:
!!    plant residue returns (root death, kill, harvest, senescence), burning,
!!    wetland seepage, septic biozone, and numerical clipping in the source code.
!!
!!    Output (comma separated), controlled by the nutrient balance print codes
!!    (print.prt, row hru_nb: d / y / a):
!!      hru_pbal_lyr_day.txt  hru_pbal_lyr_yr.txt  hru_pbal_lyr_sim.txt
!!      hru_pbal_day.txt      hru_pbal_yr.txt      hru_pbal_sim.txt

      implicit none

      integer, parameter :: pb_sbeg     = 1    !kg/ha |layer P storage at start of period
      integer, parameter :: pb_send     = 2    !kg/ha |layer P storage at end of period
      integer, parameter :: pb_fert_min = 3    !kg/ha |mineral fertilizer + manure P to labile
      integer, parameter :: pb_fert_org = 4    !kg/ha |organic fertilizer + manure P to organic pools
      integer, parameter :: pb_srsd_in  = 5    !kg/ha |surface residue P entering layer 1
      integer, parameter :: pb_runon    = 6    !kg/ha |run-on soluble P from upslope (layer 1)
      integer, parameter :: pb_gw_in    = 7    !kg/ha |soluble P from gwflow aquifer / pumping
      integer, parameter :: pb_till_mix = 8    !kg/ha |net P moved into layer by tillage and biomixing
      integer, parameter :: pb_perc_in  = 9    !kg/ha |labile P leached in from layer above
      integer, parameter :: pb_mineral  = 10   !kg/ha |gross organic -> labile (internal)
      integer, parameter :: pb_immob    = 11   !kg/ha |labile -> organic (internal)
      integer, parameter :: pb_lab_act  = 12   !kg/ha |net labile -> active mineral (internal)
      integer, parameter :: pb_act_sta  = 13   !kg/ha |net active -> stable mineral (internal)
      integer, parameter :: pb_uptake   = 14   !kg/ha |plant uptake from labile
      integer, parameter :: pb_perc_out = 15   !kg/ha |labile P leached out of the layer bottom
      integer, parameter :: pb_lat      = 16   !kg/ha |dissolved P in lateral flow
      integer, parameter :: pb_tile     = 17   !kg/ha |dissolved P in tile flow
      integer, parameter :: pb_surq     = 18   !kg/ha |dissolved P in surface runoff (layer 1)
      integer, parameter :: pb_sed_org  = 19   !kg/ha |organic P eroded with sediment (layer 1)
      integer, parameter :: pb_sed_min  = 20   !kg/ha |mineral P eroded with sediment (layer 1)
      integer, parameter :: pb_resid    = 21   !kg/ha |dS - (in - out): not instrumented
      integer, parameter :: pb_nlf      = 21

      integer, parameter :: pp_lat_orgp = 1    !kg/ha |lateral organic P (lat_orgp x latq), not drawn from soil
      integer, parameter :: pp_bmp_part = 2    !kg/ha |particulate P removed by filter strip / waterway / fixed BMP
      integer, parameter :: pp_bmp_sol  = 3    !kg/ha |soluble P removed by filter strip / waterway / fixed BMP
      integer, parameter :: pb_npf      = 3

      character(len=12), dimension(pb_nlf), parameter :: pb_lname = [character(len=12) :: &
        "s_beg", "s_end", "fert_min", "fert_org", "srsd_in", "runon", "gw_in", "till_mix", &
        "perc_in", "mineral", "immob", "lab_act", "act_sta", "uptake", "perc_out", "lat", &
        "tile", "surq", "sed_org", "sed_min", "resid"]
      character(len=12), dimension(pb_npf), parameter :: pb_pname = [character(len=12) :: &
        "lat_orgp_ext", "bmp_trap_par", "bmp_trap_sol"]

      real, dimension(:,:,:), allocatable :: pbd, pby, pbs    !(field, layer, hru) day / year / sim
      real, dimension(:,:), allocatable :: ppd, ppy, pps      !(field, hru)        day / year / sim
      logical, dimension(:), allocatable :: py_new, ps_new    !first day of the year / sim period
      real, dimension(:), allocatable :: mix_tmp              !layer storage before a mixing event
      real, dimension(:), allocatable :: lat_solp_kgha        !(hru) dissolved P in lateral flow today, kg/ha
!!    yearly sustainability-metric file hru_metrics_yr.csv (one row per HRU per year)
      integer, parameter :: mt_nsurf = 1, mt_nsub = 2, mt_psurf = 3, mt_psub = 4, mt_bio = 5, mt_harv = 6, mt_n2o = 7, mt_n = 7
      real, dimension(:,:), allocatable :: met              !(field, hru) accumulators for the current year
      integer :: iu_met = 0
      real :: met_soc_dep = 300.                             !mm |depth for sequestered SOC
      integer :: pb_mxly = 0
      integer :: pb_nyr = 0                                   !years accumulated in the sim totals
      integer :: iu_ld = 0, iu_ly = 0, iu_ls = 0, iu_pd = 0, iu_py = 0, iu_ps = 0

!!    ===================== NITROGEN (same control volume) =====================
!!    storage = mn%no3 + mn%nh4 + organic N (hact, hsta, hs, hp, microb, meta, str, man,
!!    water) + soil residue N; surface residue and plants outside.
!!    cbn_err = storage change made by cbn_zhang2 other than denitrification, i.e. the
!!    CENTURY routine's internal N non-closure (mineral side updated from rnmn, organic
!!    side from nut_np_flow, plus floors/clamps). resid excludes it.
      integer, parameter :: nb_sbeg     = 1    !kg/ha |layer N storage at start of period
      integer, parameter :: nb_send     = 2    !kg/ha |layer N storage at end of period
      integer, parameter :: nb_fert_min = 3    !kg/ha |mineral fertilizer + manure N (NO3 + NH4)
      integer, parameter :: nb_fert_org = 4    !kg/ha |organic fertilizer + manure N
      integer, parameter :: nb_srsd_in  = 5    !kg/ha |surface residue N entering layer 1
      integer, parameter :: nb_atmo     = 6    !kg/ha |atmospheric NO3 + NH4 deposition (layer 1)
      integer, parameter :: nb_gw_in    = 7    !kg/ha |NO3 from gwflow aquifer
      integer, parameter :: nb_till_mix = 8    !kg/ha |net N moved into layer by tillage / biomixing
      integer, parameter :: nb_perc_in  = 9    !kg/ha |NO3 leached in from layer above
      integer, parameter :: nb_mineral  = 10   !kg/ha |gross organic -> mineral N (CENTURY mnr, internal)
      integer, parameter :: nb_immob    = 11   !kg/ha |mineral -> organic N (CENTURY imm, internal)
      integer, parameter :: nb_nitrif   = 12   !kg/ha |NH4 -> NO3 (internal)
      integer, parameter :: nb_uptake   = 13   !kg/ha |plant uptake of NO3
      integer, parameter :: nb_volat    = 14   !kg/ha |NH3 volatilization
      integer, parameter :: nb_denit    = 15   !kg/ha |denitrification
      integer, parameter :: nb_perc_out = 16   !kg/ha |NO3 leached out of the layer bottom
      integer, parameter :: nb_lat      = 17   !kg/ha |NO3 in lateral flow
      integer, parameter :: nb_tile     = 18   !kg/ha |NO3 in tile flow
      integer, parameter :: nb_surq     = 19   !kg/ha |NO3 in surface runoff (layer 1)
      integer, parameter :: nb_sed_org  = 20   !kg/ha |soil organic N removed with sediment (layer 1)
      integer, parameter :: nb_cbn_err  = 21   !kg/ha |cbn_zhang2 internal non-closure (+ = N created)
      integer, parameter :: nb_resid    = 22   !kg/ha |dS - (in - out + cbn_err): not instrumented
      integer, parameter :: nb_no3_end  = 23   !kg/ha |NO3 in layer at end of period (state)
      integer, parameter :: nb_nh4_end  = 24   !kg/ha |NH4 in layer at end of period (state)
      integer, parameter :: nb_n2o_nit  = 25   !kg/ha |N2O-N emitted from nitrification (loss; n2o_nit_opt)
      integer, parameter :: nb_nlf      = 25
      integer, parameter :: np_fixn     = 1    !kg/ha |N fixed by legumes (to plant, info only)
      integer, parameter :: np_lat_orgn = 2    !kg/ha |lateral organic N (lat_orgn x latq), not drawn from soil
      integer, parameter :: np_sedorgn_rep = 3 !kg/ha |sedorgn as reported by nut_orgnc2 (incl. surface residue)
      integer, parameter :: np_n2o      = 4    !kg/ha |N2O-N from denitrification (part of denit)
      integer, parameter :: np_n2o_tot  = 5    !kg/ha |total N2O-N = denitrification + nitrification
      integer, parameter :: nb_npf      = 5
      character(len=12), dimension(nb_nlf), parameter :: nb_lname = [character(len=12) :: &
        "s_beg", "s_end", "fert_min", "fert_org", "srsd_in", "atmo", "gw_in", "till_mix", &
        "perc_in", "mineral", "immob", "nitrif", "uptake", "volat", "denit", "perc_out", "lat", &
        "tile", "surq", "sed_org", "cbn_err", "resid", "no3_end", "nh4_end", "n2o_nit"]
      character(len=12), dimension(nb_npf), parameter :: nb_pname = [character(len=12) :: &
        "fixn", "lat_orgn_ext", "sedorgn_rep", "n2o_den", "n2o_tot"]
      real, dimension(:,:,:), allocatable :: nbd, nby, nbs
      real, dimension(:,:), allocatable :: npd, npy, nps
      logical, dimension(:), allocatable :: ny_new, ns_new
      real, dimension(:), allocatable :: nmix_tmp, nbr_tmp, nmark_tmp
      integer :: iu_nld = 0, iu_nly = 0, iu_nls = 0, iu_npd = 0, iu_npy = 0, iu_nps = 0

      contains

!!    -------------------------------------------------------------------
      subroutine pbal_alloc
        use soil_module
        integer :: nh
        if (allocated(pbd)) return
        nh = size(soil)
        if (nh < 1) return
        pb_mxly = maxval(soil(:)%nly)
        allocate (pbd(pb_nlf, pb_mxly, nh), source = 0.)
        allocate (pby(pb_nlf, pb_mxly, nh), source = 0.)
        allocate (pbs(pb_nlf, pb_mxly, nh), source = 0.)
        allocate (ppd(pb_npf, nh), source = 0.)
        allocate (ppy(pb_npf, nh), source = 0.)
        allocate (pps(pb_npf, nh), source = 0.)
        allocate (py_new(nh), source = .true.)
        allocate (ps_new(nh), source = .true.)
        allocate (mix_tmp(pb_mxly), source = 0.)
        allocate (lat_solp_kgha(nh), source = 0.)
        allocate (met(mt_n, nh), source = 0.)
        allocate (nbd(nb_nlf, pb_mxly, nh), source = 0.)
        allocate (nby(nb_nlf, pb_mxly, nh), source = 0.)
        allocate (nbs(nb_nlf, pb_mxly, nh), source = 0.)
        allocate (npd(nb_npf, nh), source = 0.)
        allocate (npy(nb_npf, nh), source = 0.)
        allocate (nps(nb_npf, nh), source = 0.)
        allocate (ny_new(nh), source = .true.)
        allocate (ns_new(nh), source = .true.)
        allocate (nmix_tmp(pb_mxly), source = 0.)
        allocate (nbr_tmp(pb_mxly), source = 0.)
        allocate (nmark_tmp(pb_mxly), source = 0.)
      end subroutine pbal_alloc

!!    -------------------------------------------------------------------
!!    add a layer flux (safe to call before allocation or out of range)
      subroutine pbal_add (j, ly, ifld, val)
        integer, intent (in) :: j, ly, ifld
        real, intent (in) :: val
        if (.not. allocated(pbd)) return
        if (j < 1 .or. j > size(pbd,3)) return
        if (ly < 1 .or. ly > pb_mxly) return
        pbd(ifld, ly, j) = pbd(ifld, ly, j) + val
      end subroutine pbal_add

!!    add a profile-only term
      subroutine pbal_add_prof (j, ifld, val)
        integer, intent (in) :: j, ifld
        real, intent (in) :: val
        if (.not. allocated(ppd)) return
        if (j < 1 .or. j > size(ppd,2)) return
        ppd(ifld, j) = ppd(ifld, j) + val
      end subroutine pbal_add_prof

!!    -------------------------------------------------------------------
!!    total P in the control volume of one layer
      real function pbal_stor (j, ly)
        use organic_mineral_mass_module
        use plant_module, only : pcom
        integer, intent (in) :: j, ly
        integer :: ipl
        real :: s
        s = soil1(j)%mp(ly)%wsol + soil1(j)%mp(ly)%lab + soil1(j)%mp(ly)%act + soil1(j)%mp(ly)%sta
        if (allocated(soil1(j)%hact))   s = s + soil1(j)%hact(ly)%p
        if (allocated(soil1(j)%hsta))   s = s + soil1(j)%hsta(ly)%p
        if (allocated(soil1(j)%hs))     s = s + soil1(j)%hs(ly)%p
        if (allocated(soil1(j)%hp))     s = s + soil1(j)%hp(ly)%p
        if (allocated(soil1(j)%microb)) s = s + soil1(j)%microb(ly)%p
        if (allocated(soil1(j)%meta))   s = s + soil1(j)%meta(ly)%p
        if (allocated(soil1(j)%str))    s = s + soil1(j)%str(ly)%p
        if (allocated(soil1(j)%man))    s = s + soil1(j)%man(ly)%p
        if (allocated(soil1(j)%water))  s = s + soil1(j)%water(ly)%p
        if (allocated(soil1(j)%pl)) then
          do ipl = 1, min(size(soil1(j)%pl), pcom(j)%npl)
            if (allocated(soil1(j)%pl(ipl)%rsd)) then
              s = s + soil1(j)%pl(ipl)%rsd(ly)%abg%p + soil1(j)%pl(ipl)%rsd(ly)%blg%p
            end if
          end do
        end if
        pbal_stor = s
      end function pbal_stor

!!    -------------------------------------------------------------------
!!    called once per HRU per day before any process (hru_control)
      subroutine pbal_day_start (j)
        use soil_module
        integer, intent (in) :: j
        integer :: ly
        call pbal_alloc
        if (.not. allocated(pbd)) return
        pbd(:, :, j) = 0.
        ppd(:, j) = 0.
        lat_solp_kgha(j) = 0.
        do ly = 1, soil(j)%nly
          pbd(pb_sbeg, ly, j) = pbal_stor(j, ly)
        end do
        nbd(:, :, j) = 0.
        npd(:, j) = 0.
        do ly = 1, soil(j)%nly
          nbd(nb_sbeg, ly, j) = nbal_stor(j, ly)
        end do
      end subroutine pbal_day_start

!!    tillage / biomixing bracket: book the redistribution as till_mix
      subroutine pbal_mix_begin (j)
        use soil_module
        integer, intent (in) :: j
        integer :: ly
        if (.not. allocated(pbd)) return
        do ly = 1, soil(j)%nly
          mix_tmp(ly) = pbal_stor(j, ly)
          nmix_tmp(ly) = nbal_stor(j, ly)
        end do
      end subroutine pbal_mix_begin

      subroutine pbal_mix_end (j)
        use soil_module
        integer, intent (in) :: j
        integer :: ly
        if (.not. allocated(pbd)) return
        do ly = 1, soil(j)%nly
          call pbal_add (j, ly, pb_till_mix, pbal_stor(j, ly) - mix_tmp(ly))
          call nbal_add (j, ly, nb_till_mix, nbal_stor(j, ly) - nmix_tmp(ly))
        end do
      end subroutine pbal_mix_end

!!    -------------------------------------------------------------------
!!    called once per HRU per day after all processes (end of hru_control)
      subroutine pbal_day_end (j)
        use soil_module
        use basin_module, only : pco
        use time_module
        integer, intent (in) :: j
        integer :: ly
        real :: ds, net

        if (.not. allocated(pbd)) return
        call nbal_day_end (j)
        do ly = 1, soil(j)%nly
          pbd(pb_send, ly, j) = pbal_stor(j, ly)
          ds = pbd(pb_send, ly, j) - pbd(pb_sbeg, ly, j)
          net = pbd(pb_fert_min, ly, j) + pbd(pb_fert_org, ly, j) + pbd(pb_srsd_in, ly, j)   &
              + pbd(pb_runon, ly, j) + pbd(pb_gw_in, ly, j) + pbd(pb_till_mix, ly, j)       &
              + pbd(pb_perc_in, ly, j)                                                      &
              - pbd(pb_uptake, ly, j) - pbd(pb_perc_out, ly, j) - pbd(pb_lat, ly, j)        &
              - pbd(pb_tile, ly, j) - pbd(pb_surq, ly, j) - pbd(pb_sed_org, ly, j)          &
              - pbd(pb_sed_min, ly, j)
          pbd(pb_resid, ly, j) = ds - net
        end do

        call met_day (j)

        if (time%yrs <= pco%nyskip) return

        !! daily output
        if (pco%nb_hru%d == "y") call pbal_write (j, 1, pbd(:,:,j), ppd(:,j))

        !! yearly accumulation
        call pbal_accum (j, pby(:,:,j), ppy(:,j), py_new(j))
        call pbal_accum (j, pbs(:,:,j), pps(:,j), ps_new(j))

        if (time%end_yr == 1) then
          if (j == 1) pb_nyr = pb_nyr + 1
          if (pco%nb_hru%y == "y") call pbal_write (j, 2, pby(:,:,j), ppy(:,j))
          py_new(j) = .true.
        end if
        if (time%end_sim == 1 .and. pco%nb_hru%a == "y") then
          call pbal_write (j, 3, pbs(:,:,j), pps(:,j))
        end if
      end subroutine pbal_day_end

!!    sum a day into a period: storages keep first s_beg / last s_end, fluxes add
      subroutine pbal_accum (j, acc_l, acc_p, first)
        use soil_module
        integer, intent (in) :: j
        real, dimension(:,:), intent (inout) :: acc_l
        real, dimension(:), intent (inout) :: acc_p
        logical, intent (inout) :: first
        integer :: ly
        if (first) then
          acc_l = 0.
          acc_p = 0.
          do ly = 1, soil(j)%nly
            acc_l(pb_sbeg, ly) = pbd(pb_sbeg, ly, j)
          end do
          first = .false.
        end if
        do ly = 1, soil(j)%nly
          acc_l(pb_fert_min:pb_resid, ly) = acc_l(pb_fert_min:pb_resid, ly) + pbd(pb_fert_min:pb_resid, ly, j)
          acc_l(pb_send, ly) = pbd(pb_send, ly, j)
        end do
        acc_p = acc_p + ppd(:, j)
      end subroutine pbal_accum

!!    -------------------------------------------------------------------
!!    iper: 1 = day, 2 = year, 3 = simulation total
      subroutine pbal_write (j, iper, vl, vp)
        use soil_module
        use hru_module, only : hru
        use hydrograph_module, only : ob
        use time_module
        integer, intent (in) :: j, iper
        real, dimension(:,:), intent (in) :: vl
        real, dimension(:), intent (in) :: vp
        integer :: ly, iul, iup
        real, dimension(pb_nlf) :: prof
        character(len=16) :: nm

        call pbal_open (iper, iul, iup)
        nm = ob(hru(j)%obj_no)%name

        prof = 0.
        do ly = 1, soil(j)%nly
          write (iul, '(i5,",",i3,",",i3,",",i5,",",i7,",",a,",",i3,",",f9.1,",",*(es13.5e2,:,","))')  &
            time%day, time%mo, time%day_mo, time%yrc, j, trim(nm), ly, soil(j)%phys(ly)%d,             &
            vl(1:pb_nlf, ly)
          prof = prof + vl(1:pb_nlf, ly)
        end do
        !! perc_in / perc_out between layers cancel in the profile: keep only bottom loss
        prof(pb_perc_in) = 0.
        prof(pb_perc_out) = vl(pb_perc_out, soil(j)%nly)
        prof(pb_till_mix) = sum(vl(pb_till_mix, 1:soil(j)%nly))
        write (iup, '(i5,",",i3,",",i3,",",i5,",",i7,",",a,",",i5,",",*(es13.5e2,:,","))')            &
          time%day, time%mo, time%day_mo, time%yrc, j, trim(nm), pb_nyr, prof, vp(1:pb_npf)
      end subroutine pbal_write

      subroutine pbal_open (iper, iul, iup)
        integer, intent (in) :: iper
        integer, intent (out) :: iul, iup
        character(len=4), dimension(3), parameter :: sfx = ["day ", "yr  ", "sim "]
        integer :: k
        select case (iper)
        case (1)
          iul = iu_ld; iup = iu_pd
        case (2)
          iul = iu_ly; iup = iu_py
        case default
          iul = iu_ls; iup = iu_ps
        end select
        if (iul /= 0) return

        open (newunit=iul, file="hru_pbal_lyr_"//trim(sfx(iper))//".txt", recl=1500)
        write (iul, '(a)', advance="no") "jday,mon,day,yr,unit,name,layer,depth_mm"
        do k = 1, pb_nlf
          write (iul, '(a)', advance="no") ","//trim(pb_lname(k))
        end do
        write (iul, '(a)') ""
        open (newunit=iup, file="hru_pbal_"//trim(sfx(iper))//".txt", recl=1500)
        write (iup, '(a)', advance="no") "jday,mon,day,yr,unit,name,nyrs"
        do k = 1, pb_nlf
          write (iup, '(a)', advance="no") ","//trim(pb_lname(k))
        end do
        do k = 1, pb_npf
          write (iup, '(a)', advance="no") ","//trim(pb_pname(k))
        end do
        write (iup, '(a)') ""

        select case (iper)
        case (1)
          iu_ld = iul; iu_pd = iup
        case (2)
          iu_ly = iul; iu_py = iup
        case default
          iu_ls = iul; iu_ps = iup
        end select
      end subroutine pbal_open

!!    =========================== NITROGEN ROUTINES ===========================
      subroutine nbal_add (j, ly, ifld, val)
        integer, intent (in) :: j, ly, ifld
        real, intent (in) :: val
        if (.not. allocated(nbd)) return
        if (j < 1 .or. j > size(nbd,3)) return
        if (ly < 1 .or. ly > pb_mxly) return
        nbd(ifld, ly, j) = nbd(ifld, ly, j) + val
      end subroutine nbal_add

      subroutine nbal_add_prof (j, ifld, val)
        integer, intent (in) :: j, ifld
        real, intent (in) :: val
        if (.not. allocated(npd)) return
        if (j < 1 .or. j > size(npd,2)) return
        npd(ifld, j) = npd(ifld, j) + val
      end subroutine nbal_add_prof

      real function nbal_stor (j, ly)
        use organic_mineral_mass_module
        use plant_module, only : pcom
        integer, intent (in) :: j, ly
        integer :: ipl
        real :: s
        s = soil1(j)%mn(ly)%no3 + soil1(j)%mn(ly)%nh4
        if (allocated(soil1(j)%hact))   s = s + soil1(j)%hact(ly)%n
        if (allocated(soil1(j)%hsta))   s = s + soil1(j)%hsta(ly)%n
        if (allocated(soil1(j)%hs))     s = s + soil1(j)%hs(ly)%n
        if (allocated(soil1(j)%hp))     s = s + soil1(j)%hp(ly)%n
        if (allocated(soil1(j)%microb)) s = s + soil1(j)%microb(ly)%n
        if (allocated(soil1(j)%meta))   s = s + soil1(j)%meta(ly)%n
        if (allocated(soil1(j)%str))    s = s + soil1(j)%str(ly)%n
        if (allocated(soil1(j)%man))    s = s + soil1(j)%man(ly)%n
        if (allocated(soil1(j)%water))  s = s + soil1(j)%water(ly)%n
        if (allocated(soil1(j)%pl)) then
          do ipl = 1, min(size(soil1(j)%pl), pcom(j)%npl)
            if (allocated(soil1(j)%pl(ipl)%rsd)) then
              s = s + soil1(j)%pl(ipl)%rsd(ly)%abg%n + soil1(j)%pl(ipl)%rsd(ly)%blg%n
            end if
          end do
        end if
        nbal_stor = s
      end function nbal_stor

!!    bracket a routine: book (storage after - before - expected) per layer to field ifld
!!    with sign sgn (sgn = -1 for a loss field, +1 for a gain / error field)
      subroutine nbal_bracket_begin (j)
        use soil_module
        integer, intent (in) :: j
        integer :: ly
        if (.not. allocated(nbd)) return
        do ly = 1, soil(j)%nly
          nbr_tmp(ly) = nbal_stor(j, ly)
        end do
      end subroutine nbal_bracket_begin

      subroutine nbal_bracket_end (j, ifld, sgn, iexcl)
        use soil_module
        integer, intent (in) :: j, ifld, iexcl
        real, intent (in) :: sgn
        integer :: ly
        real :: dsl
        if (.not. allocated(nbd)) return
        do ly = 1, soil(j)%nly
          dsl = nbal_stor(j, ly) - nbr_tmp(ly)
          !! iexcl > 0: remove a flux already booked inside the bracket (e.g. denit)
          if (iexcl > 0) dsl = dsl + nbd(iexcl, ly, j) - nmark_tmp(ly)
          call nbal_add (j, ly, ifld, sgn * dsl)
        end do
      end subroutine nbal_bracket_end

!!    remember a field's value before a bracketed routine adds to it
      subroutine nbal_mark (j, ifld)
        use soil_module
        integer, intent (in) :: j, ifld
        integer :: ly
        if (.not. allocated(nbd)) return
        do ly = 1, soil(j)%nly
          nmark_tmp(ly) = nbd(ifld, ly, j)
        end do
      end subroutine nbal_mark

      subroutine nbal_day_end (j)
        use soil_module
        use organic_mineral_mass_module
        use basin_module, only : pco
        use time_module
        integer, intent (in) :: j
        integer :: ly
        real :: ds, net
        if (.not. allocated(nbd)) return
        do ly = 1, soil(j)%nly
          nbd(nb_send, ly, j) = nbal_stor(j, ly)
          ds = nbd(nb_send, ly, j) - nbd(nb_sbeg, ly, j)
          net = nbd(nb_fert_min, ly, j) + nbd(nb_fert_org, ly, j) + nbd(nb_srsd_in, ly, j)   &
              + nbd(nb_atmo, ly, j) + nbd(nb_gw_in, ly, j) + nbd(nb_till_mix, ly, j)        &
              + nbd(nb_perc_in, ly, j) + nbd(nb_cbn_err, ly, j)                             &
              - nbd(nb_uptake, ly, j) - nbd(nb_volat, ly, j) - nbd(nb_denit, ly, j)         &
              - nbd(nb_perc_out, ly, j) - nbd(nb_lat, ly, j) - nbd(nb_tile, ly, j)          &
              - nbd(nb_surq, ly, j) - nbd(nb_sed_org, ly, j) - nbd(nb_n2o_nit, ly, j)
          nbd(nb_resid, ly, j) = ds - net
          nbd(nb_no3_end, ly, j) = soil1(j)%mn(ly)%no3
          nbd(nb_nh4_end, ly, j) = soil1(j)%mn(ly)%nh4
        end do
        if (time%yrs <= pco%nyskip) return
        if (pco%nb_hru%d == "y") call nbal_write (j, 1, nbd(:,:,j), npd(:,j))
        call nbal_accum (j, nby(:,:,j), npy(:,j), ny_new(j))
        call nbal_accum (j, nbs(:,:,j), nps(:,j), ns_new(j))
        if (time%end_yr == 1) then
          if (pco%nb_hru%y == "y") call nbal_write (j, 2, nby(:,:,j), npy(:,j))
          ny_new(j) = .true.
        end if
        if (time%end_sim == 1 .and. pco%nb_hru%a == "y") call nbal_write (j, 3, nbs(:,:,j), nps(:,j))
      end subroutine nbal_day_end

      subroutine nbal_accum (j, acc_l, acc_p, first)
        use soil_module
        integer, intent (in) :: j
        real, dimension(:,:), intent (inout) :: acc_l
        real, dimension(:), intent (inout) :: acc_p
        logical, intent (inout) :: first
        integer :: ly
        if (first) then
          acc_l = 0.
          acc_p = 0.
          do ly = 1, soil(j)%nly
            acc_l(nb_sbeg, ly) = nbd(nb_sbeg, ly, j)
          end do
          first = .false.
        end if
        do ly = 1, soil(j)%nly
          acc_l(nb_fert_min:nb_resid, ly) = acc_l(nb_fert_min:nb_resid, ly) + nbd(nb_fert_min:nb_resid, ly, j)
          acc_l(nb_send, ly) = nbd(nb_send, ly, j)
          acc_l(nb_no3_end:nb_nh4_end, ly) = nbd(nb_no3_end:nb_nh4_end, ly, j)
          acc_l(nb_n2o_nit, ly) = acc_l(nb_n2o_nit, ly) + nbd(nb_n2o_nit, ly, j)
        end do
        acc_p = acc_p + npd(:, j)
      end subroutine nbal_accum

      subroutine nbal_write (j, iper, vl, vp)
        use soil_module
        use hru_module, only : hru
        use hydrograph_module, only : ob
        use time_module
        integer, intent (in) :: j, iper
        real, dimension(:,:), intent (in) :: vl
        real, dimension(:), intent (in) :: vp
        integer :: ly, iul, iup, k
        real, dimension(nb_nlf) :: prof
        character(len=16) :: nm
        character(len=4), dimension(3), parameter :: sfx = ["day ", "yr  ", "sim "]
        select case (iper)
        case (1)
          iul = iu_nld; iup = iu_npd
        case (2)
          iul = iu_nly; iup = iu_npy
        case default
          iul = iu_nls; iup = iu_nps
        end select
        if (iul == 0) then
          open (newunit=iul, file="hru_nbal_lyr_"//trim(sfx(iper))//".txt", recl=1600)
          write (iul, '(a)', advance="no") "jday,mon,day,yr,unit,name,layer,depth_mm"
          do k = 1, nb_nlf
            write (iul, '(a)', advance="no") ","//trim(nb_lname(k))
          end do
          write (iul, '(a)') ""
          open (newunit=iup, file="hru_nbal_"//trim(sfx(iper))//".txt", recl=1600)
          write (iup, '(a)', advance="no") "jday,mon,day,yr,unit,name"
          do k = 1, nb_nlf
            write (iup, '(a)', advance="no") ","//trim(nb_lname(k))
          end do
          do k = 1, nb_npf
            write (iup, '(a)', advance="no") ","//trim(nb_pname(k))
          end do
          write (iup, '(a)') ""
          select case (iper)
          case (1)
            iu_nld = iul; iu_npd = iup
          case (2)
            iu_nly = iul; iu_npy = iup
          case default
            iu_nls = iul; iu_nps = iup
          end select
        end if
        nm = ob(hru(j)%obj_no)%name
        prof = 0.
        do ly = 1, soil(j)%nly
          write (iul, '(i5,",",i3,",",i3,",",i5,",",i7,",",a,",",i3,",",f9.1,",",*(es13.5e2,:,","))')  &
            time%day, time%mo, time%day_mo, time%yrc, j, trim(nm), ly, soil(j)%phys(ly)%d, vl(1:nb_nlf, ly)
          prof = prof + vl(1:nb_nlf, ly)
        end do
        prof(nb_perc_in) = 0.
        prof(nb_perc_out) = vl(nb_perc_out, soil(j)%nly)
        write (iup, '(i5,",",i3,",",i3,",",i5,",",i7,",",a,",",*(es13.5e2,:,","))')                   &
          time%day, time%mo, time%day_mo, time%yrc, j, trim(nm), prof, vp(1:nb_npf)
      end subroutine nbal_write

!!    =================== YEARLY SUSTAINABILITY METRICS ===================
!!    hru_metrics_yr.csv columns (kg/ha unless noted; losses are what leaves the soil, before
!!    any edge-of-field BMP trapping):
!!      seq_soc_300mm  Mg C/ha  microbial + slow + passive C, 0-300 mm, end of year
!!      n_surf_loss    NO3 in surface runoff + organic N on sediment (as reported, incl. surface residue)
!!      n_subsurf_loss NO3 in tile + lateral flow + leaching past the profile + lateral organic N
!!      p_surf_loss    dissolved P in surface runoff + organic and mineral P on sediment
!!      p_subsurf_loss dissolved P in tile + lateral flow + leaching past the profile + lateral organic P
!!      biomass_total  dry matter produced by all plants during the year (above + below ground)
!!      biomass_harv   dry matter removed by harvest operations (grain, forage, tuber) during the year
!!      n2o_n          N2O-N emitted (nitrification + denitrification; 0 unless an N2O option is on)
      subroutine met_add (j, ifld, val)
        integer, intent (in) :: j, ifld
        real, intent (in) :: val
        if (.not. allocated(met)) return
        if (j < 1 .or. j > size(met,2)) return
        met(ifld, j) = met(ifld, j) + val
      end subroutine met_add

      subroutine met_day (j)
        use soil_module
        use organic_mineral_mass_module
        use hru_module, only : hru
        use hydrograph_module, only : ob
        use basin_module, only : pco
        use time_module
        integer, intent (in) :: j
        integer :: ly, nly
        real :: top, bot, fr, soc
        character(len=16) :: nm
        if (.not. allocated(met)) return
        nly = soil(j)%nly
        met(mt_nsurf, j) = met(mt_nsurf, j) + nbd(nb_surq, 1, j) + npd(np_sedorgn_rep, j)
        met(mt_nsub, j) = met(mt_nsub, j) + sum(nbd(nb_lat, 1:nly, j)) + sum(nbd(nb_tile, 1:nly, j))  &
                        + nbd(nb_perc_out, nly, j) + npd(np_lat_orgn, j)
        met(mt_psurf, j) = met(mt_psurf, j) + pbd(pb_surq, 1, j) + pbd(pb_sed_org, 1, j) + pbd(pb_sed_min, 1, j)
        met(mt_psub, j) = met(mt_psub, j) + sum(pbd(pb_lat, 1:nly, j)) + sum(pbd(pb_tile, 1:nly, j))  &
                        + pbd(pb_perc_out, nly, j) + ppd(pp_lat_orgp, j)
        met(mt_n2o, j) = met(mt_n2o, j) + npd(np_n2o_tot, j)
        if (time%end_yr /= 1) return
        if (time%yrs > pco%nyskip) then
          soc = 0.
          do ly = 1, nly
            top = 0.
            if (ly > 1) top = soil(j)%phys(ly-1)%d
            bot = soil(j)%phys(ly)%d
            if (bot <= top) cycle
            fr = max(0., min(bot, met_soc_dep) - top) / (bot - top)
            if (fr <= 0.) exit
            soc = soc + fr * (soil1(j)%microb(ly)%c + soil1(j)%hs(ly)%c + soil1(j)%hp(ly)%c)
          end do
          if (iu_met == 0) then
            open (newunit=iu_met, file="hru_metrics_yr.csv", recl=800)
            write (iu_met, '(a)') "year,unit,name,seq_soc_300mm_Mg_ha,n_surf_loss_kg_ha,n_subsurf_loss_kg_ha," //  &
                                  "p_surf_loss_kg_ha,p_subsurf_loss_kg_ha,biomass_total_kg_ha,biomass_harv_kg_ha,n2o_n_kg_ha"
          end if
          nm = ob(hru(j)%obj_no)%name
          write (iu_met, '(i5,",",i7,",",a,",",f10.3,7(",",es13.5e2))') time%yrc, j, trim(nm), soc / 1000.,  &
                met(mt_nsurf,j), met(mt_nsub,j), met(mt_psurf,j), met(mt_psub,j), met(mt_bio,j), met(mt_harv,j),  &
                met(mt_n2o,j)
        end if
        met(:, j) = 0.
      end subroutine met_day

      end module p_balance_module
