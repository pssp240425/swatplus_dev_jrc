      module n_opts_module
!!    optional nitrogen-cycle switches, read from nitrogen.bsn (see n_opts_read)
      implicit none
      !! denitrification
      !!  0 (default) = unchanged. CENTURY: triggered when the CENTURY water factor
      !!                org_con%sut (capped at 1.0) >= sdnco, so it never fires with
      !!                sdnco > 1; rate uses organic C / 100.
      !!                Static model: uncapped SWAT2012 water factor; rate uses C / 100.
      !!  1 = SWAT-C / SWAT2012 trigger: water factor 0.1 + 0.9*sqrt(st/fc), not capped
      !!      at 1 (st/fc > 1 above field capacity); rate unchanged (C / 100)
      !!  2 = option 1 + SWAT-C / SWAT2012 rate: 1 - exp(-cdn * cdg * orgC%), orgC in percent
      !!  3 = DayCent (Parton et al. 1996; Del Grosso et al. 2000) as ported in SWAT-C
      !!      (ndenit_daycent): min(NO3 limit, respiration limit) x arctangent WFPS
      !!      response; CENTURY (cswat = 2) only. Static model treats 3 as 0.
      !!  4 = Parton et al. (1996) / Wagena et al. (2017) rate as in SWAT-C (denit_method 2):
      !!      min(NO3 term, respiration term) x texture-specific WFPS curve x temperature x pH;
      !!      CENTURY only. The NO3 term uses the published 11000 + 40000*atan(...)/pi form
      !!      (SWAT-C source has "+" in place of "*", which makes it nearly constant).
      integer :: denit_opt = 0
      !! N2O from denitrification (nitrogen.bsn 4th value)
      !!  0 (default) = follows denit_opt: 3 -> DayCent ratio, 4 -> R_CENTURY_CO2, 0-2 -> none
      !!  1 = DayCent N2:N2O ratio (Del Grosso et al. 2000; SWAT-C denit_n2o_method 1)
      !!  2 = R_CENTURY_CO2 (Parton et al. 1996 + pH, Wagena et al. 2017; SWAT-C method 6, "D6")
      integer :: n2o_den_opt = 0
      !! N2O from nitrification (nitrogen.bsn 5th value): 0 (default) = none;
      !!  1 = R_CENTURY (Wagena et al. 2017; SWAT-C nit_n2o_method 6, "N6"):
      !!      k2_nit x F(soil water) x F(temperature) x F(pH) x nitrified N; the N2O-N is taken
      !!      from the nitrate produced by nitrification
      integer :: n2o_nit_opt = 0
      !!  2 = as 1, but the soil-water factor is a water-filled-pore-space ramp: 0.1 at or below
      !!      WFPS 0.2, rising linearly to 1 at WFPS 0.6, 1 up to 0.8, then falling linearly to 0.3
      !!      at saturation (nitrifier N2O yield rises as O2 becomes limiting; nitrification
      !!      itself declines toward saturation)
      !! optional keyword lines after line 3 of nitrogen.bsn:
      !!   k2_hyd  kA kB kC kD          K2 by hydrologic soil group (overrides k2_nit)
      !!   k2_fert <fertilizer name> m  multiplier on K2 for NH4 from that fertilizer (fertilizer.frt name)
      !!   k2_manure m                  multiplier on K2 for NH4 from manure (all manures)
      !! the multipliers follow the applied NH4: each application tags its NH4 with m, and the tag
      !! is drawn down in proportion as layer NH4 is nitrified or volatilized
      logical :: k2_by_hyd = .false.
      real, dimension(4) :: k2_hyd = 0.0025   !! jrc-n2o (2026-11-23): was 0.02
      integer :: n_k2_fert = 0
      character(len=40), dimension(50) :: k2_fert_name = ""
      real, dimension(50) :: k2_fert_mult = 1.
      real :: k2_manure_mult = 1.
      real, dimension(:,:), allocatable :: nh4_tag, nh4_tagm   !! (hru, layer) tagged NH4 and NH4 x multiplier
      real :: k2_nit = 0.0025       !! frac |nitrification N2O fraction (6th value; Liang et al. 2023
                                    !!       jrc-n2o (2026-11-23): default 0.0025 = 0.02 x 1/8 (ARDEC N2O)
                                    !!       supplement 0.02; SWAT-C source "calibration" 0.0006)
      real :: dnit_wfps_adj = 1.0   !! none |DayCent wfpsdnitadj: scales the WFPS inflection
      !! fertilizer / manure placement (nitrogen.bsn 3rd value)
      !!  0           = original: surf_frac to layer 1, the rest to layer 2 whatever its depth
      !!  > 0 (mm)    = (default 150) the non-surface share is spread over the layers between the bottom of
      !!                layer 1 and the placement depth (thickness weighted); the placement depth
      !!                is the operation's inject_dep when > 0, otherwise fert_inc_dep
      real :: fert_inc_dep = 150.   !! mm   |incorporation depth for non-surface fertilizer / manure
      real :: cur_inject_dep = 0.   !! mm   |inject_dep of the operation being applied (set by caller)

      contains

      subroutine n_opts_read
