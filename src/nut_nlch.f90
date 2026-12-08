      subroutine nut_nlch
      
!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    this subroutine simulates the loss of nitrate via surface runoff, 
!!    lateral flow, tile flow, and percolation out of the profile

!!    ~ ~ ~ INCOMING VARIABLES ~ ~ ~
!!    name        |units         |definition
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    nperco      |none          |nitrate percolation coefficient (0-1)
!!                               |0:concentration of nitrate in surface runoff
!!                               |  is zero
!!                               |1:surface runoff has same concentration of
!!                               |  nitrate as percolate
!!    surfq(:)    |mm H2O        |surface runoff generated on day in HRU
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

!!    ~ ~ ~ OUTGOING VARIABLES ~ ~ ~
!!    name        |units         |definition
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

!!    ~ ~ ~ LOCAL DEFINITIONS ~ ~ ~
!!    name        |units         |definition
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~
!!    ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~

!!    ~ ~ ~ SUBROUTINES/FUNCTIONS CALLED ~ ~ ~
!!    Intrinsic: Exp, Max, Min

!!    ~ ~ ~ ~ ~ ~ END SPECIFICATIONS ~ ~ ~ ~ ~ ~

      use basin_module
      use organic_mineral_mass_module
      use hru_module, only : hru, latno3, percn, surqno3, tileno3, surfq, ihru, qtile, gwsoiln
      use gwflow_module, only : gw_soil_flag,gw_solute_flag,hru_soil
      use soil_module
      
      use p_balance_module, only : nbal_add, nb_gw_in, nb_perc_in, nb_surq, nb_tile, nb_lat, nb_perc_out
      implicit none 

      integer :: j = 0     !none          |HRU number
      integer :: jj = 0    !none          |counter 
      integer :: jlo = 0   !none          |counter for taking tile no3 from lower layers
      real :: sro = 0.     !mm H2O        |surface runoff 
      real :: ssfnlyr = 0. !kg N/ha       |nitrate transported in lateral flow from layer
      real :: percnlyr = 0.  !kg N/ha       |nitrate leached to next lower layer with
                           !              |percolation
      real :: vv = 0.      !mm H2O        |water mixing with nutrient in layer
      real :: vno3 = 0.    !              |
      real :: co = 0.      !kg N/mm       |concentration of nitrate in solution
      real :: ww = 0.      !varies        |variable to hold intermediate calculation
      real :: ul_sum = 0.  !mm            |sum of porosity in tile layer to lowest layer
      real :: no3_sum = 0. !kg/ha         |sum of no3 in tile layer to lowest layer
      real :: tile_ly = 0.     !kg N/ha       |tile NO3 taken from one layer
      real :: tileno3_left = 0.!kg/ha         |remaining no3 if not available from layers below tile
      real :: st_sum = 0.
      !! NLCH_LAG switch (env var, default 2 since jrc20261122a): 0 = original same-day cascade through all layers;
      !! 1 = NO3 entering a layer from above is added after that layer leaches (max one layer per day);
      !! 2 = displacement limit: inflow passes through a layer the same day only while the remaining
      !!     water budget (half the day's percolate from the source layer) exceeds the layer's mobile
      !!     volume (1 - anion_excl) * ul; otherwise it is added after the layer leaches.
      integer, save :: nlch_lag = -1
      character(len=16) :: envval = ""
      integer :: envlen = 0, envstat = 0
      real :: pin = 0.     !kg N/ha       |nitrate arriving from the layer above
      real :: wbud = 0.    !mm H2O        |remaining same-day water budget carrying pin
      real :: vmob = 0.    !mm H2O        |mobile water volume of the layer
      logical :: same_day = .true.

      j = ihru

      
      !rtb gwflow: add nitrate mass transferred to soil profile from the aquifer
      if (gw_soil_flag == 1 .and. gw_solute_flag == 1) then
        do jj = 1, soil(j)%nly
          soil1(j)%mn(jj)%no3 = soil1(j)%mn(jj)%no3 + hru_soil(j,jj,1) !kg/ha
          call nbal_add (j, jj, nb_gw_in, hru_soil(j,jj,1))
          gwsoiln(j) = gwsoiln(j) + hru_soil(j,jj,1) !HRU total
        enddo
      endif
      
      if (nlch_lag < 0) then
        nlch_lag = 2
        call get_environment_variable("NLCH_LAG", envval, envlen, envstat)
        if (envstat == 0 .and. envlen > 0) read (envval, *, iostat=envstat) nlch_lag
        if (envstat /= 0 .or. nlch_lag < 0 .or. nlch_lag > 2) nlch_lag = 2
        if (nlch_lag /= 2) write (*,*) "nut_nlch: NLCH_LAG override =", nlch_lag
      end if

      percnlyr = 0.
      wbud = 0.

      do jj = 1, soil(j)%nly

        !! add nitrate leached from layer above
        pin = percnlyr
        vmob = (1. - soil(j)%anion_excl) * soil(j)%phys(jj)%ul
        select case (nlch_lag)
        case (1)
          same_day = .false.
        case (2)
          same_day = (wbud >= vmob)
        case default
          same_day = .true.
        end select
        if (jj > 1) call nbal_add (j, jj, nb_perc_in, pin)
        if (same_day) then
          soil1(j)%mn(jj)%no3 = soil1(j)%mn(jj)%no3 + pin
          wbud = wbud - vmob
        end if
        if (soil1(j)%mn(jj)%no3 < 1.e-6) soil1(j)%mn(jj)%no3 = 0.0

        !! determine concentration of nitrate in mobile water
        if (jj == 1) then
          sro = surfq(j)
        else
          sro = 0.
        end if
        vv = soil(j)%ly(jj)%prk + sro + soil(j)%ly(jj)%flat + 1.e-10
        if (hru(j)%lumv%ldrain == jj) vv = vv + qtile
        ww = -vv / ((1. - soil(j)%anion_excl) * soil(j)%phys(jj)%ul)
        if (ww < -80.0) then   ! This check was added to prevent gfortran aborting on the Exp(ww) function below.
          ww = -80
        endif
        vno3 = soil1(j)%mn(jj)%no3 * (1. - Exp(ww))
        co = Max(vno3 / vv, 0.)     !kg/ha/mm (if * 100 = ppm)

        !! calculate nitrate in surface runoff
        if (jj == 1) then
          surqno3(j) = surfq(j) * hru(j)%nut%nperco * co
          surqno3(j) = Min(surqno3(j), soil1(j)%mn(jj)%no3)
          soil1(j)%mn(jj)%no3 = max(0.0001,soil1(j)%mn(jj)%no3 - surqno3(j))
          call nbal_add (j, 1, nb_surq, surqno3(j))
        endif

        !! calculate nitrate in tile flow 
        if (hru(j)%lumv%ldrain == jj .and. qtile > 0.) then
          !! take no3 from tile layer and all lower layers
          !! assume rising water table will move nitrates up
          ul_sum = 0.
          no3_sum = 0.
          st_sum = 0.
          do jlo = jj, soil(j)%nly
            ul_sum = ul_sum + soil(j)%phys(jlo)%ul
            no3_sum = no3_sum + soil1(j)%mn(jlo)%no3
            st_sum = st_sum + soil(j)%phys(jlo)%st
          end do
          vv = qtile
          ww = -vv / ((1. - soil(j)%anion_excl) * ul_sum)
          vno3 = no3_sum * (1. - Exp(ww))
          co = Max(vno3 / vv, 0.)     !kg/ha/mm (if * 100 = ppm)
          tileno3(j) = co * hru(j)%nut%nperco_lchtile  * qtile
          !! subtract tile no3 from soil layers
          tileno3_left = tileno3(j)
          do jlo = jj, soil(j)%nly
            tile_ly = min(tileno3_left, max(0., soil1(j)%mn(jlo)%no3))
            soil1(j)%mn(jlo)%no3 = soil1(j)%mn(jlo)%no3 - tileno3_left
            if (soil1(j)%mn(jlo)%no3 < 0.) then
              tileno3_left = - soil1(j)%mn(jlo)%no3
              soil1(j)%mn(jlo)%no3 = 0.
            else
              tileno3_left = 0.
            end if
            call nbal_add (j, jlo, nb_tile, tile_ly)
          end do
          tileno3(j) = tileno3(j) - tileno3_left 
        end if

        !! calculate nitrate in lateral flow
        if (jj == 1) then
          ssfnlyr = co * soil(j)%ly(jj)%flat
        else
          ssfnlyr = co * soil(j)%ly(jj)%flat
        end if
        ssfnlyr = Min(ssfnlyr, soil1(j)%mn(jj)%no3)
        latno3(j) = latno3(j) + ssfnlyr
        soil1(j)%mn(jj)%no3 = max(0.0001,soil1(j)%mn(jj)%no3 - ssfnlyr)
        call nbal_add (j, jj, nb_lat, ssfnlyr)

        !! calculate nitrate in percolate
        percnlyr = co * soil(j)%ly(jj)%prk
        percnlyr = Min(percnlyr, soil1(j)%mn(jj)%no3)
        soil1(j)%mn(jj)%no3 = max(0.0001,soil1(j)%mn(jj)%no3 - percnlyr)
        call nbal_add (j, jj, nb_perc_out, percnlyr)
        ! print*, "in nut_nlch", jj, soil1(j)%mn(jj)%no3, percnlyr

        !! held inflow enters the layer after it has leached; reset the water budget
        if (.not. same_day) then
          soil1(j)%mn(jj)%no3 = soil1(j)%mn(jj)%no3 + pin
          wbud = 0.5 * soil(j)%ly(jj)%prk
        else if (nlch_lag == 2) then
          wbud = max(wbud, 0.5 * soil(j)%ly(jj)%prk)
        end if
        
        !! last layer leaches from soil profile
        if (jj == soil(j)%nly) then
          percn(j) = percnlyr
        end if
      end do
      
      !nloss = (2.18 * hru(j)%topo%dis_stream - 8.63) / 100.
      !nloss = Max(0.,nloss)
      !nloss = Amin1(1.,nloss)
      !latno3(j) = (1. - nloss) * latno3(j)

      return
      end subroutine nut_nlch