      subroutine pl_graze      
    
      use mgt_operations_module
      use fertilizer_data_module
      use basin_module
      use organic_mineral_mass_module
      use hru_module, only : ihru, grazn, grazp 
      use soil_module
      use plant_module
      use carbon_module
      use plant_opts_module, only : graze_rsd_min
      
      implicit none 

      integer :: j = 0     !none        |HRU number
      integer :: l = 0     !none        |number of soil layer that manure applied
      integer :: it = 0    !none        |manure/fertilizer id from fertilizer.frt
      real :: xx = 0.      !none        |variable to hold intermediate calculation result
      real :: dmi = 0.     !kg/ha       |biomass in HRU prior to grazing and trampling
      real :: zz = 0.      !none        |variable to hold intermediate calculation
                           !            |result
      real :: yz = 0.
      real :: yy = 0.      !none        |variable to hold intermediate calculation
                           !            |result
      real :: xz = 0.      !            |the amount of organic carbon allocated to structural litter C pool  
      real :: x8 = 0.      !            |organic carbon applied (kg C/ha)   
      real :: x10 = 0.     !frac        |the fraction of carbon in fertilizer that is allocated to metabolic litter C pool
      real :: x1 = 0.      !            |fertlizer applied to layer (kg/ha)
      real :: rln = 0.     !            | 
      real :: orgc_f = 0.  !frac        |fraction of organic carbon in fertilizer
      integer :: ipl = 0   !none        |counter
      real :: manure_kg = 0.
      real :: eat_plant = 0.  !frac       |fraction of above ground biomass of each plant eaten
      real :: tramp_plant = 0.!frac       |fraction of above ground biomass of each plant trampled
      logical :: live_ok      !           |live above-ground biomass >= graze%biomin
      logical :: rsd_ok       !           |surface residue >= graze_rsd_min (plant.bsn, default 500)
      real :: eat_live = 0.   !kg/ha      |intake assigned to live plants today
      real :: eat_rsd = 0.    !kg/ha      |intake taken from surface residue today
      real :: rsd_frac = 0.   !frac       |fraction of each crop's surface residue eaten
      real :: man_scale = 1.  !frac       |manure scaling = (eat_live + eat_rsd) / graze%eat

      j = ihru

      !! what can be grazed today: live plants (above graze%biomin) and/or surface residue
      !! (crop residue, e.g. corn stover after harvest, above graze_rsd_min; graze_rsd_min < 0 = off).
      !! Both available: the day's intake is split equally; residue is not grazed below
      !! graze_rsd_min and any shortfall is taken from the live plants. Neither: no grazing,
      !! no manure (as before). Live plants only: unchanged from the original routine.
      live_ok = pl_mass(j)%ab_gr_com%m >= graze%biomin
      rsd_ok = graze_rsd_min >= 0. .and. pl_mass(j)%abg_rsd_tot%m >= graze_rsd_min
      if (.not. live_ok .and. .not. rsd_ok) return
      eat_rsd = 0.
      eat_live = 0.
      if (rsd_ok) then
        if (live_ok) then
          eat_rsd = amin1 (0.5 * graze%eat, pl_mass(j)%abg_rsd_tot%m - graze_rsd_min)
        else
          eat_rsd = amin1 (graze%eat, pl_mass(j)%abg_rsd_tot%m - graze_rsd_min)
        end if
        eat_rsd = amax1 (0., eat_rsd)
      end if
      if (live_ok) eat_live = graze%eat - eat_rsd

      !! remove residue eaten - in proportion from each crop's surface residue pool
      if (eat_rsd > 0. .and. pl_mass(j)%abg_rsd_tot%m > 1.e-6) then
        rsd_frac = amin1 (1., eat_rsd / pl_mass(j)%abg_rsd_tot%m)
        hpc_d(j)%grazeat_c = hpc_d(j)%grazeat_c + rsd_frac * pl_mass(j)%abg_rsd_tot%c   !! jrc20261129d: report C eaten
        pl_mass(j)%abg_rsd_tot = orgz
        do ipl = 1, pcom(j)%npl
          pl_mass(j)%abg_rsd(ipl) = (1. - rsd_frac) * pl_mass(j)%abg_rsd(ipl)
          pl_mass(j)%abg_rsd_tot = pl_mass(j)%abg_rsd_tot + pl_mass(j)%abg_rsd(ipl)
        end do
      end if

      if (eat_live > 0.) then
            
      do ipl = 1, pcom(j)%npl
        !! set initial biomass before eating and trampling
        dmi = pl_mass(j)%ab_gr(ipl)%m
        if (dmi < 1.e-6) cycle   !! was exit: a dead plant earlier in the community (e.g. killed corn) stopped grazing of a live cover crop
        
        !! remove biomass eaten - assume evenly divided by biomass of plant
        !! later we can add preferences - by animal type or simply by n and p content
        eat_plant =  eat_live / pl_mass(j)%ab_gr_com%m
        eat_plant = amin1 (eat_plant, 1.)
        hpc_d(j)%grazeat_c = hpc_d(j)%grazeat_c + eat_plant * pl_mass(j)%ab_gr(ipl)%c   !! jrc20261129d: report C eaten
        
        !! remove biomass and organics from plant pools
        !! update remaining plant organic pools
        pl_mass(j)%seed(ipl) = pl_mass(j)%seed(ipl) - eat_plant * pl_mass(j)%seed(ipl)
        pl_mass(j)%leaf(ipl) = pl_mass(j)%leaf(ipl) - eat_plant * pl_mass(j)%leaf(ipl)
        pl_mass(j)%stem(ipl) = pl_mass(j)%stem(ipl) - eat_plant * pl_mass(j)%stem(ipl)
        pl_mass(j)%tot(ipl) = pl_mass(j)%tot(ipl) - eat_plant * pl_mass(j)%ab_gr(ipl)
        pl_mass(j)%ab_gr(ipl) = pl_mass(j)%ab_gr(ipl) - eat_plant * pl_mass(j)%ab_gr(ipl)

        !! remove biomass trampled - assume evenly divided by biomass of plant
        tramp_plant = graze%tramp / pl_mass(j)%ab_gr_com%m
        tramp_plant = 0. !***jga amin1 (tramp_plant, 1.)
        
        !! remove biomass and organics from plant pools
        !! update remaining plant organic pools
        pl_mass(j)%seed(ipl) = pl_mass(j)%seed(ipl) - tramp_plant * pl_mass(j)%seed(ipl)
        pl_mass(j)%leaf(ipl) = pl_mass(j)%leaf(ipl) - tramp_plant * pl_mass(j)%leaf(ipl)
        pl_mass(j)%stem(ipl) = pl_mass(j)%stem(ipl) - tramp_plant * pl_mass(j)%stem(ipl)
        pl_mass(j)%tot(ipl) = pl_mass(j)%tot(ipl) - tramp_plant * pl_mass(j)%ab_gr(ipl)
        pl_mass(j)%ab_gr(ipl) = pl_mass(j)%ab_gr(ipl) - tramp_plant * pl_mass(j)%ab_gr(ipl)

        !! reset leaf area index and fraction of growing season
        if (dmi > 1.) then
          !! assume lai doesn't start decreasing until 2,500 kg/ha at 1.0 lai per 1000 kg/ha
          if (dmi < 2500.) then
            pcom(j)%plg(ipl)%lai = pcom(j)%plg(ipl)%lai - eat_live / 1000.
            pcom(j)%plcur(ipl)%phuacc = pcom(j)%plcur(ipl)%phuacc * (1. - eat_live / 1000.)
          end if
        else
          pcom(j)%plg(ipl)%lai = 0.05
          pcom(j)%plcur(ipl)%phuacc = 0.
        endif

      end do    !! plant loop
      end if    !! live plants grazed
        
        !! apply manure deposited by the grazing animals to the soil SURFACE only
        !! (surf_frac = 1.0). Use the manure constituent database (manure_om) via
        !! pl_manure -- the same routine and inputs the "manu" operation uses --
        !! instead of the fertilizer database. graze%manure_id is the manure.frt
        !! index (crosswalked in mgt_read_grazeops.f90).
        it = graze%manure_id
        !! manure in proportion to what was eaten (= graze%manure when the full intake is met)
        man_scale = 1.
        if (graze%eat > 0.) man_scale = (eat_live + eat_rsd) / graze%eat
        manure_kg = graze%manure * man_scale
        if (manure_kg > 0. .and. it > 0) then
          man_c_applied = 0.
          call pl_manure (manure_db(it)%iorg_min, manure_kg, 1.0)   !! manure_om record of this manure
          hsc_d(j)%man_graz_c = hsc_d(j)%man_graz_c + man_c_applied   !! jrc20261129d: report manure C returned
          !! grazing manure N and P for the grazn/grazp landscape output
          grazn = manure_kg * (manure_om(it)%forgn + manure_om(it)%fminn)
          grazp = manure_kg * (manure_om(it)%forgp + manure_om(it)%fminp)
        end if

      return
      end subroutine pl_graze