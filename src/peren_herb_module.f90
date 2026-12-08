      module peren_herb_module
!!    jrc-peren: which plants get herbaceous-perennial turnover processes (pl_root_tov, pl_dormant
!!    dieback, pl_leaf_senes leaf turnover), and with what root-turnover rate.
!!      plant.bsn 'peren_herb -1'      -> off for every plant (original behaviour)
!!      plants.plt rt_tov > 0          -> on, with this rate; dieback = plants.plt bm_dieoff
!!      plants.plt rt_tov = 0          -> off for this plant
!!      rt_tov < 0 / column absent     -> plant.bsn rate (default 0.5) for every perennial with
!!                                        bm_tree_max = 0
!!    plant.bsn dorm_dieoff >= 0 overrides bm_dieoff for all plants that are on.
      use plant_data_module
      use plant_opts_module, only : peren_herb_on, peren_rt_tov, peren_dorm_dieoff
      implicit none
      contains
      logical function peren_crop (idp)
        integer, intent (in) :: idp
        peren_crop = .false.
        if (.not. peren_herb_on) return
        if (pldb(idp)%typ /= "perennial") return
        if (pldb(idp)%rt_tov > 0.) then
          peren_crop = .true.
        else if (pldb(idp)%rt_tov < 0.) then
          peren_crop = (pldb(idp)%bmx_peren <= 0.)
        end if
      end function peren_crop
      real function peren_rttov (idp)
        integer, intent (in) :: idp
        if (pldb(idp)%rt_tov > 0.) then
          peren_rttov = pldb(idp)%rt_tov
        else
          peren_rttov = peren_rt_tov
        end if
      end function peren_rttov
      real function peren_dieoff (idp)
        integer, intent (in) :: idp
        peren_dieoff = pldb(idp)%bm_dieoff
        if (peren_dorm_dieoff >= 0.) peren_dieoff = peren_dorm_dieoff
        peren_dieoff = max (0., amin1 (1., peren_dieoff))
      end function peren_dieoff
      end module peren_herb_module
