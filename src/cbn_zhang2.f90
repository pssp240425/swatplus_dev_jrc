        subroutine cbn_zhang2
    
        use hru_module, only : ihru, tillage_days, tillage_depth, tillage_switch
        use soil_module
        use basin_module
        use organic_mineral_mass_module
        use carbon_module
        use output_landscape_module
        use tillage_data_module
        use n_opts_module, only : denit_opt, dc_denit, pw_denit, n2o_den_ratio, n2o_den_opt
        use p_balance_module, only : pbal_add, pb_mineral, pb_immob, nbal_add, nb_denit, nb_mineral, nb_immob, &
                                     nbal_add_prof, np_n2o, np_n2o_tot
        
        implicit none
      
      external :: nut_np_flow, fcgd
        
        !!transput variables;
        !!  std(:)          : standing dead (kg ha-1)                                               (not used)
        !!  stdl(:)         : mass of lignin in standing dead (kg ha-1)                             (not used)
        !!  stdn(:)         : mass of n in standing dead (dead plants + sorbed from soil; kg ha-1)  (not used)
        !!  stdnel(:)       : standing dead n after enrichment with sorbed n in a soil layer (kg ha-1)

        !!==============================================
        !! local variables
       !rnmn
       !NOTE: In SWAT+, layer 1 (k==1) is a real soil layer, NOT swat-c's surface-litter layer.
       !      The "k==1 / deeper" allocation values below are what this routine actually assigns
       !      in the k==1 branch (around line 448); they are mostly soil-layer values, so the
       !      swat-c surface-litter constants (parton et al., 1993, 1994) that the comments here
       !      used to quote do NOT apply to SWAT+ layer 1. Retained surface-tuned settings are
       !      the faster decomposition rates (bmr, lmr, lsr) and xbm=1, nchp=0.1.
       !abco2   : allocation from biomass to co2; k==1 = 0.55; deeper layers = 0.17 + 0.0068*sand
       !abl     : carbon allocation from biomass to leaching; abl = (1-exp(-f/(0.01* sw+ 0.1*(kdbm)*db)) (williams, 1995)
       !abp     : allocation from biomass to passive humus; all layers = 0.003 + 0.00032*clay
       !almco2  : allocation from metabolic litter to co2; all layers = 0.55 (applied via a1co2)
       !alslco2 : allocation from lignin of structural litter to co2; 0.3 (parton et al., 1993, 1994)
       !alslnco2: allocation from non-lignin of structural litter to co2; all layers = 0.55 (applied via a1co2)
       !apco2   : allocation from passive humus to co2; 0.55 (parton et al., 1993, 1994)
       !asco2   : allocation from slow humus to co2; 0.55 (parton et al., 1993, 1994)
       !asp     : allocation from slow humus to passive; all layers = max(0.001, 0.05 - 0.00009*clay)
       !bmc     : mass of c in soil microbial biomass and associated products (kg ha-1)
       !bmctp   : potential transformation of c in microbial biomass (kg ha-1 day-1)
       !bmn     : mass of n in soil microbial biomass and associated products (kg ha-1)
       !bmntp   : potential transformation of n in microbial biomass (kg ha-1 day-1)
       !bmr     : rate of transformation of microbial biomass and associated products under optimal
       !            conditions (layer 1/topsoil = 0.0164 day-1; all other layers = 0.02 day-1) (parton et al., 1993, 1994)
       !cf      : carbon fraction of organic materials 0.42; from data of pinck et al., 1950)
       !cdg     : soil temperature control on biological processes
       !cnr     : c/n ratio of standing dead
       !cpn1    : potential n deficit resulting from the transformation of structural litter; calc as (pn1+pn2)-lsntp if lsntp < (pn1+pn2), otherwise = 0 (kg n ha-1 day-1)
       !cpn2    : potential n deficit resulting from the transformation of metabolic litter; calc as pn3-lmntp if lmntp < p3, otherwise = 0 (kg n ha-1 day-1)
       !cpn3    : potential n deficit resulting from the transformation of microbial biomass; calc as (pn5+pn6)-bmntp if bmntp < (pn5+pn6), otherwise = 0 (kg n ha-1 day-1)
       !cpn4    : potential n deficit resulting from the transformation of slow humus; calc as (pn7+pn8)-hsntp if hsntp < (pn7+pn8), otherwise = 0 (kg n ha-1 day-1)
       !cpn5    : potential n deficit resulting from the transformation of passive humus; calc as pn9-hpntp if hpntp < pn9, otherwise = 0 (kg n ha-1 day-1)
       !cs      : combined factor controlling biological processes [cs = sqrt(cdg�sut)* 0.8*ox*x1), cs < 10; cs = 10, cs>=10 (williams, 1995)]
       !dbp     : soil bulk density of plow layer (mg m-3) (not used)
       !hsctp   : potential transformation of c in slow humus (kg ha-1 day-1)
       !hsntp   : potential transformation of n in slow humus (kg ha-1 day-1)
       !hpctp   : potential transformation of c in passive humus (kg ha-1 day-1)
       !hpntp   : potential transformation of n in passive humus (kg ha-1 day-1)
       !hpr     : rate of transformation of passive humus under optimal conditions (subsurface
                !layers = 0.000012 day-1) (parton et al.,1993, 1994)
       !hsr     : rate of transformation of slow humus under optimal conditions (all layers
                != 0.0005 day-1) (parton et al., 1993, 1994; vitousek et al., 1993)
       !koc     : liquid�solid partition coefficient for microbial biomass (10^3 m^3 mg-1)     
       !lmf     : fraction of the litter that is metabolic    
       !lmnf    : fraction of metabolic litter that is n (kg kg-1)  
       !lmr     : rate of transformation of metabolic litter under optimal conditions (surface =
                !0.0405 day-1 (layer 1/topsoil); all other layers = 0.0507 day-1) (parton et al., 1994)
       !lmctp   : potential transformation of c in metabolic litter (kg ha-1 day-1)
       !lmntp   : potential transformation of n in metabolic litter (kg ha-1 day-1)
       !lsctp   : potential transformation of c in structural litter (kg ha-1 day-1)
       !lmcta   : actual transformation of c in metabolic litter (kg ha-1 day-1)
       !lmnta   : actual transformation of n in metabolic litter (kg ha-1 day-1)
       !lscta   : actual transformation of c in structural litter (kg ha-1 day-1)
       !lsf     : fraction of the litter that is structural
       !lslf    : fraction of structural litter that is lignin (kg kg-1)
       !lsnf    : fraction of structural litter that is n (kg kg-1)
       !lslctp  : potential transformation of c in lignin of structural litter (kg ha-1 day-1)
       !lslnctp : potential transformation of c in nonlignin structural litter (kg ha-1 day-1)  
       !lslcta  : actual transformation of c in lignin of structural litter (kg ha-1 day-1)
       !lslncta : actual transformation of c in nonlignin structural litter (kg ha-1 day-1)  
       !lsntp   : actual transformation of n in structural litter (kg ha-1 day-1)
       !lsr     : rate of potential transformation of structural litter under optimal conditions
                !(layer 1/topsoil = 0.0107 day-1; all other layers= 0.0132 day-1) (parton et al., 1994)
       !ncbm    : n/c ratio of biomass
       !nchp    : n/c ratio passive humus
       !nchs    : n/c ratio of the slow humus
       !ox      : oxygen control on biological processes with soil depth
       !pn1     : potential n demand resulting from the transformation from structural litter to microbial biomass (kg n ha-1 day-1)
       !pn2     : decomposition rate of humus p; hmp_rate = 1.4* (hsnta + hpnta)/(sol_hsn(k,j) + sol_hpn(k,j) + 1.e-6)
       !pn3     : potential n demand resulting from the transformation from metabolic litter to microbial biomass (kg n ha-1 day-1)
       !pn4     : biomass to leaching (calculated in ncsed_leach) (kg n ha-1 day-1)
       !pn5     : potential n demand resulting from the transformation from microbial biomass to passive (kg n ha-1 day-1)
       !pn6     : potential n demand resulting from the transformation from microbial biomass to slow (kg n ha-1 day-1)
       !pn7     : potential n demand resulting from the transformation from slow humus to microbial biomass (kg n ha-1 day-1)
       !pn8     : potential n demand resulting from the transformation from slow humus to passive (kg n ha-1 day-1)
       !pn9     : potential n demand resulting from the transformation from passive to microbial biomass (kg n ha-1 day-1)
       !sf      : fraction of mineral n sorbed to litter: 0.05 for surface litter, 0.1 for belowground litter 
       !sum1    : potential n supply resulting from the transformation of structural litter; calc as lsntp-(pn1+pn2) if lsntp > (pn1+pn2), otherwise = 0 (kg n ha-1 day-1)
       !sum2    : potential n supply resulting from the transformation of structural litter; calc as lmntp-pn3 if lmntp > p3, otherwise = 0 (kg n ha-1 day-1)
       !sum3    : potential n supply resulting from the transformation of metabolic litter; calc as bmntp-(pn5+pn6) if bmntp > (pn5+pn6), otherwise = 0 (kg n ha-1 day-1)
       !sum4    : potential n supply resulting from the transformation of slow humus; calc as hsntp-(pn7+pn8) if hsntp > (pn7+pn8), otherwise = 0 (kg n ha-1 day-1)
       !sum5    : potential n supply resulting from the transformation of passive humus; calc as hpntp-pn9 if hpntp > pn9, otherwise = 0 (kg n ha-1 day-1)
       !sut     : soil water control on biological processes 
       !x1      : tillage control on residue decomposition (not used)
       !xbmt    : control on transformation of microbial biomass by soil texture and structure.
                !its values: layer 1/topsoil = 1; all other layers = 0.25 + 0.0075*sand [= 1-0.75*(silf+claf)] (parton et al., 1993, 1994)
       !xlslf   : control on potential transformation of structural litter by lignin fraction
                !of structural litter [xlslf = exp(-3* lslf) (parton et al., 1993, 1994)]
       !prmt_51 !coef adjusts microbial activity function in top soil layer (0.1_1.)
       
       integer :: j = 0          !                     |number of hru
       integer :: k = 0          !none                 |counte
       real :: lmnta = 0         !                     |      
       integer :: kk = 0         !                     | soil layer index if k > 1 else kk = 2
       real :: min_n_ppm = 0     !                     |
       real :: min_n = 0         !                     |
       !! no initializers on the three below: an initializer implies SAVE, which is a
       !! shared-state hazard under threading (see tmp/threading_playbook.md Part 20).
       !! all three are assigned before first read in the immobilization block.
       real :: imm_dmd           !kg N/ha              |immobilization demand for the layer-day
       real :: imm_nh4           !kg N/ha              |immobilization actually drawn from nh4
       real :: imm_no3           !kg N/ha              |immobilization actually drawn from no3
       integer :: cf_lyr         !                     |which layer of coefs to use in carbon_coef.cbn
       real :: soil_lyr_thickness !mm
       real :: sol_mass = 0.     !                     |
       real :: cs_lit = 0.   !! jrc20261205a combined factor for litter + microbes (no till_eff when till_pools = 1)
      real :: fsat = 1., csat = 0., excs = 0., excb = 0.   !! jrc20261204b saturating humification
       real :: sol_min_n = 0.    !                     |
       real :: fc = 0.           !mm H2O               |amount of water available to plants in soil layer at field capacity (fc - wp),Index:(layer,HRU)
       real :: wc = 0.           !none                 |scaling factor for soil water impact on daily
       real :: sat = 0.          !                     |
       real :: void = 0.         !                     |
       real :: stemp = 0.        !celsius              |soil layer temperature
       real :: x3 = 0.           !none                 |amount of c transformed from passive, slow, metabolic, and non-lignin structural pools to microbial pool
       real :: lscta = 0.        !                     |
       real :: lslcta = 0.       !                     |
       real :: lslncta = 0.      !                     |
       real :: lsnta = 0.        !                     |
       real :: lmcta = 0.        !                     |
       real :: nf = 0.           !                     |
       real :: a1 = 0.           !                     |
       real :: asx = 0.          !                     |
       real :: apx = 0.          !                     |
       real :: df1 = 0.          !                     |
       real :: df2 = 0.          !                     |
       real :: snmn = 0.         !
       real :: df3 = 0.          !                     |
       real :: df4 = 0.          !                     |
       real :: df5 = 0.          !                     |
       real :: df6 = 0.          !                     |
       real :: add = 0.          !                     |
       real :: adf1 = 0.         !                     |
       real :: adf2 = 0.         !                     |
       real :: adf3 = 0.         !                     |
       real :: adf4 = 0.         !                     |
       real :: adf5 = 0.         !                     |
       real :: tot = 0.          !                     |
       real :: pn1 = 0.          !                     |
       real :: pn2 = 0.          !                     |
       real :: pn3 = 0.          !                     |
       real :: pn4 = 0.          !                     |
       real :: pn5 = 0.          !                     |
       real :: pn6 = 0.          !                     |
       real :: pn7 = 0.          !                     |
       real :: pn8 = 0.          !                     |
       real :: pn9 = 0.          !                     |
       real :: cpn1 = 0.         !                     |
       real :: cpn2 = 0.         !                     |
       real :: cpn3 = 0.         !                     |
       real :: cpn4 = 0.         !                     |
       real :: cpn5 = 0.         !                     |
       real :: wmin = 0.         !                     |
       real :: trnn = 0.         !                     |
       real :: wdn_lyr = 0.      !kg N/ha              |denitrification in the layer today (all options)
       integer :: n2o_meth = 0   !none                 |N2O partition method in use
       real :: resp_dn = 0.      !kg C/ha              |respiration in layer today (DayCent denit)
       real :: n2o_dn = 0.       !kg N/ha              |N2O part of DayCent denitrification
       real :: sut_dn = 0.       !none                 |water factor used for the denitrification trigger
       real :: cbn_dn = 0.       !                     |organic C term in the denitrification rate
       real :: wdn = 0.          !kg N/ha              |amount of nitrogen lost from nitrate pool in
       real :: deltawn = 0.      !                     |
       real :: deltabmc = 0.     !                     |
       real :: snta = 0.         !                     |
       real :: rlr = 0.          !                     |
       real :: xbm = 0.          !                     |
       real :: bmcta = 0.        !                     |
       real :: bmnta = 0.        !                     |
       real :: hscta = 0.        !                     |
       real :: hsnta = 0.        !                     |
       real :: hpcta = 0.        !                     |
       real :: hpnta = 0.        !                     |
       real :: fcgd              !                     |
       real :: rsdn_pct = 0.     !                     |
       real :: sum = 0.          !                     |
       real :: sum1 = 0.         !                     |potential n supply resulting from the transformation of structural litter; calc as lsntp-(pn1+pn2) if lsntp > (pn1+pn2), otherwise = 0 (kg n ha-1 day-1)
       real :: sum2 = 0.         !                     |
       real :: sum3 = 0.         !                     |
       real :: sum4 = 0.         !                     |
       real :: sum5 = 0.         !                     |
       real :: reduc = 0.        !none                 |fraction of water uptake by plants achieved
       real :: rnmn = 0.         !                     |
       !! ---- CENTURY phosphorus (P moves with every C transfer; see p_parm_read) ----
       real :: lsptp = 0.        !kg P/ha              |potential P release from structural litter
       real :: lmptp = 0.        !kg P/ha              |potential P release from metabolic litter
       real :: bmptp = 0.        !kg P/ha              |potential P release from microbial biomass
       real :: hsptp = 0.        !kg P/ha              |potential P release from slow humus
       real :: hpptp = 0.        !kg P/ha              |potential P release from passive humus
       real :: pp1 = 0., pp2 = 0., pp3 = 0., pp5 = 0., pp6 = 0., pp7 = 0., pp8 = 0., pp9 = 0.  !P demand by flow
       real :: cpp1 = 0., cpp2 = 0., cpp3 = 0., cpp4 = 0., cpp5 = 0.  !kg P/ha |P deficit by donor pool
       real :: psup = 0.         !kg P/ha              |P surplus released by donor pools
       real :: wminp = 0.        !kg P/ha              |P available for immobilization
       real :: trnp = 0.         !kg P/ha              |P demand for immobilization
       real :: reducp = 1.       !none                 |P-limited decomposition factor
       real :: f1 = 1., f2 = 1., f3 = 1., f4 = 1., f5 = 1. !none |decomposition factor by donor pool
       !! P flow from A to B (pf), immobilized (pi), mineralized (pm) for the eight CENTURY transfers
       real :: pfs3s1 = 0., pis3s1 = 0., pms3s1 = 0.
       real :: pfs2s1 = 0., pis2s1 = 0., pms2s1 = 0.
       real :: pfmets1 = 0., pimets1 = 0., pmmets1 = 0.
       real :: pfstrs1 = 0., pistrs1 = 0., pmstrs1 = 0.
       real :: pfstrs2 = 0., pistrs2 = 0., pmstrs2 = 0.
       real :: pfs1s2 = 0., pis1s2 = 0., pms1s2 = 0.
       real :: pfs1s3 = 0., pis1s3 = 0., pms1s3 = 0.
       real :: pfs2s3 = 0., pis2s3 = 0., pms2s3 = 0.
       real :: pmin_tot = 0.     !kg P/ha              |gross P mineralization in layer
       real :: pimm_tot = 0.     !kg P/ha              |P immobilization in layer
       real :: pimm_fr = 1.      !none                 |fraction of immobilization demand met by labile P
       real :: rto = 0.          !none                 |cloud cover factor
       real :: rspc = 0.         !                     |
       real :: xx = 0.           !varies    |variable to hold calculation results
       real :: xx1 = 0.          !                     | intermediate variable in watf == 2 calculations for water factor (sut)
       real :: xx2 = 0.          !                     | intermediate variable in watf == 2 calculations for water factor (sut)
       real :: w1  = 0.          !                     | intermediate variable in watf == 2 calculations for water factor (sut)
       real :: w2  = 0.          !                     | intermediate variable in watf == 2 calculations for water factor (sut)
       real :: svoid = 0.        !                     | the amount voids in soil layer after accounting for water content.
       real :: mid_depth = 0.    !mm                   | depth to the middle of the soil layer


       !! initialize local variables
       deltawn = 0.
       deltabmc = 0.   
       wdn = 0.   
       org_con%x1 = 0.
       x3 = 0.
       xx = 0.
       fc = 0.
       wc = 0.
       sat = 0.
       void = 0.
       org_frac%lmf = 0.
       org_frac%lsf = 0.
       org_frac%lslf = 0.
       org_tran%lsctp = 0.
       lscta = 0.
       lslcta = 0.
       lslncta = 0.
       snta = 0.
       lmcta = 0.
       lmnta = 0.
       bmcta = 0.
       bmnta = 0.
       hscta = 0.
       hsnta = 0. 
       hpcta = 0.
       hpnta = 0.
       nf = 0.
       a1 = 0.
       asx = 0.
       apx = 0.
       df1 = 0.
       df2 = 0.
       snmn = 0.
       df3 = 0.
       df4 = 0.
       df5 = 0.
       df6 = 0.
       add = 0.
       adf1 = 0.
       adf2 = 0.
       adf3 = 0.
       adf4 = 0.
       adf5 = 0.
       pn1 = 0.
       pn2 = 0.
       pn3 = 0.
       pn4 = 0.
       pn5 = 0.
       pn6 = 0.
       pn7 = 0.
       pn8 = 0.
       pn9 = 0.
       tot = 0.
       sum = 0.
       cpn1 = 0.
       cpn2 = 0.
       cpn3 = 0.
       cpn4 = 0.
       cpn5 = 0.
       wmin = 0.
       trnn = 0.
       !bmix_depth = 50    
       soil_lyr_thickness = 0

       j = ihru
       hrc_d(j)%rsd_surfdecay_c = 0.
       hrc_d(j)%rsd_rootdecay_c = 0.
       
        
      !calculate tillage factor using dssat
      ! The following is commented out because it is not used. FG
      ! if (tillage_switch(j) .eq. 1 .and. tillage_days(j) .le. 30) then
      !    tillage_factor(j) = 1.6
      ! else
      !    tillage_factor(j) = 1.0
      ! end if	

      !!calculate c/n dynamics for each soil layer
      !!===========================================
      soil1(j)%org_flx_tot = org_flux_zero
      do k = 1, soil(j)%nly
        wdn_lyr = 0.

        ! Initialize org_con, org_ratio, org_flux, org_tran values to zero
        org_con%sut = 0.           !                 |soil water control on biological processes
        org_con%cdg = 0.           !                 |soil temperature control on biological processes
        org_con%cs  = 0.           !                 |combined factor controlling biological processes
        org_con%ox  = 0.           !                 |oxygen control on biological processes 
        org_con%x1  = 0.           !                 |tillage control on residue decomposition
        org_con%no3 = 0.           !                 |no3 as adjusted in cbn_zhang2
        org_con%nh4 = 0.           !                 |nh4 as adjusted in cbn_zhang2
        org_con%resp = 0.          !                 !co2 resperation
        org_con%till_eff = 0.      !                 !tillage factor.
        soil1(j)%org_con_lr(k) = org_con    
        
        org_ratio = org_ratio_zero
        soil1(j)%org_ratio_lr(k) = org_ratio   

        org_flux = org_flux_zero
        soil1(j)%org_flx_lr(k) = org_flux  

        org_tran = org_tran_zero
        soil1(j)%org_tran_lr(k) = org_tran  

        !! mm / 1000 * 10000 m2 / ha * ton/m3 * 1000 kg/ha -> kg/ha; rock fraction is considered
        sol_mass = 10000. * soil(j)%phys(k)%thick * soil(j)%phys(k)%bd * (1 - soil(j)%phys(k)%rock / 100.)
      
         
        ! if k = 1, then using temperature, soil moisture in layer 2 to calculate decomposition factor
        if (k == 1) then
          kk = 2
          cf_lyr = 1
        else
          kk = k
          cf_lyr = 2
        end if
        
        ! Initialize org_allo variables to zero except for a1co2, asco2, and apco2 because they are input values and don't change.
        org_allo(cf_lyr)%abp = 0.
        org_allo(cf_lyr)%asp = 0.
        soil1(j)%org_allo_lr(k) = org_allo(cf_lyr)   

        stemp = soil(j)%phys(k)%tmp  
        !! mineralization can occur only if temp above 0 deg
        !check sol_st soil water content in each soil ayer mm h2o
        if (stemp > 0. .and. soil(j)%phys(k)%st > 0.) then
          !!compute soil water factor - sut
          fc = soil(j)%phys(k)%fc + soil(j)%phys(k)%wpmm        ! units mm
          wc = soil(j)%phys(k)%st + soil(j)%phys(k)%wpmm        ! units mm
          !sat = soil(j)%phys(k)%ul + soil(j)%phys(k)%wpmm       ! units mm
          ! void = soil(j)%phys(k)%por * (1. - wc / sat)          ! fraction

          if (org_con%watf == 1) then
            if (wc - soil(j)%phys(k)%wpmm < 0.) then
              org_con%sut = .1 * (soil(j)%phys(k)%st /soil(j)%phys(k)%wpmm) ** 2
            else
              org_con%sut = .1 + .9 * sqrt(soil(j)%phys(k)%st / soil(j)%phys(k)%fc)
            end if             
            org_con%sut = min(1., org_con%sut)
            org_con%sut = max(.05, org_con%sut)
          endif

          if (org_con%watf == 2) then
            svoid = soil(j)%phys(k)%por * (1.0 - (wc / (soil(j)%phys(k)%ul + soil(j)%phys(k)%wpmm)))
            if (wc <= soil(j)%phys(k)%wpmm) then
              xx1 = 0.4 * (wc / soil(j)%phys(k)%wpmm) 
            elseif (wc <= fc) then
              xx1 = 0.4 + 0.6 * ((wc - soil(j)%phys(k)%wpmm)/(fc - soil(j)%phys(k)%wpmm))
            else 
              xx1 = 1.0
            endif
            if (svoid >= 0.1) then
              xx2 = 0.2 + 0.8 * ((svoid - 0.1)/(soil(j)%phys(k)%por - .1))
            else
              xx2 = 0.2 * (svoid/0.1)
            endif
            w1 = (1.0 + 4.0 * (1.0 - xx1)) * xx1**4
            w2 = 0.5 + 0.5 * (xx2/(xx2 + exp(-20 * xx2)))
            org_con%sut = w1 * w2
          endif

 
          !compute tillage factor (till_eff) from armen
          org_con%till_eff = 1.0

          select case (bsn_cc%idc_till)

            case(1)
              !calculate tillage factor using dssat
              if (tillage_switch(j) .eq. 1 .and. tillage_days(j) .le. till_eff_days) then
                if (k == 1) then
                  org_con%till_eff = 1.6
                else
                  if (soil(j)%phys(k)%d .le. tillage_depth(j)) then
                    org_con%till_eff = 1.6
                  else if (soil(j)%phys(k-1)%d .lt. tillage_depth(j)) then
                    org_con%till_eff = 1.0 + 0.6 * (tillage_depth(j) - soil(j)%phys(k-1)%d) / (soil(j)%phys(k)%d - soil(j)%phys(k-1)%d)
                  end if		         
                end if
              else
                org_con%till_eff = 1.0
              end if	
            
            case(2)
              ! place holder for epic method to compute till_eff

            case(3)
              ! This case uses the tillagf factor developed by Armen 16 January 2008 and is determined 
              ! in the subroutine mgt_tillagef subroutine prior to running this subroutine.
              org_con%till_eff = 1. + soil(j)%ly(k)%tillagef 

            case(4)
              ! place holder for dndc method

          end select

          !!compute soil temperature factor - when sol_tep is larger than 35, cdg is negative?
          if (org_con%tmpf == 1) then
            if(stemp <= 35.) then
              org_con%cdg = stemp /(stemp + exp(5.058 - .2504*stemp))
            elseif (soil(j)%phys(k)%tmp <= 60.) then
              org_con%cdg = 1.0 - 0.04*(stemp - 35.)
            else
              org_con%cdg = 0.0
            endif
          endif

          if (org_con%tmpf == 2) then
            org_con%cdg = fcgd(stemp)
          endif

          if (org_con%tmpf == 3) then
            org_con%cdg = 0.9 * (stemp/(stemp + exp(9.93 - 0.312 * stemp))) + 0.1
          endif

          mid_depth = (soil(j)%phys(kk)%d + soil(j)%phys(kk-1)%d)  / 2.0
          
          org_con%ox = 1. - 0.8 * mid_depth / (mid_depth + exp(18.40961 - 0.023683632 * mid_depth))
          
          !! compute combined factor
          org_con%cs = min(15., sqrt(org_con%cdg * org_con%sut) * 0.9* org_con%ox * org_con%till_eff) 
          cs_lit = org_con%cs
          if (till_pools == 1) cs_lit = min(15., sqrt(org_con%cdg * org_con%sut) * 0.9* org_con%ox)
          
          !! call denitrification (to use void and cdg factor)
          !wdn = 0.
          !org_con%cdg = fcgd(soil(j)%phys(k)%tmp)
          !if (org_con%cdg > 0. .and. void <= 0.1) then
          !  call nut_denit(k, j, org_con%cdg, wdn, void)
          !end if
          
          !! denitrification trigger and rate (denit_opt, nitrogen.bsn)
          !!  0: CENTURY water factor capped at 1 (cannot reach sdnco > 1); rate with C/100
          !!  1: SWAT-C/SWAT2012 water factor 0.1 + 0.9*sqrt(st/fc), uncapped; rate with C/100
          !!  2: as 1, rate with organic C in percent (SWAT-C/SWAT2012)
          if (denit_opt >= 1 .and. soil(j)%phys(k)%fc > 1.e-6) then
            sut_dn = max(.05, .1 + .9 * sqrt(max(0., soil(j)%phys(k)%st) / soil(j)%phys(k)%fc))
          else
            sut_dn = org_con%sut
          end if
          cbn_dn = soil1(j)%cbn(k) / 100.
          if (denit_opt == 2) cbn_dn = soil1(j)%cbn(k)
          if (denit_opt < 3 .and. sut_dn >= bsn_prm%sdnco) then
            wdn = soil1(j)%mn(k)%no3 * (1.-Exp(-bsn_prm%cdn * org_con%cdg * cbn_dn))
          else
            wdn = 0.
          endif
          soil1(j)%mn(k)%no3 = max(0.0001,soil1(j)%mn(k)%no3 - wdn)
          hnb_d(j)%denit = hnb_d(j)%denit + wdn
          call nbal_add (j, k, nb_denit, wdn)
          wdn_lyr = wdn                       !! denitrification today in this layer (options 0-2)
          sol_min_n = soil1(j)%mn(k)%no3 + soil1(j)%mn(k)%nh4
          ! print*, "1. in cbn_zhang2", k, soil1(j)%mn(k)%no3
              
          !lignin content in structural litter (fraction)          
          !! jrc20261209c: lignin fraction from the carbon of the two structural parts. The old mass ratio
          !! lig%m / str%m drifted (str%m initialised as C/0.58 but drawn down as C/0.42), so (1 - rlr) x str%c could
          !! exceed nonlig%c and the clipped non-lignin flux created carbon.
          rlr = min(0.8, soil1(j)%lig(k)%c / (soil1(j)%lig(k)%c + soil1(j)%nonlig(k)%c + 1.e-10))

          !carbdb%hs_rate=prmt(47) !century slow humus transformation rate d^-1(0.00041_0.00068) original value = 0.000548,
          
          !carbdb%hp_rate=prmt(48) !century passive humus transformation rate d^-1(0.0000082_0.000015) original value = 0.000012 

          ! set nitrogen carbon ratios for upper layer
          if (k == 1) then
            !carbdb%hs_rate=prmt(47) !century slow humus transformation rate d^-1(0.00041_0.00068) original value = 0.000548,
            !carbdb%hp_rate=prmt(48) !century passive humus transformation rate d^-1(0.0000082_0.000015) original value = 0.000012 
            org_ratio%nchp = .1
            xbm = 1.
            ! org_con%cs = org_con%cs * carbdb(cf_lyr)%microb_top_rate
            ! compute n/c ratios - relative nitrogen content in residue
            rsdn_pct = 0.1 * (pl_mass(j)%abg_rsd_tot%n + soil1(j)%meta(1)%n) / (pl_mass(j)%abg_rsd_tot%c / 1000. + 1.e-5)
            if (rsdn_pct > 2.) then
              org_ratio%ncbm = .1
              org_ratio%nchs = org_ratio%ncbm / (5. * org_ratio%ncbm + 1.)
              org_allo(cf_lyr)%abp = .003 + .00032 * soil(j)%phys(k)%clay
            end if
            if (rsdn_pct > .01 .and. rsdn_pct <= 2.) then
              org_ratio%ncbm = 1. / (20.05 - 5.0251 * rsdn_pct)
              org_ratio%nchs = org_ratio%ncbm / (5. * org_ratio%ncbm + 1.)
              org_allo(cf_lyr)%abp = .003 + .00032 * soil(j)%phys(k)%clay
            else
              org_ratio%ncbm = .05
              org_ratio%nchs = org_ratio%ncbm / (5. * org_ratio%ncbm + 1.)
              org_allo(cf_lyr)%abp = .003 + .00032 * soil(j)%phys(k)%clay
            end if    
          else    !  if (k == 1)  
            ! set nitrogen carbon ratios for lower layers
            if (abco2_file == 0) org_allo(cf_lyr)%abco2 = 0.17 + 0.0068 * soil(j)%phys(k)%sand   !! jrc20261130a: abco2_file = 1 keeps carbon_lyr.bsn
            !carbdb%hs_rate=prmt(47) !century slow humus transformation rate d^-1(0.00041_0.00068) original value = 0.000548,
            !carbdb%hp_rate=prmt(48) !century passive humus transformation rate d^-1(0.0000082_0.000015) original value = 0.000012 
            xbm = .25 + .0075 * soil(j)%phys(k)%sand
             min_n_ppm = 1000. * sol_min_n / (sol_mass / 1000)
            if (min_n_ppm > 7.15) then
              org_ratio%ncbm = .33
              org_ratio%nchs = .083
              org_ratio%nchp = .143       
            else
              org_ratio%ncbm = 1. / (15. - 1.678 * min_n_ppm)
              org_ratio%nchs = 1. / (20. - 1.119 * min_n_ppm)
              org_ratio%nchp = 1. / (10. - .42 * min_n_ppm)
            end if
            org_allo(cf_lyr)%abp = .003 + .00032 * soil(j)%phys(k)%clay
          end if    !  if (k == 1)        

          !coef in century eq allocating slow to passive humus(0.001_0.05) original value = 0.003,
              org_allo(cf_lyr)%asp = max(.001, carbdb(cf_lyr)%hs_hp - .00009 * soil(j)%phys(k)%clay)
              
        !     potential transformations structural litter
              org_con%x1 = carbdb(cf_lyr)%str_rate * cs_lit * exp(-3. * rlr)
              org_tran%lsctp = org_con%x1 * soil1(j)%str(k)%c
              org_tran%lslctp = org_tran%lsctp * rlr
              org_tran%lslnctp = org_tran%lsctp * (1.-rlr)
              org_tran%lsntp=org_con%x1 * soil1(j)%str(k)%n
              
        !     potential transformations metabolic litter
              org_con%x1 = carbdb(cf_lyr)%meta_rate * cs_lit
              org_tran%lmctp = soil1(j)%meta(k)%c * org_con%x1
              if (org_tran%lmctp <= 1.e-6) org_tran%lmctp = 0.
              org_tran%lmntp = soil1(j)%meta(k)%n * org_con%x1
              
        !     potential transformations microbial biomass
              if (k == 1) then
                org_con%x1 = carbdb(cf_lyr)%microb_top_rate * cs_lit * xbm
              else
                org_con%x1 = carbdb(cf_lyr)%microb_rate * cs_lit * xbm
              end if
              org_tran%bmctp = soil1(j)%microb(k)%c * org_con%x1
              org_tran%bmntp = soil1(j)%microb(k)%n * org_con%x1
              
        !     potential transformations slow humus
              org_con%x1 = carbdb(cf_lyr)%hs_rate * org_con%cs
              org_tran%hsctp = soil1(j)%hs(k)%c * org_con%x1
              org_tran%hsntp = soil1(j)%hs(k)%n * org_con%x1
              
        !     potential transformations passive humus
              org_con%x1 = org_con%cs * carbdb(cf_lyr)%hp_rate
              org_tran%hpctp = soil1(j)%hp(k)%c * org_con%x1
              org_tran%hpntp = soil1(j)%hp(k)%n * org_con%x1
              
        !     estimate n demand
              a1 = 1.- org_allo(cf_lyr)%a1co2
              asx = 1. - org_allo(cf_lyr)%asco2 - org_allo(cf_lyr)%asp
              apx=1. - org_allo(cf_lyr)%apco2            
              pn1 = org_tran%lslnctp*a1 * org_ratio%ncbm                  !structural litter to biomass
              pn2 = .7 * org_tran%lslctp * org_ratio%nchs                 !structural litter to slow
              pn3 = org_tran%lmctp * a1 * org_ratio%ncbm                  !metabolic litter to biomass
              !pn4 = org_tran%bmctp * org_allo%abl * org_ratio%ncbm       !biomass to leaching (calculated in ncsed_leach)
              pn5 = org_tran%bmctp * org_allo(cf_lyr)%abp * org_ratio%nchp        !biomass to passive
              pn6 = org_tran%bmctp * (1.-org_allo(cf_lyr)%abp - org_allo(cf_lyr)%abco2) * org_ratio%nchs     !biomass to slow
              pn7 = org_tran%hsctp * asx * org_ratio%ncbm                 !slow to biomass
              pn8 = org_tran%hsctp * org_allo(cf_lyr)%asp * org_ratio%nchp        !slow to passive
              pn9 = org_tran%hpctp * apx * org_ratio%ncbm                   !passive to biomass

        !     compare supply and demand for n
              sum = 0.
              sum1 = 0.
              sum2 = 0.
              sum3 = 0.
              sum4 = 0.
              sum5 = 0.
              cpn1 = 0.
              cpn2 = 0.
              cpn3 = 0.
              cpn4 = 0.
              cpn5 = 0.
              org_con%x1 = pn1 + pn2    !rename org_con%x1
              if (org_tran%lsntp < org_con%x1) then
                  cpn1 = org_con%x1 - org_tran%lsntp
              else
                  sum1 = sum1 + org_tran%lsntp - org_con%x1
              end if
              if (org_tran%lmntp < pn3) then
                  cpn2 = pn3 - org_tran%lmntp
              else
                  sum2 = sum2 + org_tran%lmntp - pn3
              end if
              org_con%x1 = pn5 + pn6
              if (org_tran%bmntp < org_con%x1) then
                  cpn3 = org_con%x1 - org_tran%bmntp
              else
                  sum3 = sum3 + org_tran%bmntp - org_con%x1
              end if      
              org_con%x1 = pn7 + pn8
              if (org_tran%hsntp < org_con%x1) then
                  cpn4 = org_con%x1 - org_tran%hsntp
              else
                  sum4 = sum4 + org_tran%hsntp - org_con%x1
              end if
              if (org_tran%hpntp < pn9) then
                  cpn5 = pn9 - org_tran%hpntp
              else
                  sum5 = sum5 + org_tran%hpntp - pn9
              end if
        !     wnh3(isl)=wnh3(isl)+sum
        
              !total available n
              sum = sum1 + sum2 + sum3 + sum4 + sum5
              wmin = max(1.e-5,soil1(j)%mn(k)%no3 + soil1(j)%mn(k)%nh4 + sum)
              
              !total demand for potential tranformaiton of som
              trnn = cpn1 +cpn2 + cpn3 + cpn4 + cpn5
              
              reduc = 1.
        !     reduce demand if supply limits
        
              if (wmin < trnn) then
                  reduc = wmin / trnn
              end if

        !     phosphorus: potential P release (in proportion to C) and P demand of the
        !     receiving pools at their target C:P (cp_bm, cp_hs, cp_hp)
              lsptp = 0.; lmptp = 0.; bmptp = 0.; hsptp = 0.; hpptp = 0.
              if (soil1(j)%str(k)%c > 1.e-6) lsptp = org_tran%lsctp * soil1(j)%str(k)%p / soil1(j)%str(k)%c
              if (soil1(j)%meta(k)%c > 1.e-6) lmptp = org_tran%lmctp * soil1(j)%meta(k)%p / soil1(j)%meta(k)%c
              if (soil1(j)%microb(k)%c > 1.e-6) bmptp = org_tran%bmctp * soil1(j)%microb(k)%p / soil1(j)%microb(k)%c
              if (soil1(j)%hs(k)%c > 1.e-6) hsptp = org_tran%hsctp * soil1(j)%hs(k)%p / soil1(j)%hs(k)%c
              if (soil1(j)%hp(k)%c > 1.e-6) hpptp = org_tran%hpctp * soil1(j)%hp(k)%p / soil1(j)%hp(k)%c
              pp1 = org_tran%lslnctp * a1 / cp_bm                                        !structural to biomass
              pp2 = .7 * org_tran%lslctp / cp_hs                                         !structural to slow
              pp3 = org_tran%lmctp * a1 / cp_bm                                          !metabolic to biomass
              pp5 = org_tran%bmctp * org_allo(cf_lyr)%abp / cp_hp                        !biomass to passive
              pp6 = org_tran%bmctp * (1. - org_allo(cf_lyr)%abp - org_allo(cf_lyr)%abco2) / cp_hs !biomass to slow
              pp7 = org_tran%hsctp * asx / cp_bm                                         !slow to biomass
              pp8 = org_tran%hsctp * org_allo(cf_lyr)%asp / cp_hp                        !slow to passive
              pp9 = org_tran%hpctp * apx / cp_bm                                         !passive to biomass
              cpp1 = max(0., pp1 + pp2 - lsptp)
              cpp2 = max(0., pp3 - lmptp)
              cpp3 = max(0., pp5 + pp6 - bmptp)
              cpp4 = max(0., pp7 + pp8 - hsptp)
              cpp5 = max(0., pp9 - hpptp)
              psup = max(0., lsptp - pp1 - pp2) + max(0., lmptp - pp3) + max(0., bmptp - pp5 - pp6) &
                   + max(0., hsptp - pp7 - pp8) + max(0., hpptp - pp9)
              wminp = max(1.e-5, soil1(j)%mp(k)%lab + psup)
              trnp = cpp1 + cpp2 + cpp3 + cpp4 + cpp5
              reducp = 1.
              if (p_limit_decomp .and. wminp < trnp) reducp = wminp / trnp

        !     decomposition factor of each donor pool = most limiting of N and P
              f1 = 1.; f2 = 1.; f3 = 1.; f4 = 1.; f5 = 1.
              if (cpn1 > 0.) f1 = reduc
              if (cpn2 > 0.) f2 = reduc
              if (cpn3 > 0.) f3 = reduc
              if (cpn4 > 0.) f4 = reduc
              if (cpn5 > 0.) f5 = reduc
              if (cpp1 > 0.) f1 = min(f1, reducp)
              if (cpp2 > 0.) f2 = min(f2, reducp)
              if (cpp3 > 0.) f3 = min(f3, reducp)
              if (cpp4 > 0.) f4 = min(f4, reducp)
              if (cpp5 > 0.) f5 = min(f5, reducp)

        !     actual transformations
              lscta = org_tran%lsctp * f1
              lsnta = org_tran%lsntp * f1
              lslcta = org_tran%lslctp * f1
              lslncta = org_tran%lslnctp * f1
              lmcta = org_tran%lmctp * f2
              lmnta = org_tran%lmntp * f2
              bmcta = org_tran%bmctp * f3
              bmnta = org_tran%bmntp * f3
              hscta = org_tran%hsctp * f4
              hsnta = org_tran%hsntp * f4
              hpcta = org_tran%hpctp * f5
              hpnta = org_tran%hpntp * f5
              
              !recalculate demand
              !revised from epic code by zhang
                  pn1 = lslncta * a1 * org_ratio%ncbm                                !structural litter to biomass
                  pn2 = .7 * lslcta * org_ratio%nchs                                 !structural litter to slow
                  pn3 = lmcta * a1 * org_ratio%ncbm                                  !metabolic litter to biomass
                  !pn4=org_tran%bmctp*org_allo%abl*org_ratio%ncbm                    !biomass to leaching (calculated to ncsed_leach)
                  pn5 = bmcta * org_allo(cf_lyr)%abp * org_ratio%nchp                        !biomass to passive
                  pn6 = bmcta * (1.-org_allo(cf_lyr)%abp - org_allo(cf_lyr)%abco2) * org_ratio%nchs  !biomass to slow
                  pn7 = hscta * asx * org_ratio%ncbm                                 !slow to biomass
                  pn8 = hscta * org_allo(cf_lyr)%asp * org_ratio%nchp                        !slow to passive
                  pn9 = hpcta * apx * org_ratio%ncbm                                 !passive to biomass
                  
            !     compare supply and demand for n
                  sum = 0.
                  sum1 = 0.
                  sum2 = 0.
                  sum3 = 0.
                  sum4 = 0.
                  sum5 = 0.
                  cpn1 = 0.
                  cpn2 = 0.
                  cpn3 = 0.
                  cpn4 = 0.
                  cpn5 = 0.
                  org_con%x1 = pn1 + pn2
                  if (lsnta < org_con%x1) then
                      cpn1 = org_con%x1 - lsnta
                  else
                      sum1 = sum1 + lsnta - org_con%x1
                  end if
                  if (lmnta < pn3) then
                      cpn2 = pn3 - lmnta
                  else
                      sum2 = sum2 + lmnta - pn3
                  end if
                  org_con%x1 = pn5 + pn6
                  if (bmnta < org_con%x1) then
                      cpn3 = org_con%x1 - bmnta
                  else
                      sum3 = sum3 + bmnta - org_con%x1
                  end if      
                  org_con%x1 = pn7 + pn8
                  if (hsnta < org_con%x1) then
                      cpn4 = org_con%x1 - hsnta
                  else
                      sum4 = sum4 + hsnta - org_con%x1
                  end if
                  if (hpnta < pn9) then
                      cpn5 = pn9 - hpnta
                  else
                      sum5 = sum5 + hpnta - pn9
                  end if
                  
                  !total available n
                  sum = sum1 + sum2 + sum3 + sum4 + sum5
                  wmin = max(1.e-5, soil1(j)%mn(k)%no3 + soil1(j)%mn(k)%nh4 + sum)
                  
                  !total demand for potential tranformaiton of som
                  trnn = cpn1 + cpn2 + cpn3 + cpn4 + cpn5              

              !supply - demand
              rnmn = sum - trnn
              
        !     update
              !! rnmn > 0 -> net mineralization: organic n is released to the mineral
              !!             pool as ammonium (ammonification). no3 is not touched.
              !! rnmn < 0 -> net immobilization: microbes assimilate ammonium
              !!             preferentially, drawing no3 only after nh4 is exhausted
              !!             (century/daycent convention), clipped at what is available.
              !! NOTE on ordering: hru_control calls cbn_zhang2 BEFORE nut_nitvol, so
              !! immobilization gets first claim on nh4 each day and nitrification only
              !! sees what is left. That is a deliberate ordering choice, not a law.
              !! The clips below should be unreachable - reduc (above) already limits
              !! demand to wmin = no3 + nh4 + sum - but trnn is recomputed after reduc
              !! is applied, so the bound is approximate. Kept as a safety net.
              if (rnmn > 0.) then
                soil1(j)%mn(k)%nh4 = soil1(j)%mn(k)%nh4 + rnmn
              else
                imm_dmd = -rnmn
                imm_nh4 = Min(imm_dmd, soil1(j)%mn(k)%nh4)
                soil1(j)%mn(k)%nh4 = soil1(j)%mn(k)%nh4 - imm_nh4
                imm_no3 = Min(imm_dmd - imm_nh4, soil1(j)%mn(k)%no3)
                soil1(j)%mn(k)%no3 = soil1(j)%mn(k)%no3 - imm_no3
                !! rnmn reduced to the immobilization actually satisfied
                rnmn = -(imm_nh4 + imm_no3)
              end if
              
              !! P flows are computed with the C flows below (CENTURY phosphorus block)

              !!!=================================
              !!determine the final rate of the decomposition of each carbon pool and 
              !!allocation of c and nutrients to different som pools, as well as co2 emissions from different pools
	            lscta = min(soil1(j)%str(k)%c, lscta)              
              lslcta = min(soil1(j)%lig(k)%c, lslcta)
              !! jrc20261209c: the non-lignin flux cannot exceed the non-lignin pool (was uncapped: the pool was clipped
              !! at 1e-10 while the full flux went on to microbes and slow humus)
              lslncta = min(soil1(j)%nonlig(k)%c, lslncta)
              lscta = lslcta + lslncta
              
              !! total structural-litter co2, kept whole because it is reported as a c flux
              !! (soil_nutcarb_write). the two nut_np_flow calls below must each receive
              !! only THEIR share - lignin to s2, non-lignin to s1 - or the n carried by
              !! the respired c is counted twice. swat-c keeps these as separate array
              !! elements, CO2FSTR(k,LIG,j) and CO2FSTR(k,NONLIG,j).
              !! jrc20261204b: saturating humification - new slow/passive humus formed from structural lignin and
              !! microbial biomass x fsat = 1 - (hs + hp) / C_sat; the excess is respired (CO2, with its N and P)
              fsat = 1.; excs = 0.; excb = 0.
              if (csat_mult > 0.) then
                csat = csat_mult * (4.09 + 0.37 * (soil(j)%phys(k)%clay + csat_silt * soil(j)%phys(k)%silt)) * sol_mass / 1000.
                if (csat > 1.e-6) fsat = Max(0., Min(1., 1. - (soil1(j)%hs(k)%c + soil1(j)%hp(k)%c) / csat))
                excs = (1. - fsat) * .7 * lslcta
                excb = (1. - fsat) * bmcta * (1. - org_allo(cf_lyr)%abco2)
              end if
              org_flux%co2fstr = .3 * lslcta + excs
              org_flux%co2fstr = org_flux%co2fstr + org_allo(cf_lyr)%a1co2 * lslncta
              
              org_flux%cfstrs1 = a1 * lslncta
              org_flux%cfstrs2 = .7 * lslcta * fsat
              
              lmcta = min(soil1(j)%meta(k)%c, lmcta)
              org_flux%co2fmet = org_allo(cf_lyr)%a1co2 * lmcta
              
              
              org_flux%cfmets1 = a1 * lmcta
              
              org_flux%co2fs1 = org_allo(cf_lyr)%abco2 * bmcta + excb
              org_flux%co2fs2 = org_allo(cf_lyr)%asco2 * hscta
              org_flux%co2fs3 = org_allo(cf_lyr)%apco2 * hpcta
              
              !!!=================================
              !!transformation processes from passive (s3), slow (s2), metabolic (met), and non-lignin structural (str) pools to microbial pool
              
                      !!s3 (passive humus) to s1 (microbial)
                      org_flux%cfs3s1 = apx * hpcta              
                      call nut_np_flow (&
                            soil1(j)%hp(k)%c, soil1(j)%hp(k)%n,          & !input
                            1/org_ratio%ncbm, org_flux%cfs3s1,           & !input
                            org_flux%co2fs3,                             & !input
                            org_flux%efs3s1, org_flux%imms3s1,           & !output
                            org_flux%mnrs3s1)                            !output 
                                    
                      !!s2 (slow humus) to s1 (microbial)
                      org_flux%cfs2s1 = asx * hscta   
                      call nut_np_flow (&
                            soil1(j)%hs(k)%c, soil1(j)%hs(k)%n,          & !input
                            1/org_ratio%ncbm, org_flux%cfs2s1,           & !input
                            org_flux%co2fs2,                             & !input
                            org_flux%efs2s1, org_flux%imms2s1,           & !output
                            org_flux%mnrs2s1)                            !output              
                      
                      !!metabolic litter to s1 (microbial)
                      org_flux%cfmets1 = a1 * lmcta              
                      call nut_np_flow (&
                             soil1(j)%meta(k)%c, soil1(j)%meta(k)%n,     &  !input
                             1/org_ratio%ncbm, org_flux%cfmets1,         &  !input
                             org_flux%co2fmet,                           &  !input
                             org_flux%efmets1, org_flux%immmets1,        &  !output
                             org_flux%mnrmets1)                          !output             
                         
                      !!structural to s1   
                      org_flux%cfstrs1 = a1 * lslncta        
                      call nut_np_flow (                                     &
                             soil1(j)%str(k)%c, soil1(j)%str(k)%n,       &  !input
                             1/org_ratio%ncbm, org_flux%cfstrs1,         &  !input
                             org_allo(cf_lyr)%a1co2 * lslncta,           &  !input  non-lignin co2 share only
                             org_flux%efstrs1, org_flux%immstrs1,        &  !output
                             org_flux%mnrstrs1)                          !output              
              
              !!!=================================
              !!transformation processes from lignin structural (str) and metabolic (met) and  pools to s2 (slow humus)

                      !!str (structural litter) to s2 (slow humus)
                      org_flux%cfstrs2 = .7 * lslcta * fsat
                      call nut_np_flow (&
                             soil1(j)%str(k)%c, soil1(j)%str(k)%n,       & !input
                             1/org_ratio%nchs, org_flux%cfstrs2,         & !input
                             .3 * lslcta + excs,                                & !input  lignin co2 share only
                             org_flux%efstrs2, org_flux%immstrs2,        & !output
                             org_flux%mnrstrs2)                          !output              
                      
                      !!s1 (microbial biomass)to s2 (slow humus)
                      org_flux%cfs1s2 = bmcta * (1. - org_allo(cf_lyr)%abp - org_allo(cf_lyr)%abco2) * fsat                
                      call nut_np_flow (&
                            soil1(j)%microb(k)%c, soil1(j)%microb(k)%n,     & !input
                            1/org_ratio%nchs, org_flux%cfs1s2,              & !input
                            org_flux%co2fs1,                                & !input
                            org_flux%efs1s2, org_flux%imms1s2,              & !output
                            org_flux%mnrs1s2)                               !output  


              !!!=================================
              !!transformation processes from lignin structural (str) and metabolic (met) and  pools to s2 (slow humus)
                          
                      !!s1 (microbial biomass) to s3 (passive humus)
                      org_flux%cfs1s3 = bmcta * org_allo(cf_lyr)%abp * fsat              

                      call nut_np_flow (&
                            soil1(j)%microb(k)%c, soil1(j)%microb(k)%n,      & !input
                            1/org_ratio%nchp, org_flux%cfs1s3,               & !input
                            -99.0,                                           & !input  
                            org_flux%efs1s3, org_flux%imms1s3,               & !output
                            org_flux%mnrs1s3)                                !output  
                            
                            !-99 is used to here to avoid repeated calculation of 
                            !n supply during co2 emission during the decomposition of microbial biomass
                            ! as this process has been accounted for duing s1 to s2 transormaiton.
                      
                      !!s2 to s3 (passive humus)
                      org_flux%cfs2s3 = hscta * org_allo(cf_lyr)%asp   
                      call nut_np_flow (&
                            soil1(j)%hs(k)%c, soil1(j)%hs(k)%n,           & !input
                            1/org_ratio%nchp, org_flux%cfs2s3,            & !input
                            -99.0,                                        & !input  
                            org_flux%efs2s3, org_flux%imms2s3,            & !output
                            org_flux%mnrs2s3)                             !output
              !! N budget: gross N mineralization / immobilization implied by the organic-pool flows
              call nbal_add (j, k, nb_mineral, org_flux%mnrs3s1 + org_flux%mnrs2s1 + org_flux%mnrmets1 +   &
                   org_flux%mnrstrs1 + org_flux%mnrstrs2 + org_flux%mnrs1s2 + org_flux%mnrs1s3 + org_flux%mnrs2s3)
              call nbal_add (j, k, nb_immob, org_flux%imms3s1 + org_flux%imms2s1 + org_flux%immmets1 +     &
                   org_flux%immstrs1 + org_flux%immstrs2 + org_flux%imms1s2 + org_flux%imms1s3 + org_flux%imms2s3)
                            !-99 is used to here to avoid repeated calculation of 
                            !n supply during co2 emission during the decomposition of microbial biomass
                            ! as this process has been accounted for duing s1 to s2 transormaiton.              

              !!!=================================
              !! CENTURY phosphorus: the same eight C transfers carry P. P travels in
              !! proportion to C; the receiving pool's target C:P (cp_bm, cp_hs, cp_hp)
              !! decides whether the surplus is mineralized to labile P or labile P is
              !! immobilized. P released with respired CO2 is mineralized.
              call nut_np_flow (soil1(j)%hp(k)%c, soil1(j)%hp(k)%p, cp_bm, org_flux%cfs3s1,          &
                                org_flux%co2fs3, pfs3s1, pis3s1, pms3s1)
              call nut_np_flow (soil1(j)%hs(k)%c, soil1(j)%hs(k)%p, cp_bm, org_flux%cfs2s1,          &
                                org_flux%co2fs2, pfs2s1, pis2s1, pms2s1)
              call nut_np_flow (soil1(j)%meta(k)%c, soil1(j)%meta(k)%p, cp_bm, org_flux%cfmets1,     &
                                org_flux%co2fmet, pfmets1, pimets1, pmmets1)
              call nut_np_flow (soil1(j)%str(k)%c, soil1(j)%str(k)%p, cp_bm, org_flux%cfstrs1,       &
                                org_allo(cf_lyr)%a1co2 * lslncta, pfstrs1, pistrs1, pmstrs1)
              call nut_np_flow (soil1(j)%str(k)%c, soil1(j)%str(k)%p, cp_hs, org_flux%cfstrs2,       &
                                .3 * lslcta + excs, pfstrs2, pistrs2, pmstrs2)
              call nut_np_flow (soil1(j)%microb(k)%c, soil1(j)%microb(k)%p, cp_hs, org_flux%cfs1s2,  &
                                org_flux%co2fs1, pfs1s2, pis1s2, pms1s2)
              call nut_np_flow (soil1(j)%microb(k)%c, soil1(j)%microb(k)%p, cp_hp, org_flux%cfs1s3,  &
                                -99.0, pfs1s3, pis1s3, pms1s3)
              call nut_np_flow (soil1(j)%hs(k)%c, soil1(j)%hs(k)%p, cp_hp, org_flux%cfs2s3,          &
                                -99.0, pfs2s3, pis2s3, pms2s3)

              pmin_tot = pms3s1 + pms2s1 + pmmets1 + pmstrs1 + pmstrs2 + pms1s2 + pms1s3 + pms2s3
              pimm_tot = pis3s1 + pis2s1 + pimets1 + pistrs1 + pistrs2 + pis1s2 + pis1s3 + pis2s3
              !! immobilization cannot exceed labile P plus this step's mineralization;
              !! a shortfall lowers the P entering the receiving pools (C:P drifts up)
              pimm_fr = 1.
              if (pimm_tot > soil1(j)%mp(k)%lab + pmin_tot .and. pimm_tot > 1.e-12) then
                pimm_fr = max(0., soil1(j)%mp(k)%lab + pmin_tot) / pimm_tot
                pis3s1 = pis3s1 * pimm_fr;  pis2s1 = pis2s1 * pimm_fr;  pimets1 = pimets1 * pimm_fr
                pistrs1 = pistrs1 * pimm_fr; pistrs2 = pistrs2 * pimm_fr; pis1s2 = pis1s2 * pimm_fr
                pis1s3 = pis1s3 * pimm_fr;  pis2s3 = pis2s3 * pimm_fr
                pimm_tot = pimm_tot * pimm_fr
              end if

              soil1(j)%meta(k)%p = max(0., soil1(j)%meta(k)%p - pfmets1 - pmmets1)
              soil1(j)%str(k)%p = max(0., soil1(j)%str(k)%p - pfstrs1 - pfstrs2 - pmstrs1 - pmstrs2)
              soil1(j)%microb(k)%p = max(0., soil1(j)%microb(k)%p                                   &
                    + pfmets1 + pfstrs1 + pfs2s1 + pfs3s1                                           &
                    + pimets1 + pistrs1 + pis2s1 + pis3s1                                           &
                    - pfs1s2 - pfs1s3 - pms1s2 - pms1s3)
              soil1(j)%hs(k)%p = max(0., soil1(j)%hs(k)%p + pfstrs2 + pfs1s2 + pistrs2 + pis1s2     &
                    - pfs2s1 - pfs2s3 - pms2s1 - pms2s3)
              soil1(j)%hp(k)%p = max(0., soil1(j)%hp(k)%p + pfs1s3 + pfs2s3 + pis1s3 + pis2s3       &
                    - pfs3s1 - pms3s1)
              soil1(j)%mp(k)%lab = max(0., soil1(j)%mp(k)%lab + pmin_tot - pimm_tot)

              !! litter-derived mineralization -> rsd_laborg_p, humus/microbe-derived -> org_lab_p
              hnb_d(j)%rsd_laborg_p = hnb_d(j)%rsd_laborg_p + pmmets1 + pmstrs1 + pmstrs2
              hnb_d(j)%org_lab_p = hnb_d(j)%org_lab_p + pms3s1 + pms2s1 + pms1s2 + pms1s3 + pms2s3
              call pbal_add (j, k, pb_mineral, pmin_tot)
              call pbal_add (j, k, pb_immob, pimm_tot)

              !!!=================================
              !! respiration-based denitrification (uses today's respiration in this layer):
              !! denit_opt = 3 DayCent, denit_opt = 4 Parton/Wagena
              resp_dn = org_flux%co2fstr + org_flux%co2fmet + org_flux%co2fs1 + org_flux%co2fs2 + org_flux%co2fs3
              if (denit_opt == 3 .or. denit_opt == 4) then
                if (denit_opt == 3) then
                  call dc_denit (soil1(j)%mn(k)%no3, soil(j)%phys(k)%st, soil(j)%phys(k)%fc, soil(j)%phys(k)%wpmm, &
                       soil(j)%phys(k)%thick, soil(j)%phys(k)%por, soil(j)%phys(k)%bd, resp_dn, k, wdn, n2o_dn)
                else
                  wdn = pw_denit (soil1(j)%mn(k)%no3, soil(j)%phys(k)%st, soil(j)%phys(k)%fc,                    &
                       soil(j)%phys(k)%wpmm, soil(j)%phys(k)%thick, soil(j)%phys(k)%por, soil(j)%phys(k)%bd,     &
                       resp_dn, soil(j)%phys(k)%tmp, soil(j)%ly(k)%ph, soil(j)%phys(k)%clay, soil(j)%phys(k)%sand)
                end if
                soil1(j)%mn(k)%no3 = soil1(j)%mn(k)%no3 - wdn
                hnb_d(j)%denit = hnb_d(j)%denit + wdn
                call nbal_add (j, k, nb_denit, wdn)
                wdn_lyr = wdn_lyr + wdn
              end if
              !! N2O share of denitrification (n2o_den_opt; 0 = follows denit_opt)
              n2o_meth = n2o_den_opt
              if (n2o_meth == 0) then
                if (denit_opt == 3) n2o_meth = 1
                if (denit_opt == 4) n2o_meth = 2
              end if
              if (n2o_meth > 0 .and. wdn_lyr > 0.) then
                n2o_dn = wdn_lyr / (1. + n2o_den_ratio (n2o_meth, soil1(j)%mn(k)%no3, soil(j)%phys(k)%st,      &
                         soil(j)%phys(k)%fc, soil(j)%phys(k)%wpmm, soil(j)%phys(k)%thick, soil(j)%phys(k)%por,  &
                         soil(j)%phys(k)%bd, resp_dn, soil(j)%ly(k)%ph))
                call nbal_add_prof (j, np_n2o, n2o_dn)
                call nbal_add_prof (j, np_n2o_tot, n2o_dn)
              end if
              
              !!!=================================
              !!epic procedures (not used): calculating n supply - n demand 
                  !!df1 is the supply of n during structural litter decomposition (lsnta) - demand of n to meet the transformaitons of other pools
                  !! c pools into structural litter (0 as no other pools transformed into structural litter)  
	                df1 = lsnta 
                 
                  !!df2 is the supply of n during metabolic litter decomposition (lsnta) - demand of n to meet the transformaitons of other pools
                  !! c pools into metabolic litter (0 as no other pools transformed into structural litter)  
                  df2 = lmnta

                  !!!=================================              
                  x3 = apx * hpcta + asx * hscta + a1 * (lmcta + lslncta)  
                  !!x3 = amount of c transformed from passive, slow, metabolic, and non-lignin structural pools to microbial pool              
                  df3 = bmnta - org_ratio%ncbm * x3              
                  !!df3 is the supply of n during structural litter decomposition (lsnta) - demand of n to meet the transformaitons of passive, slow, metabolic, and non-lignin structural 
                  !! c pools into microbiomass pool    
                  soil1(j)%microb(k)%c = soil1(j)%microb(k)%c - bmcta + x3

                  !!!================================= 
                  org_con%x1 = (.7 * lslcta + bmcta * (1. - org_allo(cf_lyr)%abp - org_allo(cf_lyr)%abco2)) * fsat
                  !!x1 = amount of c transformed from  lignin structural and metabolic pools into slow humus             
                  df4 = hsnta - org_ratio%nchs * org_con%x1               
                  !!df4 is the supply of n during slow humus decomposition (hsnta) - demand of n to meet the transformaitons of lignin structural and metabolic pools 
                  !! c pools into slow humus      
                  soil1(j)%hs(k)%c = soil1(j)%hs(k)%c - hscta + org_con%x1

                  !!!=================================
                  org_con%x1 = hscta * org_allo(cf_lyr)%asp + bmcta * org_allo(cf_lyr)%abp * fsat
                  !!x1 = amount of c transformed from  s1 (microbial biomass) into s3 (passive humus)
                  df5 = hpnta - org_ratio%nchp * org_con%x1
                  !!df5 is the supply of n during passive humus decomposition (hpnta) - demand of n to meet the transformaitons of microbial biomass 
                  !! c pools into passive humus              
                  soil1(j)%hp(k)%c = soil1(j)%hp(k)%c - hpcta + org_con%x1
                                                               
                  !!!=================================              
                  df6 = sol_min_n - soil1(j)%mn(k)%no3
                  !!df6 supply of mineral n - available mineral n = n demanded from mineral pool
                  
                  !!!=================================
                  add = df1 + df2 + df3 + df4 + df5 + df6
                  adf1 = abs(df1)
                  adf2 = abs(df2)
                  adf3 = abs(df3)
                  adf4 = abs(df4)
                  adf5 = abs(df5)
                  tot = adf1 + adf2 + adf3 + adf4 + adf5
                  xx = add / (tot + 1.e-10)
                  !soil1(j)%str(k)%n=max(.001,soil1(j)%str(k)%n-df1+xx*adf1)
                  !soil1(j)%meta(k)%n=max(.001,soil1(j)%meta(k)%n-df2+xx*adf2)
                  !soil1(j)%microb(k)%n=soil1(j)%microb(k)%n-df3+xx*adf3
                  !soil1(j)%hs(k)%n=soil1(j)%hs(k)%n-df4+xx*adf4
                  !soil1(j)%hp(k)%n = soil1(j)%hp(k)%n - df5 + xx * adf5
              
              !!update c and n of different som pools
              !!=========================================
              !soil1(j)%str(k)%c = max(1.e-10, soil1(j)%str(k)%c - lscta)   ! instead of this, should be the sum lignon and non lignin c
              soil1(j)%lig(k)%c = max(1.e-10, soil1(j)%lig(k)%c - lslcta)
              ! soil1(j)%lig(k)%n = max(1.e-10, soil1(j)%lig(k)%n - lslncta)
              ! soil1(j)%nonlig(k)%c = max(1.e-10, soil1(j)%lig(k)%c - lslncta)
              soil1(j)%nonlig(k)%c = max(1.e-10, soil1(j)%nonlig(k)%c - lslncta) ! CC error correction.
              soil1(j)%str(k)%c = soil1(j)%nonlig(k)%c +  soil1(j)%lig(k)%c
                            
              soil1(j)%lig(k)%m = max(1.e-10, soil1(j)%lig(k)%m - lslcta / .42)
              ! soil1(j)%nonlig(k)%m = max(1.e-10, soil1(j)%lig(k)%m - lslncta / .42)
              soil1(j)%nonlig(k)%m = max(1.e-10, soil1(j)%nonlig(k)%m - lslncta / .42) ! CC error correcton
          
              soil1(j)%str(k)%m = max(1.e-10, soil1(j)%str(k)%m - lscta / .42)
              
              if (soil1(j)%meta(k)%m > 0.) then
                rto = max(0.42, soil1(j)%meta(k)%c / soil1(j)%meta(k)%m)
                soil1(j)%meta(k)%m = soil1(j)%meta(k)%m - lmcta / rto
                soil1(j)%meta(k)%c = soil1(j)%meta(k)%c - lmcta
              end if
              
              !! set residue decomposition for printing
              if (k == 1) then
                !! surface residue
                hrc_d(j)%rsd_surfdecay_c = lmcta + lscta
                !soil1(j)%rsd(k)%c = soil1(j)%rsd(k)%c - hrc_d(j)%rsd_surfdecay_c
              else
                !! subsurface and root residue
                hrc_d(j)%rsd_rootdecay_c = lmcta + lscta
                !soil1(j)%rsd(k)%c = soil1(j)%rsd(k)%c - hrc_d(j)%rsd_rootdecay_c
              end if 
                      
              if (soil1(j)%mn(k)%no3 < 0.0) soil1(j)%mn(k)%no3 = 0.0
              if (soil1(j)%mn(k)%nh4 < 0.0) soil1(j)%mn(k)%nh4 = 0.0

              soil1(j)%meta(k)%n = max(.001, soil1(j)%meta(k)%n - org_flux%efmets1 & !subtract n flow from met (metabolic litter) to s1 (microbial biomass)
                            - org_flux%mnrmets1)                    !subtract n immobilization during transformaiton from met (metabolic litter) to s1 (microbial biomass)

              soil1(j)%str(k)%n = max(.001, soil1(j)%str(k)%n - org_flux%efstrs1 & !subtract n flow from str (structural litter) to s1 (microbial biomass)
                            - org_flux%efstrs2                     &!subtract n flow from str (structural litter) to s2 (slow humus)
                            - org_flux%mnrstrs1                    &!subtract mineralization during transformation from str (structural litter) to s1 (microbial biomass)
                            - org_flux%mnrstrs2)                    !subtract mineralization during transformation from str (structural litter) to s2 (slow humus)

              soil1(j)%microb(k)%n = soil1(j)%microb(k)%n + org_flux%efmets1         & !add n flow from met (metabolic litter) to s1 (microbial biomass)
                    + org_flux%efstrs1                            & !add n flow from str (structural litter) to s1 (microbial biomass)
                    - org_flux%efs1s2                             & !subtract n flow from s1 (microbial biomass) to s2 (slow humus)
                    - org_flux%efs1s3                             & !subtract n flow from s1 (microbial biomass) to s3 (passive humus)
                    + org_flux%efs2s1                             & !add n flow from s2 (slow humus) to  s1 (microbial biomass)
                    + org_flux%efs3s1                             & !add n flow from s3 (passive humus) to s1 (microbial biomass)                  
                    - org_flux%mnrs1s2                            & !subtract mineralization during transformation from s1 (microbial biomass) to s2 (slow humus)
                    - org_flux%mnrs1s3                            & !subtract mineralization during transformation from s1 (microbial biomass) to s3 (passive humus)                   
                    + org_flux%immmets1                           & !add immobilization during transformaiton from met (metabolic litter) to s1 (microbial biomass)
                    + org_flux%immstrs1                           & !add immobilization during transformaiton from str (structural litter) to s1 (microbial biomass)
                    + org_flux%imms2s1                            & !add immobilization during transformaiton from s2 (slow humus) to  s1 (microbial biomass)
                    + org_flux%imms3s1                              !add immobilization during transformaiton from s3 (passive humus) to s1 (microbial biomass)
                    
              soil1(j)%hs(k)%n = soil1(j)%hs(k)%n + org_flux%efstrs2 +       & !add n flow from str (structural litter) to s2 (slow humus)
                    org_flux%efs1s2                               & !add n flow from s1 (microbial biomass) to s2 (slow humus)
                    - org_flux%efs2s1                             & !subtract n flow from s2 (slow humus) to  s1 (microbial biomass)
                    - org_flux%efs2s3                             & ! subtract n flow from s2 (slow humus) to  s3 (passive humus)                  
                    - org_flux%mnrs2s1                            & !subtract mineralization during transformation from s2 (slow humus) to  s1 (microbial biomass)
                    - org_flux%mnrs2s3                            & !subtract mineralization during transformation from s2 (slow humus) to  s3 (passive humus)                   
                    + org_flux%immstrs2                           & !add immobilization during transformation from str (structural litter) to s2 (slow humus)
                    + org_flux%imms1s2                              !add immobilization during transformation from s1 (microbial biomass) to s2 (slow humus)
              
              soil1(j)%hp(k)%n = soil1(j)%hp(k)%n + org_flux%efs1s3 +        & !add n flow from s1 (microbial biomass) to s3 (passive humus)
                    org_flux%efs2s3                               & !add n flow from s2 (slow humus) to s3 (passive humus)                   
                    - org_flux%efs3s1                             & !subtract n flow from s3 (passive humus) to s1 (microbial biomass)
                    - org_flux%mnrs3s1                            & !subtract mineralization.
                    + org_flux%imms1s3                            & !add immobilization during transformation from s1 (microbial biomass) to s3 (passive humus)
                    + org_flux%imms2s3                              !add immobilization during transformation from s2 (slow humus) to s3 (passive humus)
              
              !!update soil respiration
              !!===============================
              !!soil rspc for layer k
              rspc = .3 * lslcta + org_allo(cf_lyr)%a1co2 * (lslncta + lmcta) + org_allo(cf_lyr)%abco2 * bmcta + org_allo(cf_lyr)%asco2 * hscta + &
                     org_allo(cf_lyr)%apco2 * hpcta + excs + excb
              !!rspc_da is accounting variable summarizing co2 emissions from all soil layers
              hsc_d(j)%rsp_c = hsc_d(j)%rsp_c +  rspc 

              ! Save the modified no3 and nh4 and rspc
              org_con%no3 = soil1(j)%mn(k)%no3
              org_con%nh4 = soil1(j)%mn(k)%nh4
              org_con%resp = rspc

              ! Save the org_con, org_allo, org_ratio, org_tran values by soil layer
              soil1(j)%org_con_lr(k) = org_con     
              soil1(j)%org_allo_lr(k) = org_allo(cf_lyr)    
              soil1(j)%org_ratio_lr(k) = org_ratio    
              soil1(j)%org_tran_lr(k) = org_tran  
              
              ! Save the the org_flux for each layer and a total per day
              soil1(j)%org_flx_lr(k) = org_flux     
              soil1(j)%org_flx_tot = soil1(j)%org_flx_tot + soil1(j)%org_flx_lr(k) 
              
              !!update other variables used in swat
              !!==================================
              !soil1(j)%tot(k)%m = soil1(j)%str(k)%m + soil1(j)%meta(k)%m
              !soil1(j)%tot(k)%c = 100. * (soil1(j)%hs(k)%c + soil1(j)%hp(k)%c + soil1(j)%microb(k)%c) / sol_mass 
              ! soil1(j)%tot(k)%c = soil1(j)%hs(k)%c + soil1(j)%hp(k)%c + soil1(j)%microb(k)%c
              soil1(j)%tot(k)%c = soil1(j)%str(k)%c + soil1(j)%meta(k)%c + soil1(j)%hp(k)%c + soil1(j)%hs(k)%c + soil1(j)%microb(k)%c 
              soil1(j)%seq(k)%c = soil1(j)%hp(k)%c + soil1(j)%hs(k)%c + soil1(j)%microb(k)%c 
              !! tot%p is a diagnostic sum (it is no longer a separate decaying pool)
              soil1(j)%tot(k)%p = soil1(j)%str(k)%p + soil1(j)%meta(k)%p + soil1(j)%hp(k)%p +        &
                                  soil1(j)%hs(k)%p + soil1(j)%microb(k)%p
              if (soil1(j)%str(k)%c > 1.e-10) then
                soil1(j)%lig(k)%p = soil1(j)%str(k)%p * soil1(j)%lig(k)%c / soil1(j)%str(k)%c
                soil1(j)%nonlig(k)%p = soil1(j)%str(k)%p - soil1(j)%lig(k)%p
              end if

        end if  !soil temp and soil water > 0.

      end do      !soil layer loop

    return
    end subroutine cbn_zhang2