!!    nitrogen.bsn layout (free format):
!!      line 1: title
!!      line 2: header   denit_opt  dnit_wfps_adj  fert_inc_dep  n2o_den_opt  n2o_nit_opt  k2_nit
!!      line 3: values   0..4       1.0            150.          0..2         0..2         0.02  (2nd-6th optional)
!!      optional keyword lines (any order): k2_hyd kA kB kC kD | k2_fert <name> m | k2_manure m
!!    absent file -> defaults
        logical :: i_exist
        integer :: iu, eof, iv
        character(len=500) :: line
        inquire (file="nitrogen.bsn", exist=i_exist)
        if (i_exist) then
          open (newunit=iu, file="nitrogen.bsn", iostat=eof)
          read (iu, '(a)', iostat=eof) line
          read (iu, '(a)', iostat=eof) line
          iv = 0
          read (iu, '(a)', iostat=eof) line
          read (line, *, iostat=eof) iv, dnit_wfps_adj, fert_inc_dep, n2o_den_opt, n2o_nit_opt, k2_nit
          if (eof /= 0) then
            n2o_den_opt = 0
            n2o_nit_opt = 0
            k2_nit = 0.0025   !! jrc-n2o: was 0.02
            read (line, *, iostat=eof) iv, dnit_wfps_adj, fert_inc_dep
          end if
          if (eof /= 0) then
            fert_inc_dep = 150.
            read (line, *, iostat=eof) iv, dnit_wfps_adj
            if (eof /= 0) then
              dnit_wfps_adj = 1.0
              read (line, *, iostat=eof) iv
            end if
          end if
          fert_inc_dep = max(0., fert_inc_dep)
          if (eof /= 0 .or. iv < 0 .or. iv > 4) then
            write (9001,*) "WARNING: nitrogen.bsn could not be parsed; using defaults"
            iv = 0
          end if
          !! optional keyword lines
          do
            read (iu, '(a)', iostat=eof) line
            if (eof /= 0) exit
            call parse_k2_line (line)
          end do
          close (iu)
          denit_opt = iv
        else
          !! absent file -> suite ("universal") settings used at every test site (2026-11-21):
          !! jrc-n2o (2026-11-23): 4 1.0 150. 1 2 0.0025 + k2_hyd 0.000625 0.00125 0.0025 0.00375, k2_fert anh_nh3 2.0,
          !! k2_manure 1.5 (was 4 1.0 150. 2 2 0.02 + k2_hyd 0.005 0.01 0.02 0.03): DayCent N2:N2O ratio for
          !! denitrification N2O and nitrification K2 x 1/8, from the ARDEC window-matched N2O test and the SP40 suite test.
          !! A nitrogen.bsn file, when present, is read exactly as before.
          denit_opt = 4
          dnit_wfps_adj = 1.0
          fert_inc_dep = 150.
          n2o_den_opt = 1        !! jrc-n2o: was 2 (R_CENTURY_CO2)
          n2o_nit_opt = 2
          k2_nit = 0.0025
          call parse_k2_line ("k2_hyd 0.000625 0.00125 0.0025 0.00375")
          call parse_k2_line ("k2_fert anh_nh3 2.0")
          call parse_k2_line ("k2_manure 1.5")
          write (9001,*) "nitrogen.bsn absent: suite defaults 4 1.0 150. 1 2 0.0025 + k2 lines (jrc-n2o)"
        end if
        if (dnit_wfps_adj <= 0.) dnit_wfps_adj = 1.0
        if (n2o_den_opt < 0 .or. n2o_den_opt > 2) n2o_den_opt = 0
        if (n2o_nit_opt < 0 .or. n2o_nit_opt > 2) n2o_nit_opt = 0
        if (k2_nit < 0. .or. k2_nit > 1.) k2_nit = 0.0025
        write (9001,'(a,i3,a,f6.3,a,f8.1)') " nitrogen options denit_opt: ", denit_opt, "  dnit_wfps_adj: ", &
             dnit_wfps_adj, "  fert_inc_dep: ", fert_inc_dep
        write (9001,'(a,i3,a,i3,a,f8.5)') " nitrogen options n2o_den_opt: ", n2o_den_opt, "  n2o_nit_opt: ", &
             n2o_nit_opt, "  k2_nit: ", k2_nit
        if (k2_by_hyd) write (9001,'(a,4f9.5)') " nitrogen options k2_hyd A B C D:", k2_hyd
        do iv = 1, n_k2_fert
          write (9001,'(a,a,a,f8.3)') " nitrogen options k2_fert ", trim(k2_fert_name(iv)), " x", k2_fert_mult(iv)
        end do
        if (abs(k2_manure_mult - 1.) > 1.e-6) write (9001,'(a,f8.3)') " nitrogen options k2_manure x", k2_manure_mult
      end subroutine n_opts_read

