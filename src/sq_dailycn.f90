      subroutine sq_dailycn

!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    Calculates curve number for the day in the HRU 

!!    ~ ~ ~ INCOMING VARIABLES ~ ~ ~
!!    name        |units         |definition
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    smx(:)      |none          |retention coefficient for cn method based on
!!                               |soil moisture
!!    wrt(1,:)    |none          |1st shape parameter for calculation of
!!                               |water retention
!!    wrt(2,:)    |none          |2nd shape parameter for calculation of
!!                               |water retention
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

!!    ~ ~ ~ OUTGOING VARIABLES ~ ~ ~
!!    name        |units         |definition
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    cnday(:)    |none          |curve number for current day, HRU and at 
!!                               |current soil moisture
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    ~ ~ ~ SUBROUTINES/FUNCTIONS CALLED ~ ~ ~
!!    Intrinsic: Exp


!!    ~ ~ ~ ~ ~ ~ END SPECIFICATIONS ~ ~ ~ ~ ~ ~

      use basin_module
      use hru_module, only : cnday, wrt, smx, ihru
      use soil_module
      use snow_opts_module, only : frz_cn, frz_dmax
      
      implicit none
 
      integer :: j = 0   !none          |HRU number
      real :: r2 = 0.    !none          |retention parameter in CN equation
      real :: sw_fac = 0.  !none          |variable used to store intermediate value of soil water factor
      integer :: kf = 0    !none          |frozen layer (jrc20261209b frz_cn)
      integer :: ly = 0
      real :: fct = 0., ult = 0., swt = 0., sweq = 0., r2f = 0.

      j = ihru

      sw_fac = wrt(1,j) - wrt(2,j) * soil(j)%sw
      if (sw_fac < -20.) sw_fac = -20.
      if (sw_fac > 20.) sw_fac = 20.

      !! traditional CN method (function of soil water)
      if ((soil(j)%sw + Exp(sw_fac)) > 0.001) then
        r2 = smx(j) * (1. - soil(j)%sw / (soil(j)%sw + Exp(sw_fac)))
      else
        r2 = smx(j)
      end if

      select case (frz_cn)
      case (1)
        !! jrc20261209b: layered frozen-soil CN (snow_opts.bsn frz_cn); layer 1 (10 mm) is never the barrier
        kf = 0
        do ly = 2, soil(j)%nly
          if (soil(j)%phys(ly-1)%d >= frz_dmax) exit
          if (soil(j)%phys(ly)%tmp <= 0.) then
            kf = ly
            exit
          end if
        end do
        if (kf > 0) then
          fct = Sum(soil(j)%phys(1:kf)%fc)
          ult = Sum(soil(j)%phys(1:kf)%ul)
          swt = Sum(soil(j)%phys(1:kf)%st)
          if (swt <= fct .or. ult <= fct) then
            sweq = swt / Max(fct, 1.e-6) * soil(j)%sumfc
          else
            sweq = soil(j)%sumfc + (swt - fct) / (ult - fct) * (soil(j)%sumul - soil(j)%sumfc)
          end if
          sw_fac = wrt(1,j) - wrt(2,j) * sweq
          if (sw_fac < -20.) sw_fac = -20.
          if (sw_fac > 20.) sw_fac = 20.
          if ((sweq + Exp(sw_fac)) > 0.001) then
            r2f = smx(j) * (1. - sweq / (sweq + Exp(sw_fac)))
          else
            r2f = smx(j)
          end if
          r2f = smx(j) * (1. - Exp(- bsn_prm%cn_froz * r2f))
          r2 = Min(r2, r2f)
        end if
      case default
        if (soil(j)%phys(2)%tmp <= 0.) r2 = smx(j) * (1. - Exp(- bsn_prm%cn_froz * r2))
      end select
      r2 = Max(3.,r2)

      cnday(j) = 25400. / (r2 + 254.)
      
      return
      end subroutine sq_dailycn