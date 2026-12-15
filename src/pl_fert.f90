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
      implicit none 
      
      real :: rtof             !none          |weighting factor used to partition the 
                                          !              |organic N & P concentration of septic effluent
                                          !              |between the fresh organic and the stable organic pools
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
      logical :: organic_flag

      organic_flag = .false.
      j = ihru
      rtof = man_coef%rtof

      !! fertilizer.frt has no carbon fraction, so no carbon is added from it (jrc20261215a; the
      !! earlier forgn x 10 estimate gave a pure organic-N product several kg C per kg applied).
      !! Organic N and P are added once: CENTURY - to metabolic litter, which releases them over
      !! weeks to months; static model - rtof to fresh residue, 1 - rtof to stable humus (hsta,
      !! the humus pool nut_nminrl mineralizes). Manures belong in manure_om.frt, applied with manu.
      if (fertdb(ifrt)%forgn > 0. .or. fertdb(ifrt)%forgp > 0.) then
        if (bsn_cc%cswat == 2) organic_flag = .true.
        if (.not. allocated(warned)) then
          allocate (warned(0:db_mx%fertparm))
          warned = .false.
        end if
        if (.not. warned(ifrt)) then
          warned(ifrt) = .true.
          write (9001,*) "WARNING: fert applies ", trim(fertdb(ifrt)%fertnm), " (fertilizer.frt) with organic N/P;", &
            " its organic N and P are added but no carbon (fertilizer.frt has none).",                          &
            " If it is a manure, list it in manure_om.frt with its fcbn and apply it with manu."
          if (allocated(manure_om)) then
            do im = 1, size(manure_om)
              if (trim(manure_om(im)%name) == trim(fertdb(ifrt)%fertnm)) then
                write (9001,*) "WARNING: ", trim(fertdb(ifrt)%fertnm), " is also in manure_om.frt;",              &
                  " apply it with manu to add its carbon."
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

        !! add mineral n and p for all methods
        soil1(j)%mn(l)%no3 = soil1(j)%mn(l)%no3 + fr_ly * frt_kg *          &
                       (1. - fertdb(ifrt)%fnh3n) * fertdb(ifrt)%fminn
        soil1(j)%mn(l)%nh4 = soil1(j)%mn(l)%nh4 + fr_ly * frt_kg *          &
                       fertdb(ifrt)%fnh3n * fertdb(ifrt)%fminn
        soil1(j)%mp(l)%lab = soil1(j)%mp(l)%lab + fr_ly * frt_kg *          & 
                       fertdb(ifrt)%fminp

        !! static carbon: rtof share of organic N and P to the (diagnostic) total pool
        if (bsn_cc%cswat /= 2) then
          soil1(j)%tot(l)%n = soil1(j)%tot(l)%n + rtof * fr_ly * frt_kg *     &
                         fertdb(ifrt)%forgn
          soil1(j)%tot(l)%p = soil1(j)%tot(l)%p + rtof * fr_ly * frt_kg *     &
                         fertdb(ifrt)%forgp
        end if

        !! for stable carbon - rtof to fresh residue, (1-rtof) to humus
        if (bsn_cc%cswat == 0) then
          soil1(j)%pl(1)%rsd(l)%abg%n = soil1(j)%pl(1)%rsd(l)%abg%n + rtof * fr_ly *            &
                       frt_kg * fertdb(ifrt)%forgn
          soil1(j)%pl(1)%rsd(l)%abg%p = soil1(j)%pl(1)%rsd(l)%abg%p + rtof * fr_ly * frt_kg *   &
                       fertdb(ifrt)%forgp
          soil1(j)%hact(l)%n = soil1(j)%hact(l)%n + (1. - rtof) * fr_ly *               &
                       frt_kg * fertdb(ifrt)%forgn
          !! D1 fix: was "hact(l)%p = hsta(l)%p + ...", which overwrote the active pool.
          !! hsta is the humus P pool that mineralizes and erodes in the static model.
          soil1(j)%hsta(l)%p = soil1(j)%hsta(l)%p + (1. - rtof) * fr_ly * frt_kg *      &
                       fertdb(ifrt)%forgp
        end if
        
        !! CENTURY: organic N and P once, to metabolic litter, without carbon. Metabolic N and P leave
        !! in proportion to the metabolic C decomposed (nut_np_flow), so they are released at the
        !! metabolic rate; with low-C:N N most is mineralized as it goes.
        if (organic_flag) then
          soil1(j)%meta(l)%n = soil1(j)%meta(l)%n + fr_ly * frt_kg * fertdb(ifrt)%forgn
          soil1(j)%meta(l)%p = soil1(j)%meta(l)%p + fr_ly * frt_kg * fertdb(ifrt)%forgp
          soil1(j)%tot(l)%n = soil1(j)%tot(l)%n + fr_ly * frt_kg * fertdb(ifrt)%forgn
          soil1(j)%tot(l)%p = soil1(j)%tot(l)%p + fr_ly * frt_kg * fertdb(ifrt)%forgp
        end if

        call pbal_add (j, l, pb_fert_min, fr_ly * frt_kg * fertdb(ifrt)%fminp)
        call nbal_add (j, l, nb_fert_min, fr_ly * frt_kg * fertdb(ifrt)%fminn)
        call nh4_tag_add (j, l, fr_ly * frt_kg * fertdb(ifrt)%fminn * fertdb(ifrt)%fnh3n, k2_fert_factor (fertdb(ifrt)%fertnm))
        if (bsn_cc%cswat == 0 .or. organic_flag) call nbal_add (j, l, nb_fert_org, fr_ly * frt_kg * fertdb(ifrt)%forgn)
        if (bsn_cc%cswat == 0 .or. organic_flag) then
          call pbal_add (j, l, pb_fert_org, fr_ly * frt_kg * fertdb(ifrt)%forgp)
        end if
        
      end do 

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