      subroutine pl_root_tov
!!    jrc-peren: daily live-root turnover of herbaceous perennials (see peren_herb_module for which plants).
!!    A fraction rt_tov/365 of live root mass dies each day the plant is alive (dormant or not);
!!    dead roots go to the soil residue pools by the current root distribution, as in mgt_killop.
!!    pl_partition replaces lost roots from new growth (roots are allocated first), so turnover is a
!!    standing below-ground carbon input and a growth cost.
      use plant_data_module
      use hru_module, only : ihru, ipl
      use plant_module
      use carbon_module
      use organic_mineral_mass_module
      use soil_module
      use peren_herb_module

      implicit none

      external :: pl_rootfr
      integer :: j = 0          !none               |HRU number
      integer :: idp = 0        !                   |plant number from plants.plt
      integer :: ly = 0         !none               |soil layer
      real :: rto = 0.          !none               |fraction of live roots dying today
      type (organic_mass) :: rt_dead

      j = ihru
      idp = pcom(j)%plcur(ipl)%idplt
      if (.not. peren_crop(idp)) return
      if (peren_rttov(idp) <= 0.) return
      if (pl_mass(j)%root(ipl)%m < 1.e-6) return

      rto = amin1 (1., peren_rttov(idp) / 365.)
      rt_dead = rto * pl_mass(j)%root(ipl)

      call pl_rootfr(j)
      do ly = 1, soil(j)%nly
        soil1(j)%pl(ipl)%rsd(ly)%blg = soil1(j)%pl(ipl)%rsd(ly)%blg + pcom(j)%plg(ipl)%rtfr(ly) * rt_dead
      end do

      pl_mass(j)%root(ipl) = pl_mass(j)%root(ipl) - rt_dead
      pl_mass(j)%tot(ipl) = pl_mass(j)%tot(ipl) - rt_dead
      hrc_d(j)%plant_root_c = hrc_d(j)%plant_root_c + rt_dead%c

      return
      end subroutine pl_root_tov
