      subroutine pl_manure (ifrt, frt_kg, surf_frac)
      
!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    this subroutine applies N and P specified by date and
!!    amount in the management file (.mgt)
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

!!    ~ ~ ~ SUBROUTINES/FUNCTIONS CALLED ~ ~ ~
!!    SWAT: Erfc

!!    ~ ~ ~ ~ ~ ~ END SPECIFICATIONS ~ ~ ~ ~ ~ ~

      use mgt_operations_module
      use fertilizer_data_module
      use basin_module
      use soil_module
      use organic_mineral_mass_module
      use hru_module, only : ihru, fertn, fertp, fertnh3, fertno3, fertorgn, fertorgp, fertp,  &
        fertsolp
      
      use p_balance_module, only : pbal_add, pb_fert_min, pb_fert_org
      use plant_module, only : pcom
      use n_opts_module, only : fert_layer_fracs, cur_inject_dep
      use carbon_module, only : org_to_hs, man_c_applied
      use p_balance_module, only : nbal_add, nb_fert_min, nb_fert_org
      use n_opts_module, only : nh4_tag_add, k2_manure_mult
      implicit none 
      
      real:: rtof                         !none          |weighting factor used to partition the 
                                          !              |organic N & P concentration of septic effluent
                                          !              |between the fresh organic and the stable 
                                          !              |organic pools
      integer :: j = 0                    !none          |counter
      integer :: l = 0                    !none          |counter 
      integer, intent (in) :: ifrt        !              |fertilizer type from fert data base
      real, intent (in) :: surf_frac      !frac          |fraction of manure applied to the surface layer
                                          !              |(from chem_app.ops surf_frac for "manu"; 1.0 for "graz")
      real, intent (in) :: frt_kg         !kg/ha         |amount of fertilizer applied
      real :: fr_ly = 0.                  !              |fraction of fertilizer applied to layer
      
      !!added by zhang
      !!======================
      real :: hs_fr = 0.5         !frac          |manure organic matter sent directly to slow humus
      real :: lit_fr = 0.5        !frac          |manure organic matter sent to litter
      real :: org_n = 0.          !kg N/ha       |organic N in manure applied to the layer
      real :: org_p = 0.          !kg P/ha       |organic P in manure applied to the layer
      real :: org_c = 0.                       !organic carbon applied (kg C/ha)
      real :: meta_fr = 0.  !fraction of carbon in fertilizer that is allocated to metabolic litter C pool
      real :: meta_c = 0.                  !organic carbon allocated to metabolic litter C pool
      real :: meta_m = 0.        !fertilizer (including C and N) allocated into metabolic litter SOM pool
      real :: meta_n = 0.       !organic N allocated to metabolic litter N pool
      real :: str_c = 0.        !organic carbon allocated to structural litter C pool
      real :: str_m = 0.         !fertilizer (including C and N) allocated into structure litter SOM pool
      real :: c_n_fac = 0.        !function of C:N ratio in fertilizer
      real :: liq_manure_kg = 0.   !kilograms of the liquid portion of the manure 
      real :: liq_manure_mm = 0.   !mm/ha of of the liquid portion of the manure
      real :: frac_solids          !fraction of solids in manure which by definition is solids/(solids + liquids)
      real, dimension(100) :: fr_lys = 0. !fraction  |fraction of manure applied to each layer
      integer :: nl_fert = 2              !none      |deepest layer receiving manure
      real :: fr_mass              !fraction of dry weight applied.
      
      j = ihru
      
      rtof = man_coef%rtof
          
      !! add water to layer - mm = kg/ha * 1.0m3/t * ha/10,000m2 * 1,000mm/m
      !! or 
      !! 1 kg of water = 1liter * 1000cm^3/liter * 1000mm^3/cm^3 = 1,000,000 mm^3
      !! 1 hectare = 10,000m^2 x 1,000,000mm^2/m2 = 10,000,000,000 mm2
      !! 1 kg of water/ha = 1,000,000 mm^2 / 10,000,000,000 mm^2 = .0001 mm/ha
      !!
      !! frac_solids = solids/(solids + liquid)
      !! therefore: solids + liquid = solids/frac_solids
      !! therefore: liquid = solids/frac_solids - solids
      !! and
      !! frac_solids = 1 - frac_liquid 
      !! therefore: liquid = solids/(1 - frac_liquid) - solids
       
      frac_solids = (1. - manure_om(ifrt)%frac_water) 
      liq_manure_kg = frt_kg/(frac_solids) - frt_kg
      liq_manure_mm = liq_manure_kg * .0001 !this results in mm/ha units

      !! layer split (fert_layer_fracs): layer 2 by default; spread to inject_dep / fert_inc_dep
      !! when fert_inc_dep > 0 (nitrogen.bsn). cur_inject_dep is set by the caller.
      call fert_layer_fracs (j, surf_frac, cur_inject_dep, fr_lys, nl_fert)
      cur_inject_dep = 0.
      do l = 1, nl_fert
        fr_ly = fr_lys(l)
        if (fr_ly <= 0.) cycle
        
        fr_mass = fr_ly * frt_kg ! mass of applied manure in kg/ha to the soil layer

        ! soil(j)%phys(l)%st = soil(j)%phys(l)%st + fr_ly * frt_kg / 10.
        soil(j)%phys(l)%st = soil(j)%phys(l)%st + fr_ly * liq_manure_mm
        
        soil1(j)%mn(l)%no3 = soil1(j)%mn(l)%no3 + fr_mass *          &
            (1. - manure_om(ifrt)%fnh3n) * manure_om(ifrt)%fminn

        if (bsn_cc%cswat == 0) then
          soil1(j)%hact(l)%n = soil1(j)%hact(l)%n + (1. - rtof) * fr_mass * &
                        manure_om(ifrt)%forgn
          !! static model: rtof share of manure organic N and P to fresh soil residue instead of
          !! the diagnostic tot pool, where no process ever used it (P: earlier jrc fix; N: KD-104,
          !! jrc20261215b). With no plant community there is no residue slot, so N goes to active
          !! humus and P to stable humus P, the pools nut_nminrl mineralizes.
          if (pcom(j)%npl > 0) then
            soil1(j)%pl(1)%rsd(l)%abg%n = soil1(j)%pl(1)%rsd(l)%abg%n + rtof * fr_mass *   &
                        manure_om(ifrt)%forgn
            soil1(j)%pl(1)%rsd(l)%abg%p = soil1(j)%pl(1)%rsd(l)%abg%p + rtof * fr_mass *   &
                        manure_om(ifrt)%forgp
          else
            soil1(j)%hact(l)%n = soil1(j)%hact(l)%n + rtof * fr_mass * manure_om(ifrt)%forgn
            soil1(j)%hsta(l)%p = soil1(j)%hsta(l)%p + rtof * fr_mass * manure_om(ifrt)%forgp
          end if
          soil1(j)%hsta(l)%p = soil1(j)%hsta(l)%p + (1. - rtof) * fr_mass *  &
                        manure_om(ifrt)%forgp
        end if
        
        !! CENTURY (cswat = 2): manure organic matter is added ONCE, with C, N and P in the
        !! manure's own proportions: (1 - rtof) to slow humus (hs), rtof to litter split
        !! metabolic / structural by meta_fr (structural carries 17.5 % lignin). Previously C and
        !! N went to the man pool (never decomposed) AND to the litter pools, hs received N and P
        !! without C, and metabolic N used org_c x rtof x forgn x meta_fr (dimensionally wrong).
        if (bsn_cc%cswat == 2) then
          org_c = fr_mass * manure_om(ifrt)%fcbn
          man_c_applied = man_c_applied + org_c   !! jrc20261129d: reported by the caller (manu / graz)
          org_n = fr_mass * manure_om(ifrt)%forgn
          org_p = fr_mass * manure_om(ifrt)%forgp
          !! org_to_hs (carbon_init.bsn): direct-to-humus share; default 1 - rtof
          hs_fr = 1. - rtof
          if (org_to_hs >= 0.) hs_fr = org_to_hs
          lit_fr = 1. - hs_fr

          !! humus share
          soil1(j)%hs(l)%c = soil1(j)%hs(l)%c + hs_fr * org_c
          soil1(j)%hs(l)%m = soil1(j)%hs(l)%m + hs_fr * org_c / 0.58
          soil1(j)%hs(l)%n = soil1(j)%hs(l)%n + hs_fr * org_n
          soil1(j)%hs(l)%p = soil1(j)%hs(l)%p + hs_fr * org_p

          !! litter share: metabolic fraction from the manure C:N (original CENTURY form)
          c_n_fac = .175 * org_c / (fr_mass * (manure_om(ifrt)%fminn + manure_om(ifrt)%forgn) + 1.e-5)
          meta_fr = .85 - .018 * c_n_fac
          meta_fr = max(0.01, min(0.7, meta_fr))

          meta_c = lit_fr * meta_fr * org_c
          soil1(j)%meta(l)%c = soil1(j)%meta(l)%c + meta_c
          meta_m = meta_c / 0.58
          soil1(j)%meta(l)%m = soil1(j)%meta(l)%m + meta_m
          meta_n = lit_fr * meta_fr * org_n
          soil1(j)%meta(l)%n = soil1(j)%meta(l)%n + meta_n
          soil1(j)%meta(l)%p = soil1(j)%meta(l)%p + lit_fr * meta_fr * org_p

          str_c = lit_fr * (1. - meta_fr) * org_c
          soil1(j)%str(l)%c = soil1(j)%str(l)%c + str_c
          str_m = str_c / .58
          soil1(j)%str(l)%m = soil1(j)%str(l)%m + str_m
          soil1(j)%str(l)%n = soil1(j)%str(l)%n + lit_fr * (1. - meta_fr) * org_n
          soil1(j)%str(l)%p = soil1(j)%str(l)%p + lit_fr * (1. - meta_fr) * org_p
          !! lignin (17.5 % of structural C); str%c = nonlig%c + lig%c is reconstituted in cbn_zhang2
          soil1(j)%lig(l)%c = soil1(j)%lig(l)%c + str_c * .175
          soil1(j)%lig(l)%m = soil1(j)%lig(l)%m + str_m * .175
          soil1(j)%nonlig(l)%c = soil1(j)%nonlig(l)%c + str_c * (1. - .175)
        end if

        soil1(j)%mn(l)%nh4 = soil1(j)%mn(l)%nh4 + fr_mass *          &
            manure_om(ifrt)%fnh3n * manure_om(ifrt)%fminn

        soil1(j)%mp(l)%lab = soil1(j)%mp(l)%lab + fr_mass *          & 
            manure_om(ifrt)%fminp
        call pbal_add (j, l, pb_fert_min, fr_mass * manure_om(ifrt)%fminp)
        call pbal_add (j, l, pb_fert_org, fr_mass * manure_om(ifrt)%forgp)
        call nbal_add (j, l, nb_fert_min, fr_mass * manure_om(ifrt)%fminn)
        call nh4_tag_add (j, l, fr_mass * manure_om(ifrt)%fminn * manure_om(ifrt)%fnh3n, k2_manure_mult)
        call nbal_add (j, l, nb_fert_org, fr_mass * manure_om(ifrt)%forgn)

      end do 

!! summary calculations
      fertno3 = frt_kg * manure_om(ifrt)%fminn * (1. - manure_om(ifrt)%fnh3n)
      fertnh3 = frt_kg * (manure_om(ifrt)%fminn * manure_om(ifrt)%fnh3n)
      fertorgn = frt_kg * manure_om(ifrt)%forgn
      fertsolp = frt_kg * manure_om(ifrt)%fminp
      fertorgp = frt_kg * manure_om(ifrt)%forgp  
      fertn = fertn + frt_kg * (manure_om(ifrt)%fminn + manure_om(ifrt)%forgn)
      fertp = fertp + frt_kg * (manure_om(ifrt)%fminp + manure_om(ifrt)%forgp)
      
      return
      end subroutine pl_manure