!!    ------------------------------------------------------------------
!!    relative gas diffusivity (DayCent diffusiv, Potter et al. 1996), as in SWAT-C
      real function dc_diffusiv (afc, bulkden, twfps)
        real, intent (in) :: afc       !frac |volumetric water at field capacity
        real, intent (in) :: bulkden   !g/cm3|bulk density
        real, intent (in) :: twfps     !frac |water-filled pore space
        real :: porosity, pfc, vfrac, theta_v, ttheta_p, theta_a, s_wat, sw_p
        real :: tp1, tp2, tp3, tp4, tp5, tp6, tp7, tp8
        porosity = 1.0 - bulkden / 2.56
        if (porosity - afc < 0.) then
          dc_diffusiv = 1.0
          return
        end if
        pfc = twfps * 100. / (afc / porosity)
        vfrac = 0.
        if (pfc >= 100.) vfrac = (twfps * porosity - afc) / (porosity - afc)
        if (pfc < 100.) then
          theta_v = (pfc / 100.) * afc
        else
          theta_v = afc + min(vfrac, 1.0) * (porosity - afc)
        end if
        ttheta_p = max(0., theta_v - afc)
        theta_a = min(theta_v, afc)
        s_wat = min(1.0, theta_v / afc)
        sw_p = min(1.0, ttheta_p / (porosity - afc))
        tp1 = (1.0 - s_wat) ** 2
        tp2 = (afc - theta_a) / (afc + (1.0 - porosity))
        tp3 = tp2 ** (0.5 * tp2 + 1.16)
        tp4 = 1.0 - (porosity - afc) ** (0.5 * (porosity - afc) + 1.16)
        tp5 = (porosity - afc) - ttheta_p
        tp6 = 0.
        if (tp5 > 0.) tp6 = tp5 ** (0.5 * tp5 + 1.16)
        tp7 = (1.0 - sw_p) ** 2
        tp8 = max(0., (tp1 * tp3 * tp4 * (tp5 - tp6)) / (1.e-6 + tp1 * tp3 * tp4 + tp5 - tp6) * 1.e7)
        dc_diffusiv = max(0., tp8 / 1.e7 + tp7 * tp6)
      end function dc_diffusiv

