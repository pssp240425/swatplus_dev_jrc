      subroutine nut_solp

!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    this subroutine calculates the amount of phosphorus lost from the soil
!!    profile in runoff and the movement of soluble phosphorus through the
!!    profile: percolation to the layer below, lateral flow, and tile flow.
!!
!!    Refactored (P balance):
!!    - dissolved labile P now leaves each layer in lateral flow (soil%ly%flat) when
!!      lat_solp_on (phosphorus.bsn). The mobile water of a layer is percolation +
!!      lateral flow; the P mobilized from it is split in proportion to the two flows.
!!      With lat_solp_on = .false. the percolation term is identical to the original.
!!    - every flux is booked by layer in p_balance_module.

!!    ~ ~ ~ INCOMING VARIABLES ~ ~ ~
!!    ihru          |none         |HRU number
!!    surfq(:)      |mm H2O       |surface runoff generated on day in HRU
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

      use basin_module
      use organic_mineral_mass_module
      use gwflow_module, only : gw_soil_flag, gw_solute_flag, hru_soil, gwflow_percsol
      use hru_module, only : hru, surqsolp, surfq, i_sep, ihru, qtile, gwsoilp 
      use soil_module
      use output_landscape_module
      use hydrograph_module, only : ht1
      use utils
      use time_module
      use carbon_module, only : lat_solp_on
      use p_balance_module, only : pbal_add, pb_gw_in, pb_runon, pb_surq, pb_perc_out, pb_perc_in,  &
                                   pb_lat, pb_tile, lat_solp_kgha
      
      implicit none 

      integer :: j = 0       !none          |HRU number
      integer :: jj = 0      !none          |counter
      real :: xx = 0.        !none          |variable to hold intermediate calculation
      real :: vap = 0.       !kg P/ha       |exponential coefficient for P leached and tile flow
      real :: plch = 0.      !kg P/ha       |amount of P leached from soil layer
      real :: pmob = 0.      !kg P/ha       |P mobilized by percolation + lateral flow
      real :: platq = 0.     !kg P/ha       |P leaving the layer in lateral flow
      real :: qlat = 0.      !mm            |lateral flow leaving the layer (tile water excluded)
      real :: qmob = 0.      !mm            |percolation + lateral flow
      real :: denom = 0.     !mm            |mixing volume term of the leaching equation
      integer :: ly = 0      !none       

      j = ihru
      if (allocated(lat_solp_kgha)) lat_solp_kgha(j) = 0.

      !rtb gwflow: add P mass transferred to soil profile from the aquifer
      if(gw_soil_flag.eq.1 .and. gw_solute_flag == 1) then
        do jj = 1,soil(j)%nly
          soil1(j)%mp(jj)%lab = soil1(j)%mp(jj)%lab + hru_soil(j,jj,2) !kg/ha
          gwsoilp(j) = gwsoilp(j) + hru_soil(j,jj,2) !HRU total
          call pbal_add (j, jj, pb_gw_in, hru_soil(j,jj,2))
        enddo
      endif
      
      hls_d(j)%surqsolp = 0.
      hls_d(j)%lchlabp = 0.
      hls_d(j)%tilelabp = 0.

      !! add soluble P from upland (run-on)
      soil1(j)%mp(1)%lab = soil1(j)%mp(1)%lab + ht1%solp !HAK/KDW
      call pbal_add (j, 1, pb_runon, ht1%solp)

      !! compute soluble P lost in surface runoff
      xx = soil(j)%phys(1)%bd * soil(j)%phys(1)%d * hru(j)%nut%phoskd
      surqsolp(j) = soil1(j)%mp(1)%lab  * surfq(j) / (xx + 1.)   !dont merge
      surqsolp(j) = Min(surqsolp(j), soil1(j)%mp(1)%lab)
      surqsolp(j) = Max(surqsolp(j), 0.)
      hls_d(j)%surqsolp = surqsolp(j)
      soil1(j)%mp(1)%lab = soil1(j)%mp(1)%lab - surqsolp(j)
      call pbal_add (j, 1, pb_surq, surqsolp(j))

      !! compute soluble P leaching, lateral flow and tile flow by layer
      do ly = 1, soil(j)%nly
       if (ly /= i_sep(j)) then
         if (soil1(j)%mp(ly)%lab < 1.e-10) then
           soil1(j)%mp(ly)%lab = 0.0  ! to prevent gfortran runtime error.
         endif
         denom = .01 * soil(j)%phys(ly)%st + .1 * hru(j)%nut%pperco *  soil(j)%phys(ly)%bd

         qlat = 0.
         if (lat_solp_on) then
           qlat = soil(j)%ly(ly)%flat
           if (ly == hru(j)%lumv%ldrain) qlat = qlat - qtile   !tile water handled below
           qlat = max(0., qlat)
         end if
         qmob = soil(j)%ly(ly)%prk + qlat

         plch = 0.
         platq = 0.
         if (qmob > 1.e-6 .and. denom > 1.e-10) then
           vap = -qmob / denom
           pmob = .001 * soil1(j)%mp(ly)%lab * (1. - exp_w(vap))
           pmob = Min(pmob, soil1(j)%mp(ly)%lab)
           plch = pmob * soil(j)%ly(ly)%prk / qmob
           platq = pmob - plch
         end if
         soil1(j)%mp(ly)%lab = soil1(j)%mp(ly)%lab - plch - platq
         call pbal_add (j, ly, pb_perc_out, plch)
         call pbal_add (j, ly, pb_lat, platq)
         if (allocated(lat_solp_kgha)) lat_solp_kgha(j) = lat_solp_kgha(j) + platq

         if (ly == soil(j)%nly) then
           hls_d(j)%lchlabp = plch
         else
           soil1(j)%mp(ly+1)%lab = soil1(j)%mp(ly+1)%lab + plch
           call pbal_add (j, ly+1, pb_perc_in, plch)
         endif
         
         if (ly == hru(j)%lumv%ldrain) then
           vap = -qtile / denom
           plch = .001 * soil1(j)%mp(ly)%lab * (1. - exp_w(vap))
           plch = Min(plch, soil1(j)%mp(ly)%lab)
           soil1(j)%mp(ly)%lab = soil1(j)%mp(ly)%lab - plch
           hls_d(j)%tilelabp = plch
           call pbal_add (j, ly, pb_tile, plch)
         endif
        endif
        
        !rtb gwflow: store phosphorus leaching concentration for gwflow module
        if(bsn_cc%gwflow == 1 .and. gw_solute_flag == 1) then
          gwflow_percsol(j,2) = hls_d(j)%lchlabp  
        endif
      end do

      return
      end subroutine nut_solp
