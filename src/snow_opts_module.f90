      module snow_opts_module
!!    jrc20261209b: optional cold-region snow and frozen-soil switches, read from snow_opts.bsn (snow_opts_read).
!!    snow_opts.bsn: line 1 title, then 'key value(s)' lines in any order. Absent file or key -> off / defaults, and the
!!    output is identical to the build without these options.
!!      sno_tmp_fix <0|1>              1 = snowpack temperature carried from day to day per HRU (SWAT2012 snotmp(j));
!!                                     0 = upstream SWAT+ (sq_snom resets it to 0 each day, so it is timp x tave)
!!      frz_cn <0|1> [frz_dmax_mm]     1 = layered frozen-soil curve number (sq_dailycn; CanSWAT dailycn2 concept,
!!                                     horizon-based): if a layer k >= 2 with top above frz_dmax (default 300 mm) is at
!!                                     <= 0 C, the frozen CN uses the wetness of layers 1..k mapped onto the profile curve,
!!                                     and CN = max(unfrozen profile CN, frozen CN). 0 = upstream (layer-2 test, profile water)
!!      sno_trap <0|1>                 1 = single-field snow trapping / drift (sq_snom), on days with snow on the ground and
!!                                     daily wind above the Li & Pomeroy (1997) transport threshold
!!                                     Ut = ut_a + ut_b x tave + ut_c x tave**2 (m/s, 10 m wind):
!!                                     ww = min(1, (wind - Ut) / u0); snow above the snow-holding capacity SHC leaves the
!!                                     field (ww x excess); below SHC, ww x sno_imp x deficit blows in from upwind.
!!                                     SHC = shc_bare + (shc_max - shc_bare) x (1 - exp(-cover / shc_cov)), cover = standing
!!                                     plant + surface residue (kg/ha). Net drift is booked in the HRU snofall output.
!!      shc <shc_bare> <shc_max> <shc_cov>   mm SWE, mm SWE, kg/ha (defaults 5, 60, 2000)
!!      sno_wind <ut_a> <ut_b> <ut_c> <u0>   defaults 9.43 0.18 0.0033 10.
!!      sno_imp <fraction>             default 0 (no import)
!!      es_cold <0|1|2>                et_act soil evaporation in cold conditions: 1 = no soil evaporation while snow
!!                                     (>= 0.5 mm SWE) covers the ground, and none from layers at <= 0 C; 2 = as 1, and
!!                                     the snow-covered demand sublimates the pack whatever tave (upstream: only tave > 0)
!!      es_rsd_k <k>                   et_act cover coefficient in exp(-k x cover) on soil evaporation (upstream 5.e-5)
      implicit none
      integer :: sno_tmp_fix = 0
      real, dimension(:), allocatable :: sno_tmp_hru
      integer :: frz_cn = 0
      real :: frz_dmax = 300.
      integer :: sno_trap = 0
      real :: shc_bare = 5.
      real :: shc_max = 60.
      real :: shc_cov = 2000.
      real :: ut_a = 9.43
      real :: ut_b = 0.18
      real :: ut_c = 0.0033
      real :: u0_drift = 10.
      real :: sno_imp = 0.
      integer :: es_cold = 0
      real :: es_rsd_k = 5.e-5

      contains

      subroutine snow_opts_read
        logical :: i_exist
        integer :: iu, eof, iv
        real :: a, b, c, d
        character(len=500) :: line
        inquire (file="snow_opts.bsn", exist=i_exist)
        if (i_exist) then
          open (newunit=iu, file="snow_opts.bsn", iostat=eof)
          read (iu, '(a)', iostat=eof) line
          do
            read (iu, '(a)', iostat=eof) line
            if (eof /= 0) exit
            line = adjustl(line)
            if (line(1:11) == "sno_tmp_fix") then
              read (line(12:), *, iostat=eof) iv; if (eof == 0 .and. (iv == 0 .or. iv == 1)) sno_tmp_fix = iv
            else if (line(1:6) == "frz_cn") then
              a = frz_dmax
              read (line(7:), *, iostat=eof) iv, a
              if (eof /= 0) read (line(7:), *, iostat=eof) iv
              if (eof == 0 .and. (iv == 0 .or. iv == 1)) frz_cn = iv
              if (a > 0.) frz_dmax = a
            else if (line(1:8) == "sno_trap") then
              read (line(9:), *, iostat=eof) iv; if (eof == 0 .and. (iv == 0 .or. iv == 1)) sno_trap = iv
            else if (line(1:8) == "sno_wind") then
              read (line(9:), *, iostat=eof) a, b, c, d
              if (eof == 0 .and. d > 0.) then
                ut_a = a; ut_b = b; ut_c = c; u0_drift = d
              end if
            else if (line(1:7) == "es_cold") then
              read (line(8:), *, iostat=eof) iv; if (eof == 0 .and. iv >= 0 .and. iv <= 2) es_cold = iv
            else if (line(1:8) == "es_rsd_k") then
              read (line(9:), *, iostat=eof) a; if (eof == 0 .and. a > 0.) es_rsd_k = a
            else if (line(1:7) == "sno_imp") then
              read (line(8:), *, iostat=eof) a; if (eof == 0 .and. a >= 0. .and. a <= 1.) sno_imp = a
            else if (line(1:3) == "shc") then
              read (line(4:), *, iostat=eof) a, b, c
              if (eof == 0 .and. a >= 0. .and. b >= a .and. c > 0.) then
                shc_bare = a; shc_max = b; shc_cov = c
              end if
            end if
            eof = 0
          end do
          close (iu)
        end if
        write (9001,'(a,i2,a,i2,a,f7.1,a,i2)') " snow opts (jrc20261209b): sno_tmp_fix ", sno_tmp_fix, "  frz_cn ", &
             frz_cn, "  frz_dmax mm ", frz_dmax, "  sno_trap ", sno_trap
        write (9001,'(a,3f9.2,a,4f8.4,a,f6.3)') "   shc bare/max mm, cov kg/ha ", shc_bare, shc_max, shc_cov, &
             "  sno_wind ut_a ut_b ut_c u0 ", ut_a, ut_b, ut_c, u0_drift, "  sno_imp ", sno_imp
        write (9001,'(a,i2,a,es10.3)') "   es_cold ", es_cold, "  es_rsd_k ", es_rsd_k
      end subroutine snow_opts_read

      end module snow_opts_module