!!    DayCent denitrification for one layer (kg N/ha/day) and its N2O part.
!!    Follows DayCent denitrify(): no +380 ppm CO2 offset (SWAT-C added one) and
!!    diffusivity evaluated at field capacity (SWAT-C used current WFPS).
      subroutine dc_denit (no3, st, fc, wpmm, thick, por, bd, resp_c, ly, wdn, n2o)
        real, intent (in) :: no3      !kg N/ha  |layer nitrate
        real, intent (in) :: st       !mm       |water above wilting point
        real, intent (in) :: fc       !mm       |field capacity water above wilting point
        real, intent (in) :: wpmm     !mm       |water at wilting point
        real, intent (in) :: thick    !mm       |layer thickness
        real, intent (in) :: por      !frac     |porosity
        real, intent (in) :: bd       !g/cm3    |bulk density
        real, intent (in) :: resp_c   !kg C/ha  |heterotrophic respiration today in layer
        integer, intent (in) :: ly    !         |layer number
        real, intent (out) :: wdn     !kg N/ha  |N lost to denitrification
        real, intent (out) :: n2o     !kg N/ha  |N2O part of wdn
        real, parameter :: pi = 3.1415926536, min_nitrate = 0.1, min_nitrate_end = 0.05
        real :: grams_soil, no3ppm, co2ppm, wfps, wfps_fc, afc, dd0_fc, wfps_thr, aa, co2c
        real :: fdno3, fdco2, m, xinf, fdwfps, dtot, k1, frno3, frwfps, rn2n2o, wmax
        wdn = 0.
        n2o = 0.
        if (thick < 1.e-6 .or. por < 1.e-6) return
        grams_soil = bd * thick * 0.1 * 1.e4                     !g soil per m2
        no3ppm = no3 * 0.1 / grams_soil * 1.e6                    !ug N / g soil
        if (no3ppm < min_nitrate) return
        co2ppm = max(0., resp_c) * 0.1 / grams_soil * 1.e6        !ug C / g soil / day
        wfps = min(1., max(0., (st + wpmm) / (thick * por)))
        afc = (fc + wpmm) / thick
        wfps_fc = min(1., afc / por)
        dd0_fc = dc_diffusiv (afc, bd, wfps_fc)
        if (dd0_fc >= 0.15) then
          wfps_thr = 0.80
        else
          wfps_thr = (dd0_fc * 250. + 43.) / 100.
        end if
        co2c = co2ppm
        if (wfps > wfps_thr) then
          if (dd0_fc >= 0.15) then
            aa = 0.004
          else
            aa = -0.1 * dd0_fc + 0.019
          end if
          co2c = co2ppm * (1. + aa * (wfps - wfps_thr) * 100.)
        end if
        fdno3 = max(0., 1.556 + (76.91 / pi) * atan(pi * 0.00222 * (no3ppm - 9.23)))
        fdco2 = max(0., 0.1 * co2c ** 1.3 - min_nitrate)
        m = min(0.113, dd0_fc) * (-1.25) + 0.145
        xinf = (9.0 - m * co2c) * dnit_wfps_adj
        fdwfps = max(0., 0.45 + atan(0.6 * pi * (10. * wfps - xinf)) / pi)
        dtot = min(fdno3, fdco2)
        if (ly <= 2) dtot = max(0.066, dtot)
        dtot = dtot * fdwfps                                        !ug N / g soil / day
        wdn = dtot * grams_soil * 1.e-6 * 10.                       !kg N/ha/day
        wmax = max(0., no3 - min_nitrate_end * grams_soil * 1.e-6 * 10.)
        wdn = min(wdn, wmax)
        !! N2 : N2O ratio
        if (st > fc) then
          rn2n2o = 100.
        else
          k1 = max(1.5, 38.4 - 350. * dd0_fc)
          frno3 = max(0.16 * k1, k1 * exp(-0.8 * no3ppm / max(co2ppm, 1.e-6)))
          frwfps = max(0.1, 0.015 * wfps * 100. - 0.32)
          rn2n2o = max(0.1, frno3 * frwfps)
        end if
        n2o = wdn / (rn2n2o + 1.)
      end subroutine dc_denit

