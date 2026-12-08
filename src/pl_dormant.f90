      subroutine pl_dormant

!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    this subroutine checks the dormant status of the different plant types

      use climate_module
      use hydrograph_module
      use plant_data_module
      use organic_mineral_mass_module
      use hru_module, only : hru, dormhr, ipl, ihru
      use plant_opts_module, only : nodorm_for
      use peren_herb_module
      use carbon_module
      use plant_module

      implicit none

      integer :: j = 0              !none          |HRU number
      integer :: idp = 0            !              |
      integer :: iob = 0            !              |
      integer :: iwgn = 0           !              |
      real :: rto = 0.              !              |
      real :: lai_init = 0.         !

      j = ihru
      idp = pcom(j)%plcur(ipl)%idplt
      iob = hru(j)%obj_no
      iwst = ob(iob)%wst
      iwgn = wst(iwst)%wco%wgn

      !! check for beginning of dormant season
      if (pcom(j)%plcur(ipl)%idorm == "n" .and. wst(iwst)%weat%daylength - dormhr(j) < wgn_pms(iwgn)%daylmn) then

        !! beginning of temperature based perennial dormant period - above ground senescence
        if (pldb(idp)%typ == "perennial") then
          pcom(j)%plcur(ipl)%idorm = "y"
          !! add dead stem mass to residue pool
          rto = 0. !***jga  pldb(idp)%bm_dieoff
          !! jrc-peren: herbaceous perennials lose dorm_dieoff (or bm_dieoff) of leaf+stem at dormancy
          if (peren_crop(idp)) rto = peren_dieoff(idp)
          stem_drop = rto * pl_mass(j)%stem(ipl)
          !! lower lai by same ratio
          lai_init = pcom(j)%plg(ipl)%lai
          if (peren_crop(idp)) then
            pcom(j)%plg(ipl)%lai = (1. - rto) * lai_init   !! jrc-peren: keep the living fraction
          else
            pcom(j)%plg(ipl)%lai = rto * lai_init
          end if
          !! compute leaf biomass drop
          leaf_drop%m = rto * pl_mass(j)%leaf(ipl)%m
          leaf_drop%n = leaf_drop%m * pcom(j)%plm(ipl)%n_fr
          leaf_drop%n = max (0., leaf_drop%n)
          leaf_drop%p = leaf_drop%m * pcom(j)%plm(ipl)%p_fr
          leaf_drop%p = max (0., leaf_drop%p)
          leaf_drop%c = rto * pl_mass(j)%leaf(ipl)%c   !! jrc-peren: carbon was left stale
          !! add all seed/fruit mass to residue pool
          seed_drop = pl_mass(j)%seed(ipl)
          abgr_drop = stem_drop + leaf_drop + seed_drop

          !! add all seed/fruit mass to residue pool
          pl_mass(j)%tot(ipl) = pl_mass(j)%tot(ipl) - abgr_drop
          if (pl_mass(j)%tot_com%m < 0.) then
            pl_mass(j)%tot_com%m = 0.
          end if
          pl_mass(j)%ab_gr(ipl) = pl_mass(j)%ab_gr(ipl) - abgr_drop
          pl_mass(j)%stem(ipl) = pl_mass(j)%stem(ipl) - stem_drop
          pl_mass(j)%leaf(ipl) = pl_mass(j)%leaf(ipl) - leaf_drop
          pl_mass(j)%seed(ipl) = plt_mass_z
          
          pl_mass(j)%abg_rsd(ipl) = pl_mass(j)%abg_rsd(ipl) + abgr_drop
          pl_mass(j)%abg_rsd_tot = pl_mass(j)%abg_rsd_tot + abgr_drop
          if (peren_crop(idp)) then   !! jrc-peren: C diagnostics
            hrc_d(j)%plant_surf_c = hrc_d(j)%plant_surf_c + abgr_drop%c
            hpc_d(j)%drop_c = hpc_d(j)%drop_c + abgr_drop%c
          end if
          
          pcom(j)%plcur(ipl)%idorm = "y"
          pcom(j)%plcur(ipl)%phuacc = 0.
          pcom(j)%plstr(ipl)%strsw = 1.
        end if   ! beginning of dormancy for perennial

        !! beginning of cool season annual dormant period
        if (pldb(idp)%typ == "cold_annual" .and. .not. nodorm_for(pldb(idp)%plantnm)) then
          if (pcom(j)%plcur(ipl)%phuacc < 0.75) then
            pcom(j)%plcur(ipl)%idorm = "y"
            pcom(j)%plstr(ipl)%strsw = 1.
          end if 
        end if  ! beginning of cool season annual dormant period
        
      end if    ! beginning of dormancy 

      !! check if end of dormant period
      if (pcom(j)%plcur(ipl)%idorm == "y" .and. wst(iwst)%weat%daylength - dormhr(j) >=   &
                                                                wgn_pms(iwgn)%daylmn) then
        if (pldb(idp)%typ == "perennial") then
          !! end of perennial dormant period
          pcom(j)%plcur(ipl)%idorm = "n"
          pcom(j)%plcur(ipl)%phuacc = 0.
          pcom(j)%plg(ipl)%d_senes = 0
        end if

        !! end of cool season annual dormant period
        if (pldb(idp)%typ == "cold_annual") then
          pcom(j)%plcur(ipl)%idorm = "n"
          pcom(j)%plcur(ipl)%phuacc = 0.
        end if

      end if    ! end of dormant period

      return
      end subroutine pl_dormant