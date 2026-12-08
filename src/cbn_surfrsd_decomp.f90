      subroutine cbn_surfrsd_decomp

!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    this subroutine estimates daily nitrogen and phosphorus
!!    mineralization and immobilization considering fresh organic
!!    material (plant residue) and active and stable humus material

!!    ~ ~ ~ INCOMING VARIABLES ~ ~ ~
!!    name          |units         |definition
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    ihru          |none          |HRU number
!!    rsdco_pl(:)   |none          |plant residue decomposition coefficient. The
!!                                 |fraction of residue which will decompose in
!!                                 |a day assuming optimal moisture,
!!                                 |temperature, C:N ratio, and C:P ratio
!!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

!!    ~ ~ ~ OUTGOING VARIABLES ~ ~ ~
!!    name          |units         |definition
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

!!    ~ ~ ~ LOCAL DEFINITIONS ~ ~ ~
!!    name        |units         |definition
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

!!    ~ ~ ~ SUBROUTINES/FUNCTIONS CALLED ~ ~ ~
!!    Intrinsic: Max, Exp, Sqrt, Min, Abs

!!    ~ ~ ~ ~ ~ ~ END SPECIFICATIONS ~ ~ ~ ~ ~ ~

      use septic_data_module
      use basin_module
      use organic_mineral_mass_module
      use hru_module, only : ihru 
      use soil_module
      use plant_module
      use plant_data_module
      use carbon_module, only : cnr_cap, cnr_ref, cpr_cap, cpr_ref, surf_resp_frac, surf_lig_k, surf_lig_ref, soil_rsd_decay, abg_resp_frac, sfo_on, sfo_mix, sfo_k, &
        dom_frac, dom_jmax, dom_k
      use output_landscape_module, only : hnb_d
      use sfo_module, only : sfo, sfo_resp_c, sfo_alloc, sfo_to_hs
      use time_module
      
      use p_balance_module, only : pbal_add, pb_srsd_in
      use p_balance_module, only : nbal_add, nb_srsd_in
      implicit none 
       
      integer :: j = 0      !none          |HRU number
      real :: rmn1 = 0.     !kg N/ha       |amount of nitrogen moving from fresh organic
                            !              |to nitrate(80%) and active organic(20%)
                            !              |pools in layer
      real :: rmp = 0.      !              |to labile(80%) and organic(20%) pools in layer
      real :: xx = 0.       !varies        |variable to hold intermediate calculation result
      real :: csf = 0.      !none          |combined temperature/soil water factor
      real :: cnr = 0.      !              |carbon nitrogen ratio
      real :: cnrf = 0.     !              |carbon nitrogen ratio factor 
      real :: cpr = 0.      !              |carbon phosphorus ratio
      real :: cprf = 0.     !              |carbon phosphorus ratio factor
      real :: ca = 0.       !              |
      real :: decr = 0.     !              |
      integer :: ipl = 0    !none          |plant number in plant community
      integer :: idp = 0    !none          |plant number in plant data module
      real :: cdg = 0.      !none          |soil temperature factor
      real :: sut = 0.      !none          |soil water factor
      type (organic_mass) :: rsd_to_soil  !       |decomposed surface residue passed to layer 1 after surface respiration
      real :: rln_s = 0., lmf_s = 0., lsf_s = 0., rlr_s = 0., clg_s = 0.   !! jrc20261130a: direct-to-litter split
      real :: sfo_d = 0., sfo_x = 0., sfo_f = 0., sfo_n0 = 0., sfo_p0 = 0., sfo_rn = 0., sfo_rp = 0.   !! jrc20261207a
      type (organic_mass) :: sfo_mv
      real :: xdom = 0., jdom = 0., kdom = 0., ndom = 0., nres = 0., pdom = 0., nav = 0., jused = 0.   !! jrc20261205b
      j = ihru
      jused = 0.
      if (sfo_on == 1) call sfo_alloc (size(soil1))
      !zero transformations for summing layers
      hnb_d(j)%act_nit_n = 0.
      hnb_d(j)%org_lab_p = 0.
      hnb_d(j)%act_sta_n = 0.
      hnb_d(j)%denit = 0.
      hnb_d(j)%rsd_nitorg_n = 0.
      hnb_d(j)%rsd_laborg_p = 0.

      !! compute root and incorporated residue decomposition
      !! compute humus mineralization of organic soil pools 
        do ipl = 1, pcom(j)%npl
          ! mineralization can occur only if temp above 0 deg
          photo_decomp = photo_degrade_factor * pl_mass(j)%abg_rsd(ipl) 
          pl_mass(j)%abg_rsd(ipl) = pl_mass(j)%abg_rsd(ipl) - photo_decomp
          pl_mass(j)%abg_rsd_tot = pl_mass(j)%abg_rsd_tot - photo_decomp
          if (soil(j)%phys(1)%tmp > 0.) then
            !! compute soil water factor
            sut = .1 + .9 * Sqrt(soil(j)%phys(1)%st / soil(j)%phys(1)%fc)
            sut = Max(.05, sut)

            !!compute soil temperature factor
            xx = soil(j)%phys(1)%tmp
            cdg = .9 * xx / (xx + Exp(9.93 - .312 * xx)) + .1
            cdg = Max(.1, cdg)

            !! compute combined factor
            xx = cdg * sut
            if (xx < 0.) xx = 0.
            if (xx > 1.e6) xx = 1.e6
            csf = Sqrt(xx)

            !! compute residue decomp and mineralization of surface residue
            rmn1 = 0.
            rmp = 0.
            if (pl_mass(j)%abg_rsd(ipl)%n > 1.e-4) then
              cnr = pl_mass(j)%abg_rsd(ipl)%c / pl_mass(j)%abg_rsd(ipl)%n
              if (cnr > cnr_cap) cnr = cnr_cap
              cnrf = Exp(-.693 * (cnr - cnr_ref) / cnr_ref)
            else
              cnrf = 1.
            end if
            
            if (pl_mass(j)%abg_rsd(ipl)%p > 1.e-4) then
              cpr = pl_mass(j)%abg_rsd(ipl)%c / pl_mass(j)%abg_rsd(ipl)%p
              if (cpr > cpr_cap) cpr = cpr_cap
              cprf = Exp(-.693 * (cpr - cpr_ref) / cpr_ref)
            else
              cprf = 1.
            end if

            ca = Min(cnrf, cprf, 1.)
            
            idp = pcom(j)%plcur(ipl)%idplt 
            decr = pldb(idp)%rsdco_pl * ca * csf
            decr = Max(bsn_prm%decr_min, decr)
            !! jrc20261129b: lignin scaling of the surface decay rate (CENTURY-style), relative to surf_lig_ref.
            !! Applied after the decr_min floor so high C:N residue (cotton, small-grain straw) sitting at the floor
            !! is still differentiated by lignin (29a applied it before the floor, where cotton never responded).
            if (surf_lig_k > 0.) then
              if (allocated(res_part_fracs)) decr = decr * Exp(-surf_lig_k * (res_part_fracs(idp)%lig_frac_abg - surf_lig_ref))
            end if
            decr = Min(decr, 1.)
            decomp = decr * pl_mass(j)%abg_rsd(ipl)
            pl_mass(j)%abg_rsd(ipl) = pl_mass(j)%abg_rsd(ipl) - decomp
            pl_mass(j)%abg_rsd_tot = pl_mass(j)%abg_rsd_tot - decomp
            !! jrc20261128a: surface (fungal) respiration - a fraction of the decomposed C (and the matching mass)
            !! is respired at the surface; N and P pass to layer 1 unchanged (no surface mineralization).
            rsd_to_soil = decomp
            !! jrc20261205b: dissolved / microbial route (Cotrufo et al. 2015) - part of the decomposed C goes straight to
            !! layer-1 slow humus, saturating at dom_jmax per day; the rest (particulate route) continues as before
            if (dom_frac > 0. .and. decomp%c > 1.e-9) then
              xdom = dom_frac * decomp%c
              if (dom_jmax > 0.) then
                kdom = dom_k
                if (kdom <= 0.) kdom = dom_jmax
                jdom = dom_jmax * xdom / (kdom + xdom)
                jdom = Min(jdom, Max(0., dom_jmax - jused))
              else
                jdom = xdom
              end if
              if (soil1(j)%hs(1)%c > 1.e-6) then
                ndom = jdom * soil1(j)%hs(1)%n / soil1(j)%hs(1)%c
                pdom = jdom * soil1(j)%hs(1)%p / soil1(j)%hs(1)%c
              else
                ndom = jdom / 10.
                pdom = jdom / 80.
              end if
              nav = decomp%n + Max(0., soil1(j)%mn(1)%no3)
              if (ndom > nav .and. ndom > 0.) then
                jdom = jdom * nav / ndom
                pdom = pdom * nav / ndom
                ndom = nav
              end if
              pdom = Min(pdom, decomp%p)
              nres = Min(ndom, decomp%n)
              soil1(j)%mn(1)%no3 = Max(0., soil1(j)%mn(1)%no3 - (ndom - nres))
              soil1(j)%hs(1)%c = soil1(j)%hs(1)%c + jdom
              soil1(j)%hs(1)%n = soil1(j)%hs(1)%n + ndom
              soil1(j)%hs(1)%p = soil1(j)%hs(1)%p + pdom
              soil1(j)%hs(1)%m = soil1(j)%hs(1)%m + jdom * decomp%m / decomp%c
              rsd_to_soil%m = Max(0., decomp%m - jdom * decomp%m / decomp%c)
              rsd_to_soil%c = Max(0., decomp%c - jdom)
              rsd_to_soil%n = decomp%n - nres
              rsd_to_soil%p = decomp%p - pdom
              jused = jused + jdom
            end if
            rsd_to_soil%c = rsd_to_soil%c * (1. - surf_resp_frac)
            rsd_to_soil%m = rsd_to_soil%m * (1. - surf_resp_frac)
            if (sfo_on == 1) then
              !! jrc20261207a: decomposition products stay at the surface (surface organic layer, not soil)
              sfo(j) = sfo(j) + rsd_to_soil
            else if (soil_rsd_decay == 1 .and. allocated(res_part_fracs)) then
              !! jrc20261130a: material decomposed at the surface is already broken down -> straight to layer-1
              !! metabolic/structural litter (CENTURY lignin/N split), not back into the buried-residue pool,
              !! which would decay and respire it a second time
              rsd_to_soil%c = rsd_to_soil%c * (1. - abg_resp_frac)   !! jrc20261204a (soil_rsd_decay 1 path)
              rsd_to_soil%m = rsd_to_soil%m * (1. - abg_resp_frac)
              clg_s = res_part_fracs(idp)%lig_frac_abg
              rln_s = clg_s * rsd_to_soil%m / (rsd_to_soil%n + 1.e-5)
              lmf_s = Max(0.01, Min(0.7, 0.85 - 0.018 * rln_s))
              lsf_s = 1. - lmf_s
              rlr_s = Min(Min(0.8, clg_s), lsf_s)
              soil1(j)%meta(1) = soil1(j)%meta(1) + lmf_s * rsd_to_soil
              soil1(j)%str(1)  = soil1(j)%str(1)  + lsf_s * rsd_to_soil
              soil1(j)%lig(1)  = soil1(j)%lig(1)  + rlr_s * rsd_to_soil
              soil1(j)%nonlig(1)%c = soil1(j)%nonlig(1)%c + (lsf_s - rlr_s) * rsd_to_soil%c
            else
              soil1(j)%pl(ipl)%rsd(1)%abg = soil1(j)%pl(ipl)%rsd(1)%abg + rsd_to_soil
            end if
            call pbal_add (j, 1, pb_srsd_in, decomp%p)
            call nbal_add (j, 1, nb_srsd_in, decomp%n)

            !! flush the surface residue pool to zero once it drifts below 1.e-10.
            !! abg_rsd is decremented by `decomp` every day, so without this it decays
            !! asymptotically into denormal territory and gfortran raises underflow.
            if (pl_mass(j)%abg_rsd(ipl)%m < 1.e-10) pl_mass(j)%abg_rsd(ipl)%m = 0.0
            if (pl_mass(j)%abg_rsd(ipl)%c < 1.e-10) pl_mass(j)%abg_rsd(ipl)%c = 0.0
            if (pl_mass(j)%abg_rsd(ipl)%n < 1.e-10) pl_mass(j)%abg_rsd(ipl)%n = 0.0
            if (pl_mass(j)%abg_rsd(ipl)%p < 1.e-10) pl_mass(j)%abg_rsd(ipl)%p = 0.0

          end if    ! soil temp > 0
          
        end do      ! ipl = 1, pcom(j)%npl

        !! jrc20261207a: surface organic layer - decay (respired; N, P to layer-1 mineral pools) and faunal mixing into
        !! layer-1 slow humus (no CO2), both x the surface temp-water factor of the residue routine
        if (sfo_on == 1) then
          if (soil(j)%phys(1)%tmp > 0. .and. sfo(j)%c > 1.e-9) then
            sut = Max(.05, .1 + .9 * Sqrt(soil(j)%phys(1)%st / soil(j)%phys(1)%fc))
            xx = soil(j)%phys(1)%tmp
            cdg = Max(.1, .9 * xx / (xx + Exp(9.93 - .312 * xx)) + .1)
            sfo_f = Sqrt(Max(0., cdg * sut))
            sfo_d = Min(1., sfo_k * sfo_f)
            !! decay respires C (and mass) but keeps N and P (microbial processing narrows C:N, as the DayCent surface
            !! chain does); N / P above the layer-1 slow-humus N:C / P:C are released to layer-1 nitrate / labile P
            sfo_resp_c(j) = sfo_resp_c(j) + sfo_d * sfo(j)%c
            sfo(j)%c = (1. - sfo_d) * sfo(j)%c; sfo(j)%m = (1. - sfo_d) * sfo(j)%m
            sfo_rn = 0.1; sfo_rp = 0.0125
            if (soil1(j)%hs(1)%c > 1.e-6) then
              sfo_rn = soil1(j)%hs(1)%n / soil1(j)%hs(1)%c; sfo_rp = soil1(j)%hs(1)%p / soil1(j)%hs(1)%c
            end if
            if (sfo(j)%n > sfo_rn * sfo(j)%c) then
              soil1(j)%mn(1)%no3 = soil1(j)%mn(1)%no3 + (sfo(j)%n - sfo_rn * sfo(j)%c); sfo(j)%n = sfo_rn * sfo(j)%c
            end if
            if (sfo(j)%p > sfo_rp * sfo(j)%c) then
              soil1(j)%mp(1)%lab = soil1(j)%mp(1)%lab + (sfo(j)%p - sfo_rp * sfo(j)%c); sfo(j)%p = sfo_rp * sfo(j)%c
            end if
            sfo_x = Min(1., sfo_mix * sfo_f)
            sfo_mv = sfo_x * sfo(j)
            sfo_n0 = sfo_mv%n; sfo_p0 = sfo_mv%p
            call sfo_to_hs (j, 1, sfo_mv)          !! enters slow humus at its C:N / C:P; sfo_mv%c may shrink (N limit)
            sfo(j)%c = Max(0., sfo(j)%c - sfo_mv%c); sfo(j)%m = Max(0., sfo(j)%m - sfo_mv%m)
            sfo(j)%n = Max(0., sfo(j)%n - sfo_n0);   sfo(j)%p = Max(0., sfo(j)%p - sfo_p0)
          end if
          if (time%end_yr == 1) write (9124, '(2i6,4f12.3)') time%yrc, j, sfo(j)%c, sfo(j)%n, sfo(j)%p, sfo_resp_c(j)
        end if

      return
      end subroutine cbn_surfrsd_decomp