!!    fraction of an application placed in each soil layer
      subroutine fert_layer_fracs (j, surf_frac, inject_dep, frac, nl)
        use soil_module
        integer, intent (in) :: j
        real, intent (in) :: surf_frac, inject_dep
        real, dimension(:), intent (out) :: frac
        integer, intent (out) :: nl
        integer :: ly
        real :: dep, top, bot, sub, ov
        frac = 0.
        frac(1) = surf_frac
        sub = 1. - surf_frac
        nl = 2
        dep = 0.
        if (fert_inc_dep > 0.) then
          dep = fert_inc_dep
          if (inject_dep > 0.) dep = inject_dep
        end if
        if (dep <= soil(j)%phys(1)%d .or. soil(j)%nly < 2) then
          frac(2) = sub                    !! default behaviour
          return
        end if
        dep = min(dep, soil(j)%phys(soil(j)%nly)%d)
        do ly = 2, soil(j)%nly
          top = soil(j)%phys(ly-1)%d
          bot = soil(j)%phys(ly)%d
          ov = max(0., min(bot, dep) - top)
          if (ov > 0.) then
            frac(ly) = sub * ov / (dep - soil(j)%phys(1)%d)
            nl = ly
          end if
          if (bot >= dep) exit
        end do
      end subroutine fert_layer_fracs

!!    ------------------------------------------------------------------
!!    denit_opt = 4: Parton et al. (1996) / Wagena et al. (2017) denitrification (kg N/ha/day)
      real function pw_denit (no3, st, fc, wpmm, thick, por, bd, resp_c, tmp, ph, clay, sand)
        real, intent (in) :: no3, st, fc, wpmm, thick, por, bd, resp_c, tmp, ph, clay, sand
        real, parameter :: pi = 3.1415926536, min_nitrate_end = 0.05
        real :: grams_soil, no3ppm, wfps, fd_no3, fd_c, fd_wfps, fd_t, fd_ph, a, b, c, d, phv, wmax
        pw_denit = 0.
        if (thick < 1.e-6 .or. por < 1.e-6 .or. no3 <= 0.) return
        grams_soil = bd * thick * 0.1 * 1.e4
        no3ppm = no3 * 0.1 / grams_soil * 1.e6
        wfps = min(1., max(0., (st + wpmm) / (thick * por)))
        fd_no3 = max(0., 11000. + 40000. * atan(pi * 0.002 * (no3ppm - 180.)) / pi)    !g N/ha/day
        fd_c = max(0., 24000. / (1. + 200. / exp(min(50., 0.35 * max(0., resp_c)))) - 100.)
        if (sand >= 70.) then              !! sandy (SWAT-C texture classes 1-2)
          a = 1.56;  b = 12.; c = 16.; d = 2.01
        else if (clay >= 40.) then         !! clayey (classes 10-12)
          a = 60.;   b = 18.; c = 22.; d = 1.06
        else                               !! loamy
          a = 4.82;  b = 14.; c = 16.; d = 1.39
        end if
        fd_wfps = a / (b ** (c / (b ** (d * wfps))))
        fd_t = 0.1
        if (tmp > 0.) fd_t = max(0.9 * tmp / (tmp + exp(9.93 - 0.312 * tmp)) + 0.1, 0.1)
        phv = ph
        if (phv <= 0.) phv = 7.                                   !! missing pH: neutral
        if (phv <= 3.5) then
          fd_ph = 0.001
        else if (phv < 6.5) then
          fd_ph = (phv - 3.5) / 3.
        else
          fd_ph = 1.
        end if
        pw_denit = min(fd_no3, fd_c) * fd_wfps * fd_t * fd_ph * 1.e-3          !kg N/ha/day
        wmax = max(0., no3 - min_nitrate_end * grams_soil * 1.e-6 * 10.)
        pw_denit = min(pw_denit, wmax)
      end function pw_denit

