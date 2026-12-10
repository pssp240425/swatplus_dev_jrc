      subroutine sq_snom
      
!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    this subroutine predicts daily snom melt when the average air
!!    temperature exceeds 0 degrees Celsius

!!    ~ ~ ~ INCOMING VARIABLES ~ ~ ~
!!    name         |units         |definition
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    ihru         |none          |HRU number
!!    snocov1      |none          |1st shape parameter for snow cover equation
!!                                |This parameter is determined by solving the
!!                                |equation for 50% snow cover
!!    snocov2      |none          |2nd shape parameter for snow cover equation
!!                                |This parameter is determined by solving the
!!                                |equation for 95% snow cover
!!    snotmp       |deg C         |temperature of snow pack in HRU
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

!!    ~ ~ ~ OUTGOING VARIABLES ~ ~ ~
!!    name         |units         |definition
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    wst(:)%weat%ts(:)  |mm H2O        |precipitation for the time step during day
!!    snofall      |mm H2O        |amount of precipitation falling as freezing rain/snow on day
!!    snomlt       |mm H2O        |amount of water in snow melt for the day
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    ~ ~ ~ SUBROUTINES/FUNCTIONS CALLED ~ ~ ~
!!    Intrinsic: Real, Sin, Exp

!!    ~ ~ ~ ~ ~ ~ END SPECIFICATIONS ~ ~ ~ ~ ~ ~

      use time_module
      use hydrograph_module
      use hru_module, only : hru, ihru, precip_eff, snofall, snomlt 
      use climate_module, only:  w
      use output_landscape_module
      use snow_opts_module, only : sno_tmp_fix, sno_tmp_hru, sno_trap, shc_bare, shc_max, shc_cov, ut_a, ut_b, ut_c, &
        u0_drift, sno_imp
      use organic_mineral_mass_module, only : pl_mass
      
      implicit none

      integer :: j = 0      !none       |HRU number
      real :: smfac = 0.    !           |
      real :: rto_sno  = 0. !none       |ratio of current day's snow water to minimum amount needed to
                            !           |cover ground completely 
      real :: snocov = 0.   !none       |fraction of HRU area covered with snow
      real :: snotmp = 0.   !deg C      |temperature of snow pack
      real :: ut = 0.       !m/s        |blowing-snow threshold wind speed (jrc20261209b)
      real :: wwd = 0.      !none       |drift weight
      real :: shc = 0.      !mm H2O     |snow-holding capacity
      real :: drift = 0.    !mm H2O     |net drift (+ in / - out)

      snotmp = 0.

      j = ihru

        !! estimate snow pack temperature
        if (sno_tmp_fix == 1) then
          !! jrc20261209b: carried day to day per HRU (SWAT2012 snotmp(j))
          if (.not. allocated(sno_tmp_hru)) then
            allocate (sno_tmp_hru(size(hru)))
            sno_tmp_hru = 0.
          end if
          sno_tmp_hru(j) = sno_tmp_hru(j) * (1. - hru(j)%sno%timp) + w%tave * hru(j)%sno%timp
          snotmp = sno_tmp_hru(j)
        else
          snotmp = snotmp * (1. - hru(j)%sno%timp) + w%tave * hru(j)%sno%timp
        end if

        if (w%tave <= hru(j)%sno%falltmp) then
          !! calculate snow fall
          hru(j)%sno_mm = hru(j)%sno_mm + precip_eff
          snofall = precip_eff
          precip_eff = 0.
          !! set subdaily effective precip to zero
          if (time%step > 1) w%ts = 0.
        endif

        !! jrc20261209b: single-field snow trapping / drift (snow_opts.bsn sno_trap)
        if (sno_trap == 1 .and. hru(j)%sno_mm > 0.) then
          ut = ut_a + ut_b * w%tave + ut_c * w%tave ** 2
          wwd = Max(0., Min(1., (w%windsp - ut) / u0_drift))
          if (wwd > 0.) then
            shc = shc_bare + (shc_max - shc_bare) * (1. - Exp(-(pl_mass(j)%ab_gr_com%m + pl_mass(j)%abg_rsd_tot%m) / shc_cov))
            if (hru(j)%sno_mm > shc) then
              drift = -wwd * (hru(j)%sno_mm - shc)
            else
              drift = wwd * sno_imp * (shc - hru(j)%sno_mm)
            end if
            hru(j)%sno_mm = Max(0., hru(j)%sno_mm + drift)
            snofall = snofall + drift
          end if
        end if
 
        if (w%tmax > hru(j)%sno%melttmp .and. hru(j)%sno_mm > 0.) then
          !! adjust melt factor for time of year
          smfac = (hru(j)%sno%meltmx + hru(j)%sno%meltmn) / 2. + Sin((time%day - 81) / 58.09) *     &
                        (hru(j)%sno%meltmx - hru(j)%sno%meltmn) / 2.        !! 365/2pi = 58.09
          snomlt = smfac * (((snotmp + w%tmax)/2.) - hru(j)%sno%melttmp)

          !! adjust for areal extent of snow cover
          if (hru(j)%sno_mm < hru(j)%sno%covmx) then
            rto_sno = hru(j)%sno_mm / hru(j)%sno%covmx
            snocov = rto_sno / (rto_sno + Exp(hru(j)%snocov1 - hru(j)%snocov2 * rto_sno))
          else
            snocov = 1.
          endif
          snomlt = snomlt * snocov
          if (snomlt < 0.) snomlt = 0.
          if (snomlt > hru(j)%sno_mm) snomlt = hru(j)%sno_mm
          hru(j)%sno_mm = hru(j)%sno_mm - snomlt
          precip_eff = precip_eff + snomlt
          if (time%step > 1) then
            w%ts(:) = w%ts(:) + snomlt / time%step
          end if
          if (precip_eff < 0.) precip_eff = 0.
        else
          snomlt = 0.
        end if
 
      return
      end subroutine sq_snom