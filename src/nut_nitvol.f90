      subroutine nut_nitvol

!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    this subroutine estimates daily mineralization (NH3 to NO3)
!!    and volatilization of NH3

      use septic_data_module
      use basin_module
      use organic_mineral_mass_module
      use hru_module, only : ihru, i_sep, isep
      use soil_module
      
      use p_balance_module, only : nbal_add, nbal_add_prof, nbal_bracket_begin, nbal_bracket_end, nbal_mark, &
           nb_fert_min, nb_fert_org, nb_srsd_in, nb_atmo, nb_gw_in, nb_perc_in, nb_mineral, nb_immob, &
           nb_nitrif, nb_uptake, nb_volat, nb_denit, nb_perc_out, nb_lat, nb_tile, nb_surq, nb_sed_org, &
           nb_cbn_err, np_fixn, np_lat_orgn, np_sedorgn_rep, nb_n2o_nit, np_n2o_tot
      use n_opts_module, only : n2o_nit_opt, n2o_nit_frac, nh4_tag_mult, nh4_tag_scale
      implicit none 
      
      
      
      
      external :: ee
      integer :: j = 0            !none          |HRU number
      integer :: k = 0            !none          |counter 
      real :: sw25 = 0.           !              |
      real :: swwp = 0.           !              |  
      real :: swf = 0.            !cfu           |fraction of manure containing active colony forming units 
      real :: xx = 0.             !              | 
      real :: dmidl = 0.          !              | 
      real :: dpf = 0.            !              |  
      real :: akn = 0.            !              | 
      real :: akv = 0.            !              | 
      real :: rnv = 0.            !              |
      real :: nh4_0 = 0.          !kg N/ha       |layer NH4 before nitrification and volatilization
      real :: n2o_nit = 0.        !kg N/ha       |N2O-N emitted from nitrification in layer
      real :: rnit = 0.           !kg N/ha       |amount of nitrogen moving from the NH3 to the
                                  !              |NO3 pool (nitrification) in the layer
      real :: rvol = 0.           !kg N/ha       |amount of nitrogen lost from the NH3 pool due
                                  !              |to volatilization
      real :: tf = 0.             !              | 
      real :: cecf = 0.15         !none          |volatilization CEC factor 
 
      j = 0
      j = ihru 

      do k = 1, soil(j)%nly
        nh4_0 = soil1(j)%mn(k)%nh4
        tf = 0.
        tf = .41 * (soil(j)%phys(k)%tmp - 5.) / 10.

        if (soil1(j)%mn(k)%nh4 > 0. .and. tf >= 0.001) then
          sw25 = 0.
          swwp = 0.
          sw25 = soil(j)%phys(k)%wpmm + 0.25 * soil(j)%phys(k)%fc
          swwp = soil(j)%phys(k)%wpmm + soil(j)%phys(k)%st
          if (swwp < sw25) then
            swf = 0.
            swf=(swwp-soil(j)%phys(k)%wpmm)/(sw25-soil(j)%phys(k)%wpmm)
          else
            swf = 1.
          endif

          if (k == 1) then
            xx = 0.
          else
            xx = soil(j)%phys(k-1)%d
          endif

          dmidl = (soil(j)%phys(k)%d + xx) / 2.
          dpf = 1. - dmidl / (dmidl + Exp(4.706 - .0305 * dmidl))
          akn = tf * swf
          akv = tf * dpf * cecf
          rnv = soil1(j)%mn(k)%nh4 * (1. - Exp(-akn - akv))
          rnit = 1. - Exp(-akn)
          rvol = 1. - Exp(-akv)

          !! calculate nitrification (NH3 => NO3)
          !! apply septic algorithm only to active septic systems
          if(k/=i_sep(j).or.sep(isep)%opt /= 1) then  ! J.Jeong for septic, biozone layer
             if (rvol + rnit > 1.e-6) then
               rvol = rnv * rvol / (rvol + rnit)
               rnit = rnv - rvol
               if (rnit < 0.) rnit = 0.
               soil1(j)%mn(k)%nh4 = Max(1.e-6, soil1(j)%mn(k)%nh4 - rnit)
             endif
             if (soil1(j)%mn(k)%nh4 < 0.) then
               rnit = rnit + soil1(j)%mn(k)%nh4
               soil1(j)%mn(k)%nh4 = 0.
             endif
             !! nitrification N2O (n2o_nit_opt = 1, R_CENTURY): part of the nitrified N leaves as N2O
             n2o_nit = 0.
             if (n2o_nit_opt > 0 .and. rnit > 0.) then
               n2o_nit = min(rnit, rnit * n2o_nit_frac (j, soil(j)%phys(k)%st, soil(j)%phys(k)%fc,    &
                         soil(j)%phys(k)%wpmm, soil(j)%phys(k)%tmp, soil(j)%ly(k)%ph,                 &
                         soil(j)%phys(k)%por, soil(j)%phys(k)%thick, nh4_tag_mult (j, k, nh4_0)))
             end if
             soil1(j)%mn(k)%no3 = soil1(j)%mn(k)%no3 + rnit - n2o_nit
             call nbal_add (j, k, nb_nitrif, rnit)
             if (n2o_nit > 0.) then
               call nbal_add (j, k, nb_n2o_nit, n2o_nit)
               call nbal_add_prof (j, np_n2o_tot, n2o_nit)
             end if

             !! calculate ammonia volatilization
             soil1(j)%mn(k)%nh4 = Max(1.e-6, soil1(j)%mn(k)%nh4 - rvol)
             if (soil1(j)%mn(k)%nh4 < 0.) then
               rvol = rvol + soil1(j)%mn(k)%nh4
               soil1(j)%mn(k)%nh4 = 0.
             endif
             call nbal_add (j, k, nb_volat, rvol)
             !! N-form tags follow the NH4 that is left after nitrification and volatilization
             if (nh4_0 > 1.e-9) call nh4_tag_scale (j, k, soil1(j)%mn(k)%nh4 / nh4_0)
          end if
        end if

      end do

      return
      end subroutine nut_nitvol