!!    N2:N2O ratio of denitrification. method 1 = DayCent (Del Grosso et al. 2000);
!!    method 2 = R_CENTURY_CO2 (Parton et al. 1996 with pH, Wagena et al. 2017; respiration
!!    in kg C/ha/day as passed by SWAT-C; WFPS term with the 1.4 numerator of the source)
      real function n2o_den_ratio (method, no3, st, fc, wpmm, thick, por, bd, resp_c, ph)
        integer, intent (in) :: method
        real, intent (in) :: no3, st, fc, wpmm, thick, por, bd, resp_c, ph
        real, parameter :: pi = 3.1415926536
        real :: grams_soil, no3ppm, co2ppm, wfps, afc, wfps_fc, dd0_fc, k1, frno3, frwfps
        real :: fr_no3, fr_c, fr_wfps, fr_ph, phv
        n2o_den_ratio = 100.
        if (thick < 1.e-6 .or. por < 1.e-6) return
        grams_soil = bd * thick * 0.1 * 1.e4
        no3ppm = max(0., no3) * 0.1 / grams_soil * 1.e6
        wfps = min(1., max(0., (st + wpmm) / (thick * por)))
        if (method == 1) then
          co2ppm = max(0., resp_c) * 0.1 / grams_soil * 1.e6
          afc = (fc + wpmm) / thick
          wfps_fc = min(1., afc / por)
          dd0_fc = dc_diffusiv (afc, bd, wfps_fc)
          if (st > fc) then
            n2o_den_ratio = 100.
          else
            k1 = max(1.5, 38.4 - 350. * dd0_fc)
            frno3 = max(0.16 * k1, k1 * exp(-0.8 * no3ppm / max(co2ppm, 1.e-6)))
            frwfps = max(0.1, 0.015 * wfps * 100. - 0.32)
            n2o_den_ratio = max(0.1, frno3 * frwfps)
          end if
        else
          phv = ph
          if (phv <= 0.) phv = 7.
          fr_no3 = (0.5 - atan(pi * 0.01 * (no3ppm - 190.)) / pi) * 25.
          fr_c = 13. + 30.78 * atan(pi * 0.07 * (max(0., resp_c) - 13.)) / pi
          fr_wfps = 1.4 / (13. ** (17. / (13. ** (2.2 * wfps))))
          fr_ph = 1. / (1470. * exp(-1.1 * phv))
          n2o_den_ratio = max(0., min(fr_no3, fr_c) * fr_wfps * fr_ph)
        end if
      end function n2o_den_ratio

!!    nitrification N2O fraction, R_CENTURY (N6): K2 x F(water) x F(temperature) x F(pH)
!!    n2o_nit_opt 1: water factor (SW - WP)/(0.25 (FC - WP)) per the Liang et al. (2023) supplement
!!    (the SWAT-C source "st / 0.25*fc" evaluates as (st/0.25)*fc); n2o_nit_opt 2: WFPS ramp.
!!    K2 = k2_nit, or k2_hyd by hydrologic group; times the N-form multiplier kmult
      real function n2o_nit_frac (j, st, fc, wpmm, tmp, ph, por, thick, kmult)
        use soil_module, only : soil
        integer, intent (in) :: j
        real, intent (in) :: st, fc, wpmm, tmp, ph, por, thick, kmult
        real, parameter :: pi = 3.1415926536
        real :: fw, ft, fph, phv, wfps, k2
        integer :: ic
        character(len=1) :: hg
        if (n2o_nit_opt == 2 .and. por > 1.e-6 .and. thick > 1.e-6) then
          wfps = min(1., max(0., (st + wpmm) / (thick * por)))
          if (wfps <= 0.2) then
            fw = 0.1
          else if (wfps < 0.6) then
            fw = 0.1 + 0.9 * (wfps - 0.2) / 0.4
          else if (wfps <= 0.8) then
            fw = 1.
          else
            fw = 1. - 0.7 * (wfps - 0.8) / 0.2
          end if
        else
          fw = 1.
          if (st + wpmm < 0.25 * (fc + wpmm) - 0.75 * wpmm) then
            fw = 0.
            if (fc > 1.e-6) fw = st / (0.25 * fc)
          end if
        end if
        fw = min(1., max(0., fw))
        ft = min(1., max(0., -0.06 + 0.13 * exp(0.07 * tmp)))
        phv = ph
        if (phv <= 0.) phv = 7.
        fph = min(1., max(0., 0.56 + atan(pi * 0.45 * (phv - 5.)) / pi))
        k2 = k2_nit
        if (k2_by_hyd) then
          !! first letter A-D in the field (soils.sol may store the group quoted, e.g. "C" or A/D)
          hg = " "
          do ic = 1, len_trim(soil(j)%hydgrp)
            if (index("ABCDabcd", soil(j)%hydgrp(ic:ic)) > 0) then
              hg = soil(j)%hydgrp(ic:ic)
              exit
            end if
          end do
          select case (hg)
          case ("A", "a")
            k2 = k2_hyd(1)
          case ("B", "b")
            k2 = k2_hyd(2)
          case ("C", "c")
            k2 = k2_hyd(3)
          case ("D", "d")
            k2 = k2_hyd(4)
          end select
        end if
        n2o_nit_frac = min(1., k2 * max(0., kmult) * fw * ft * fph)
      end function n2o_nit_frac

