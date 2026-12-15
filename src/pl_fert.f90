      subroutine pl_fert (ifrt, frt_kg, fertop)
      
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
      use maximum_data_module, only : db_mx
      use organic_mineral_mass_module
      use hru_module, only : ihru, fertn, fertp, fertnh3, fertno3, fertorgn, fertorgp, fertp,  &
        fertsolp  

      use p_balance_module, only : pbal_add, pb_fert_min, pb_fert_org
      use p_balance_module, only : nbal_add, nb_fert_min, nb_fert_org
      use n_opts_module, only : fert_layer_fracs
      use n_opts_module, only : nh4_tag_add, k2_fert_factor
      use carbon_module, only : hsc_d
      implicit none 
      
      integer :: j = 0                    !none          |hru counter
      integer :: l = 0                    !none          |layer counter 
      integer, intent (in) :: ifrt        !              |fertilizer type from fert data base
      integer, intent (in) :: fertop      !              |fertilizer operation type
      real, intent (in) :: frt_kg         !kg/ha         |total mass of fertilizer applied
      real :: fr_ly = 0.                  !fraction      |fraction of fertilizer applied to layer
      real, dimension(100) :: fr_lys = 0. !fraction      |fraction of fertilizer applied to each layer
      integer :: nl_fert = 2              !none          |deepest layer receiving fertilizer
      integer :: im = 0                   !none          |manure_om counter
      logical, dimension(:), allocatable, save :: warned  !  |organic-entry warning written (one per entry)
      real :: co2_urea = 0.               !kg C/ha       |urea carbon emitted as CO2 on hydrolysis (cswat = 2)
      real, parameter :: urea_c_n = 0.43  !kg C/kg N     |C:N of urea, CO(NH2)2 (12.01 / 28.01)

      j = ihru

      !! jrc20261215b (urea proposal, 2026-12-15): fertilizer.frt is for commercial fertilizer only;
      !! manures and organic fertilizers go through manure_om.frt and manu, which carry their carbon.
      !!   org_n = urea-type (amide) N, hydrolyzed on application: it goes straight to ammonium in
      !!           every carbon mode, and under CENTURY its carbon (0.43 kg C per kg N) is emitted as
      !!           CO2 (reported in rsp_c). No organic matter enters a soil pool and no rtof split
      !!           is made (rtof belongs to manure, in pl_manure).
      !!   org_p = should be 0 (mineral fertilizer P is inorganic). If present it is added once, with
      !!           no carbon, to a pool that releases it: hsta%p (static), metabolic litter (CENTURY).
      if (fertdb(ifrt)%forgn > 0. .or. fertdb(ifrt)%forgp > 0.) then
        if (.not. allocated(warned)) then
          allocate (warned(0:db_mx%fertparm))
          warned = .false.
        end if
        if (.not. warned(ifrt)) then
          warned(ifrt) = .true.
          if (allocated(manure_om)) then
            do im = 1, size(manure_om)
              if (trim(manure_om(im)%name) == trim(fertdb(ifrt)%fertnm)) then
                write (9001,*) "WARNING: fert applies ", trim(fertdb(ifrt)%fertnm), ", which is also in",      &
                  " manure_om.frt; with fert its org_n is treated as urea N and no carbon is added.",           &
                  " Apply it with manu."
                exit
              end if
            end do
          end if
        end if
      end if

      !! add fertilizer to layer 1 (surf_frac) and the layers below (fert_layer_fracs: layer 2
      !! by default; spread to inject_dep / fert_inc_dep when fert_inc_dep > 0, nitrogen.bsn)
      call fert_layer_fracs (j, chemapp_db(fertop)%surf_frac, chemapp_db(fertop)%inject_dep, fr_lys, nl_fert)
      do l = 1, nl_fert
        fr_ly = fr_lys(l)
        if (fr_ly <= 0.) cycle

        !! mineral n and p
        soil1(j)%mn(l)%no3 = soil1(j)%mn(l)%no3 + fr_ly * frt_kg *          &
                       (1. - fertdb(ifrt)%fnh3n) * fertdb(ifrt)%fminn
        soil1(j)%mn(l)%nh4 = soil1(j)%mn(l)%nh4 + fr_ly * frt_kg *          &
                       fertdb(ifrt)%fnh3n * fertdb(ifrt)%fminn
        soil1(j)%mp(l)%lab = soil1(j)%mp(l)%lab + fr_ly * frt_kg *          & 
                       fertdb(ifrt)%fminp

        !! urea-type N: hydrolyzed on application, straight to ammonium
        soil1(j)%mn(l)%nh4 = soil1(j)%mn(l)%nh4 + fr_ly * frt_kg * fertdb(ifrt)%forgn

        !! org_p (should be 0): once, no carbon, to a releasing pool
        if (bsn_cc%cswat == 2) then
          soil1(j)%meta(l)%p = soil1(j)%meta(l)%p + fr_ly * frt_kg * fertdb(ifrt)%forgp
        else
          soil1(j)%hsta(l)%p = soil1(j)%hsta(l)%p + fr_ly * frt_kg * fertdb(ifrt)%forgp
        end if

        call pbal_add (j, l, pb_fert_min, fr_ly * frt_kg * fertdb(ifrt)%fminp)
        call pbal_add (j, l, pb_fert_org, fr_ly * frt_kg * fertdb(ifrt)%forgp)
        call nbal_add (j, l, nb_fert_min, fr_ly * frt_kg * fertdb(ifrt)%fminn)
        call nbal_add (j, l, nb_fert_org, fr_ly * frt_kg * fertdb(ifrt)%forgn)
        call nh4_tag_add (j, l, fr_ly * frt_kg * (fertdb(ifrt)%fminn * fertdb(ifrt)%fnh3n + fertdb(ifrt)%forgn), &
                          k2_fert_factor (fertdb(ifrt)%fertnm))
      end do

      !! urea carbon: emitted as CO2 on hydrolysis; enters no soil pool (cswat = 0 carbon is static)
      if (bsn_cc%cswat == 2 .and. fertdb(ifrt)%forgn > 0.) then
        co2_urea = urea_c_n * frt_kg * fertdb(ifrt)%forgn
        hsc_d(j)%rsp_c = hsc_d(j)%rsp_c + co2_urea
      end if

      !! summary calculations
      fertno3 = frt_kg * fertdb(ifrt)%fminn * (1. - fertdb(ifrt)%fnh3n)
      fertnh3 = frt_kg * (fertdb(ifrt)%fminn * fertdb(ifrt)%fnh3n)
      fertorgn = frt_kg * fertdb(ifrt)%forgn
      fertsolp = frt_kg * fertdb(ifrt)%fminp
      fertorgp = frt_kg * fertdb(ifrt)%forgp  
      fertn = fertn + frt_kg * (fertdb(ifrt)%fminn + fertdb(ifrt)%forgn)
      fertp = fertp + frt_kg * (fertdb(ifrt)%fminp + fertdb(ifrt)%forgp)
      
      return
      end subroutine pl_fert