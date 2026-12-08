      subroutine nut_psed
    
!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    calculates the amount of organic and mineral phosphorus attached to sediment
!!    in surface runoff and removes it from the layer-1 pools.
!!
!!    Refactored (P balance):
!!    - organic P is taken from every layer-1 soil organic pool so the routine works for
!!      both carbon models: static (hsta, hact, hp) and CENTURY (hs, hp, microb, meta,
!!      str), plus the manure pool. Fresh soil residue and wetland "water" P are not eroded.
!!    - each pool loses the same fraction of its P, so the P reported in sedorgp,
!!      sedminpa and sedminps is exactly the P removed from the soil.
!!    - fixes: active/stable fractions were swapped (fr_actmin used sta, fr_stamin used
!!      act), and man(1)%p was counted twice in the attached-P total.

!!    ~ ~ ~ INCOMING VARIABLES ~ ~ ~
!!    enratio       |none          |enrichment ratio calculated for current day in HRU
!!    erorgp(:)     |none          |organic P enrichment ratio, if left blank
!!                                 |the model will calculate for every event
!!    sedyld(:)     |metric tons   |daily soil loss caused by water erosion

!!    ~ ~ ~ OUTGOING VARIABLES ~ ~ ~
!!    sedminpa(:)   |kg P/ha       |amount of active mineral phosphorus sorbed to sediment in surface runoff
!!    sedminps(:)   |kg P/ha       |amount of stable mineral phosphorus sorbed to sediment in surface runoff
!!    sedorgp(:)    |kg P/ha       |amount of organic phosphorus in surface runoff

        use hru_module, only : hru, sedyld, sedorgp, sedminpa, sedminps, ihru, enratio
        use soil_module
        use organic_mineral_mass_module
        use p_balance_module, only : pbal_add, pb_sed_org, pb_sed_min
      
        implicit none       

        integer :: j = 0            !none           |HRU number
        real :: org_p = 0.          !kg P/ha        |organic P in layer 1 available to erosion
        real :: sedp_attach = 0.    !kg P/ha        |organic + active + stable mineral P in layer 1
        real :: wt1 = 0.            !kg/ha          |weight of upper soil layer
        real :: er = 0.             !none           |enrichment ratio
        real :: sedp = 0.           !kg P/ha        |total P removed with sediment
        real :: rr = 0.             !none           |fraction of each attached pool removed
        real :: keep = 1.           !none           |1 - rr

        j = ihru
        sedorgp(j) = 0.
        sedminpa(j) = 0.
        sedminps(j) = 0.

        org_p = soil1(j)%hact(1)%p + soil1(j)%hsta(1)%p + soil1(j)%hs(1)%p + soil1(j)%hp(1)%p   &
              + soil1(j)%microb(1)%p + soil1(j)%meta(1)%p + soil1(j)%str(1)%p + soil1(j)%man(1)%p
        sedp_attach = org_p + soil1(j)%mp(1)%act + soil1(j)%mp(1)%sta
        if (sedp_attach < 1.e-9) return

        wt1 = 10000. * soil(j)%phys(1)%bd * soil(j)%phys(1)%d
        if (hru(j)%hyd%erorgp > .001) then
          er = hru(j)%hyd%erorgp
        else
          er = enratio
        end if

        !! P concentration in eroded soil x enrichment x sediment yield (kg P/ha)
        sedp = 1000. * (sedp_attach * er / wt1) * sedyld(j) / hru(j)%area_ha
        if (sedp < 1.e-9) return
        rr = min(1., sedp / sedp_attach)
        keep = 1. - rr

        sedorgp(j) = rr * org_p
        sedminpa(j) = rr * soil1(j)%mp(1)%act
        sedminps(j) = rr * soil1(j)%mp(1)%sta

        soil1(j)%mp(1)%act = keep * soil1(j)%mp(1)%act
        soil1(j)%mp(1)%sta = keep * soil1(j)%mp(1)%sta
        soil1(j)%hact(1)%p = keep * soil1(j)%hact(1)%p
        soil1(j)%hsta(1)%p = keep * soil1(j)%hsta(1)%p
        soil1(j)%hs(1)%p = keep * soil1(j)%hs(1)%p
        soil1(j)%hp(1)%p = keep * soil1(j)%hp(1)%p
        soil1(j)%microb(1)%p = keep * soil1(j)%microb(1)%p
        soil1(j)%meta(1)%p = keep * soil1(j)%meta(1)%p
        soil1(j)%str(1)%p = keep * soil1(j)%str(1)%p
        soil1(j)%lig(1)%p = keep * soil1(j)%lig(1)%p
        soil1(j)%nonlig(1)%p = keep * soil1(j)%nonlig(1)%p
        soil1(j)%man(1)%p = keep * soil1(j)%man(1)%p

        call pbal_add (j, 1, pb_sed_org, sedorgp(j))
        call pbal_add (j, 1, pb_sed_min, sedminpa(j) + sedminps(j))

      return
      end subroutine nut_psed