!!    parse an optional keyword line of nitrogen.bsn
      subroutine parse_k2_line (line)
        character(len=*), intent (in) :: line
        character(len=40) :: key, nm
        real :: a, b, c, d
        integer :: ios
        key = ""
        read (line, *, iostat=ios) key
        if (ios /= 0) return
        select case (trim(key))
        case ("k2_hyd")
          read (line, *, iostat=ios) key, a, b, c, d
          if (ios == 0) then
            k2_hyd = [a, b, c, d]
            k2_by_hyd = .true.
          end if
        case ("k2_fert")
          read (line, *, iostat=ios) key, nm, a
          if (ios == 0 .and. n_k2_fert < 50) then
            n_k2_fert = n_k2_fert + 1
            k2_fert_name(n_k2_fert) = nm
            k2_fert_mult(n_k2_fert) = a
          end if
        case ("k2_manure")
          read (line, *, iostat=ios) key, a
          if (ios == 0) k2_manure_mult = a
        end select
      end subroutine parse_k2_line

!!    multiplier for a fertilizer name (1 if not listed)
      real function k2_fert_factor (fname)
        character(len=*), intent (in) :: fname
        integer :: i
        k2_fert_factor = 1.
        do i = 1, n_k2_fert
          if (trim(k2_fert_name(i)) == trim(fname)) then
            k2_fert_factor = k2_fert_mult(i)
            return
          end if
        end do
      end function k2_fert_factor

!!    tag NH4 added by an application with its multiplier (only when a multiplier differs from 1)
      subroutine nh4_tag_add (j, ly, amt, mult)
        use soil_module, only : soil
        integer, intent (in) :: j, ly
        real, intent (in) :: amt, mult
        integer :: mx
        if (amt <= 0. .or. abs(mult - 1.) < 1.e-6 .or. n2o_nit_opt == 0) return
        if (.not. allocated(nh4_tag)) then
          mx = maxval(soil(:)%nly)
          allocate (nh4_tag(size(soil), mx), source = 0.)
          allocate (nh4_tagm(size(soil), mx), source = 0.)
        end if
        if (j < 1 .or. j > size(nh4_tag,1) .or. ly < 1 .or. ly > size(nh4_tag,2)) return
        nh4_tag(j,ly) = nh4_tag(j,ly) + amt
        nh4_tagm(j,ly) = nh4_tagm(j,ly) + amt * mult
      end subroutine nh4_tag_add

!!    effective multiplier for today's nitrification in a layer (tagged share x its mean multiplier)
      real function nh4_tag_mult (j, ly, nh4)
        integer, intent (in) :: j, ly
        real, intent (in) :: nh4
        real :: tg, ftag
        nh4_tag_mult = 1.
        if (.not. allocated(nh4_tag)) return
        if (j < 1 .or. j > size(nh4_tag,1) .or. ly < 1 .or. ly > size(nh4_tag,2)) return
        tg = min(nh4_tag(j,ly), max(0., nh4))
        if (tg <= 1.e-9 .or. nh4 <= 1.e-9) return
        ftag = tg / nh4
        nh4_tag_mult = 1. + ftag * (nh4_tagm(j,ly) / nh4_tag(j,ly) - 1.)
      end function nh4_tag_mult

!!    draw the tag down in proportion to the layer NH4 that remains
      subroutine nh4_tag_scale (j, ly, frac_left)
        integer, intent (in) :: j, ly
        real, intent (in) :: frac_left
        real :: f
        if (.not. allocated(nh4_tag)) return
        if (j < 1 .or. j > size(nh4_tag,1) .or. ly < 1 .or. ly > size(nh4_tag,2)) return
        f = min(1., max(0., frac_left))
        nh4_tag(j,ly) = nh4_tag(j,ly) * f
        nh4_tagm(j,ly) = nh4_tagm(j,ly) * f
        if (nh4_tag(j,ly) < 1.e-9) then
          nh4_tag(j,ly) = 0.
          nh4_tagm(j,ly) = 0.
        end if
      end subroutine nh4_tag_scale

      end module n_opts_module
