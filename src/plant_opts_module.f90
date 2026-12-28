      module plant_opts_module
!!    optional plant-growth switches, read from plant.bsn (see plant_opts_read)
      implicit none
      !! .false. (default) = leaf area growth limited by water stress only: Sqrt(strsw)
      !! .true.            = SWAT2012 behaviour: limited by the most severe of water,
      !!                     temperature, N, P and aeration stress: Sqrt(reg)
      logical :: lai_reg_stress = .false.
      !! annual crops after maturity (phuacc >= 1): .false. (default) = leaf area stays at its
      !! last pre-maturity value until harvest/kill, so the crop keeps transpiring;
      !! .true. = leaf area declines by mat_lai_decay (fraction per day) after maturity
      logical :: mat_lai_opt = .false.
      real :: mat_lai_decay = 0.15
      !! harvest index basis (plant.bsn 4th value): .false. (default) = grain is topped up to
      !! harv_idx x TOTAL biomass (roots included); .true. = harv_idx x above-ground biomass
      logical :: hi_abgr = .false.
      !! maximum N harvest index for annual crops (plant.bsn 5th value): grain N may not
      !! exceed nhi_max x plant N; 0 (default) = off (grain N = cnyld x grain mass)
      real :: nhi_max = 0.
      !! cold annuals (plant.bsn 6th value): .false. (default) = dormant when daylength falls
      !! below the dormancy threshold (if phuacc < 0.75); .true. = no daylength dormancy, growth
      !! continues whenever temperature allows (limited by temperature stress)
      logical :: cold_ann_nodorm = .false.
      !! per-crop override (plant.bsn optional 4th line: nodorm_crops name1 name2 ...): when the
      !! line is present, only the listed cold annuals skip daylength dormancy
      integer :: n_nodorm = 0
      character(len=40), dimension(50) :: nodorm_crops = ""
      !! heat units to maturity (plant.bsn 7th value): .false. (default) = phumat from a
      !! climate-based spring planting day and days_mat (plant_init); .true. = at each planting,
      !! heat units from the actual planting day to the crop's next scheduled harvest (crops
      !! killed without harvest, e.g. cover crops, keep the plant_init value)
      logical :: phu_plant = .false.
      !! grazing of surface crop residue (pl_graze): residue is grazed when the surface residue
      !! is at least graze_rsd_min (kg/ha) and never below it; < 0 = residue grazing off.
      !! plant.bsn optional keyword line: graze_rsd_min <kg/ha>
      real :: graze_rsd_min = 500.
      !! aeration stress basis (pl_waterup). plant.bsn optional keyword line:
      !!   aer_rootzone <0|1> [min_depth_mm]
      !! 0 (default) = upstream: saturation of the WHOLE soil profile, so a saturated subsoil
      !!   below the root zone (e.g. below a tile drain) stresses the crop;
      !! 1 = saturation of the layers within max(root depth, aer_min_dep) only (the layer that
      !!   holds that depth is counted pro rata)
      integer :: aer_rootzone = 0
      real :: aer_min_dep = 300.
      !! jrc-peren: herbaceous perennials (perennial with bm_tree_max = 0: forages, grasses, alfalfa).
      !! plant.bsn optional keyword line:  peren_herb <rt_tov> [dorm_dieoff] [leaf_tov_mo]
      !!   rt_tov      live-root turnover, fraction of root mass per year, applied daily while the
      !!               plant is alive (dead roots -> soil residue by root distribution). < 0 = all
      !!               peren_herb processes off (original behaviour). default 0.5
      !!   dorm_dieoff fraction of leaf+stem mass that dies at onset of dormancy (-> surface residue);
      !!               < 0 = use plants.plt bm_dieoff. default -1
      !!   leaf_tov_mo leaf lifespan (months) for continuous leaf turnover during growth;
      !!               <= 0 = use plants.plt leaf_tov_mn. default 0
      logical :: peren_herb_on = .true.
      real :: peren_rt_tov = 0.5
      real :: peren_dorm_dieoff = -1.
      real :: peren_leaf_tov = 0.
      !! jrc20261209a: transpiration-efficiency (Tanner-Sinclair) limit on daily growth (pl_biomass_gro).
      !! plant.bsn optional keyword lines:
      !!   te_lim  <k_Pa> [vpd_min_kPa]   k for all crops (g biomass x kPa / kg water transpired = Pa);
      !!                                  0 (default) = off, upstream behaviour
      !!   te_crop <name> <k_Pa>          per-crop k (overrides te_lim; <= 0 = off for that crop)
      !! Daily growth <= 10 x k x transpiration (mm) / VPD_day (kPa) kg/ha, VPD_day = 0.75 x (e_s(tmax) - e_a),
      !! e_a = e_s(tave) x rhum, floored at vpd_min (default 0.3 kPa). The shortfall counts as water stress
      !! (strsw), so it also enters reg, the harvest-index water-stress sum and leaf growth.
      real :: te_k = 0.
      real :: te_vpd_min = 0.3
      integer :: n_te_crop = 0
      character(len=40), dimension(50) :: te_crop_nm = ""
      real, dimension(50) :: te_crop_k = 0.
      !! jrc20261222a: plant water uptake compensation form (pl_waterup). plant.bsn optional keyword line:
      !!   epco_mode <0|1>
      !! 0 (default) = upstream: each layer's demand is raised by epco x the cumulative demand of the layers above,
      !!   whether or not that demand was met; total compensation grows with the number of layers;
      !! 1 = unmet demand only: layers first take their own demand share; then epco x (potential - actual uptake)
      !!   is drawn from the water left in the root zone, in proportion to that water (layer holding the root
      !!   depth counted pro rata). epco = share of the day's shortfall that deeper roots can make up.
      integer :: epco_mode = 0

      !! jrc20261223a: drought floor of the harvest index (pl_seed_gro). plant.bsn optional keyword line:
      !!   hi_floor <0|1>
      !! 0 (default) = upstream: water stress lowers the harvest index to harv_idx / 2 at most; plants.plt harv_idx_ws is not used;
      !! 1 = floor is plants.plt harv_idx_ws (capped at harv_idx). harv_idx_ws <= 0 falls back to harv_idx / 2.
      !!   Set harv_idx_ws for every crop grown before using 1 (e.g. the template soyb value is 0.01).
      integer :: hi_floor = 0

      !! jrc20261224a: stem reserves fill grain in Triticeae cereals (pl_partition). plant.bsn optional keyword line:
      !!   stem_rsv <fraction>
      !! 0 (default) = upstream: seed can only take the day's growth, so grain stops when drought stops growth.
      !! > 0: from phuacc 0.5 the shortfall of seed against the current harvest index is taken from stem mass; the total moved
      !!   per crop is at most this fraction of the stem mass there would be without the transfer.
      !! Crops: wheat (swht wwht dwht), barley (barl wbar), triticale (trit), cereal rye (rye), and their era copies (name + digits).
      real :: stem_rsv = 0.

      contains

!!    true for annual Triticeae grains: exact plants.plt name, or that name followed by digits only (era copies, e.g. barl80)
      logical function is_triticeae (cname)
        character(len=*), intent (in) :: cname
        character(len=4), dimension(7), parameter :: nm = ["swht", "wwht", "dwht", "barl", "wbar", "trit", "rye "]
        integer :: k, n
        is_triticeae = .false.
        do k = 1, size(nm)
          n = len_trim(nm(k))
          if (len_trim(cname) < n) cycle
          if (cname(1:n) /= nm(k)(1:n)) cycle
          if (verify(trim(cname(n+1:)), "0123456789") == 0) then
            is_triticeae = .true.
            return
          end if
        end do
      end function is_triticeae

!!    transpiration-efficiency coefficient (Pa) for a crop; 0 = no limit
      real function te_k_for (cname)
        character(len=*), intent (in) :: cname
        integer :: k
        te_k_for = te_k
        do k = 1, n_te_crop
          if (trim(te_crop_nm(k)) == trim(cname)) then
            te_k_for = max(0., te_crop_k(k))
            return
          end if
        end do
      end function te_k_for


      subroutine plant_opts_read
!!    plant.bsn layout (free format):
!!      line 1: title
!!      line 2: header   lai_reg_stress  mat_lai_opt  mat_lai_decay  hi_abgr  nhi_max  cold_ann_nodorm  phu_plant
!!      line 3: values   0|1             0|1          0.15           0|1      0.       0|1              0|1  (2nd-7th optional)
!!    absent file -> defaults
        logical :: i_exist
        integer :: iu, eof, ilai, imat, ihi, icd, iphu, k
        real :: dec, nhi
        character(len=500) :: line
        character(len=500) :: tmp
        inquire (file="plant.bsn", exist=i_exist)
        if (i_exist) then
          open (newunit=iu, file="plant.bsn", iostat=eof)
          read (iu, '(a)', iostat=eof) line
          read (iu, '(a)', iostat=eof) line
          ilai = 0
          imat = 0
          dec = 0.15
          ihi = 0
          nhi = 0.
          icd = 0
          iphu = 0
          read (iu, '(a)', iostat=eof) line
          read (line, *, iostat=eof) ilai, imat, dec, ihi, nhi, icd, iphu
          if (eof /= 0) then
            iphu = 0
            read (line, *, iostat=eof) ilai, imat, dec, ihi, nhi, icd
          end if
          if (eof /= 0) then
            icd = 0
            read (line, *, iostat=eof) ilai, imat, dec, ihi, nhi
          end if
          if (eof /= 0) then
            ihi = 0
            nhi = 0.
            read (line, *, iostat=eof) ilai, imat, dec
          end if
          if (eof /= 0) then
            dec = 0.15
            read (line, *, iostat=eof) ilai, imat
            if (eof /= 0) then
              imat = 0
              read (line, *, iostat=eof) ilai
            end if
          end if
          if (eof /= 0) then
            write (9001,*) "WARNING: plant.bsn could not be parsed; using defaults"
            ilai = 0
            imat = 0
            dec = 0.15
          end if
          !! optional lines after line 3: "graze_rsd_min <kg/ha>", "aer_rootzone <0|1> [mm]" (keywords required) and
          !! "nodorm_crops <names>" (keyword optional; first other non-blank line)
          do
            read (iu, '(a)', iostat=eof) line
            if (eof /= 0) exit
            if (len_trim(line) == 0) cycle
            if (index(adjustl(line), "graze_rsd_min") == 1) then
              tmp = adjustl(line)
              tmp = tmp(14:)
              read (tmp, *, iostat=eof) graze_rsd_min
              if (eof /= 0) then
                write (9001,*) "WARNING: plant.bsn graze_rsd_min value could not be read; using 500"
                graze_rsd_min = 500.
              end if
            else if (index(adjustl(line), "aer_rootzone") == 1) then
              tmp = adjustl(line)
              tmp = tmp(13:)
              read (tmp, *, iostat=eof) aer_rootzone, aer_min_dep
              if (eof /= 0) then
                aer_min_dep = 300.
                read (tmp, *, iostat=eof) aer_rootzone
              end if
              if (eof /= 0 .or. aer_rootzone < 0 .or. aer_rootzone > 1) then
                write (9001,*) "WARNING: plant.bsn aer_rootzone value could not be read; using 0"
                aer_rootzone = 0
              end if
              if (aer_min_dep < 0.) aer_min_dep = 0.
            else if (index(adjustl(line), "peren_herb") == 1) then   !! jrc-peren
              tmp = adjustl(line)
              tmp = tmp(11:)
              read (tmp, *, iostat=eof) peren_rt_tov, peren_dorm_dieoff, peren_leaf_tov
              if (eof /= 0) then
                peren_leaf_tov = 0.
                read (tmp, *, iostat=eof) peren_rt_tov, peren_dorm_dieoff
              end if
              if (eof /= 0) then
                peren_dorm_dieoff = -1.
                read (tmp, *, iostat=eof) peren_rt_tov
              end if
              if (eof /= 0) then
                write (9001,*) "WARNING: plant.bsn peren_herb values could not be read; using 0.5 -1 0"
                peren_rt_tov = 0.5
              end if
              peren_herb_on = (peren_rt_tov >= 0.)
            else if (index(adjustl(line), "te_lim") == 1) then        !! jrc20261209a
              tmp = adjustl(line)
              tmp = tmp(7:)
              read (tmp, *, iostat=eof) te_k, te_vpd_min
              if (eof /= 0) then
                te_vpd_min = 0.3
                read (tmp, *, iostat=eof) te_k
              end if
              if (eof /= 0 .or. te_k < 0.) then
                write (9001,*) "WARNING: plant.bsn te_lim value could not be read; using 0 (off)"
                te_k = 0.
              end if
              if (te_vpd_min <= 0.) te_vpd_min = 0.3
            else if (index(adjustl(line), "te_crop") == 1) then       !! jrc20261209a
              tmp = adjustl(line)
              tmp = tmp(8:)
              if (n_te_crop < 50) then
                n_te_crop = n_te_crop + 1
                read (tmp, *, iostat=eof) te_crop_nm(n_te_crop), te_crop_k(n_te_crop)
                if (eof /= 0) then
                  write (9001,*) "WARNING: plant.bsn te_crop line could not be read: ", trim(line)
                  n_te_crop = n_te_crop - 1
                end if
              end if
            else if (index(adjustl(line), "epco_mode") == 1) then     !! jrc20261222a
              tmp = adjustl(line)
              tmp = tmp(10:)
              read (tmp, *, iostat=eof) epco_mode
              if (eof /= 0 .or. epco_mode < 0 .or. epco_mode > 1) then
                write (9001,*) "WARNING: plant.bsn epco_mode value could not be read; using 0"
                epco_mode = 0
              end if
            else if (index(adjustl(line), "hi_floor") == 1) then      !! jrc20261223a
              tmp = adjustl(line)
              tmp = tmp(9:)
              read (tmp, *, iostat=eof) hi_floor
              if (eof /= 0 .or. hi_floor < 0 .or. hi_floor > 1) then
                write (9001,*) "WARNING: plant.bsn hi_floor value could not be read; using 0"
                hi_floor = 0
              end if
            else if (index(adjustl(line), "stem_rsv") == 1) then      !! jrc20261224a
              tmp = adjustl(line)
              tmp = tmp(9:)
              read (tmp, *, iostat=eof) stem_rsv
              if (eof /= 0 .or. stem_rsv < 0. .or. stem_rsv > 1.) then
                write (9001,*) "WARNING: plant.bsn stem_rsv value could not be read; using 0"
                stem_rsv = 0.
              end if
            else if (n_nodorm == 0) then
              call parse_nodorm (line)
            end if
          end do
          close (iu)
          lai_reg_stress = (ilai == 1)
          mat_lai_opt = (imat == 1)
          if (dec > 0. .and. dec <= 1.) mat_lai_decay = dec
          hi_abgr = (ihi == 1)
          if (nhi > 0. .and. nhi < 1.) nhi_max = nhi
          cold_ann_nodorm = (icd == 1)
          phu_plant = (iphu == 1)
        else
          !! absent file -> suite ("universal") settings used at every test site (2026-11-21):
          !! plant.bsn line 3 = 1 1 0.15 1 0.65 0 1, no nodorm_crops line, graze_rsd_min 500,
          !! aer_rootzone 0. A plant.bsn file, when present, is read exactly as before.
          lai_reg_stress = .true.
          mat_lai_opt = .true.
          mat_lai_decay = 0.15
          hi_abgr = .true.
          nhi_max = 0.65
          cold_ann_nodorm = .false.
          phu_plant = .true.
          write (9001,*) "plant.bsn absent: suite defaults 1 1 0.15 1 0.65 0 1"
        end if
        write (9001,'(a,l3,a,l3,a,f6.3)') " plant options lai_reg_stress: ", lai_reg_stress, &
             "  mat_lai_opt: ", mat_lai_opt, "  mat_lai_decay: ", mat_lai_decay
        write (9001,'(a,l3,a,f6.3,a,l3,a,l3)') " plant options hi_abgr: ", hi_abgr, "  nhi_max: ", nhi_max, &
             "  cold_ann_nodorm: ", cold_ann_nodorm, "  phu_plant: ", phu_plant
        if (n_nodorm > 0) write (9001,'(a,50(1x,a))') " plant options nodorm_crops:",          &
             (trim(nodorm_crops(k)), k = 1, n_nodorm)
        write (9001,'(a,f8.1,a)') " plant options graze_rsd_min: ", graze_rsd_min, " kg/ha (< 0 = no residue grazing)"
        write (9001,'(a,i2,a,f8.1,a)') " plant options aer_rootzone: ", aer_rootzone, "  aer_min_dep: ", &
             aer_min_dep, " mm (0 = whole-profile aeration stress)"
        write (9001,'(a,l3,a,f6.3,a,f6.3,a,f6.2)') " plant options peren_herb (jrc-peren): ", peren_herb_on, &
             "  rt_tov/yr: ", peren_rt_tov, "  dorm_dieoff: ", peren_dorm_dieoff, "  leaf_tov_mo: ", peren_leaf_tov
        write (9001,'(a,f7.2,a,f6.2,a,i3)') " plant options te_lim (jrc20261209a; 0 = off) k Pa: ", te_k, &
             "  vpd_min kPa: ", te_vpd_min, "  te_crop lines: ", n_te_crop
        do k = 1, n_te_crop
          write (9001,'(a,a,f7.2)') "   te_crop ", trim(te_crop_nm(k)), te_crop_k(k)
        end do
        if (epco_mode == 1) write (9001,'(a)') " plant options epco_mode (jrc20261222a): 1 = unmet demand only"
        if (hi_floor == 1) write (9001,'(a)') " plant options hi_floor (jrc20261223a): 1 = drought floor is harv_idx_ws"
        if (stem_rsv > 0.) write (9001,'(a,f6.3)') " plant options stem_rsv (jrc20261224a), max fraction of stem to grain: ", stem_rsv
      end subroutine plant_opts_read

!!    parse "nodorm_crops name1 name2 ..." (keyword optional)
      subroutine parse_nodorm (line)
        character(len=*), intent (in) :: line
        character(len=40) :: tok
        integer :: i, j, n
        n = len_trim(line)
        i = 1
        n_nodorm = 0
        do while (i <= n)
          do while (i <= n .and. (line(i:i) == ' ' .or. line(i:i) == char(9) .or. line(i:i) == ','))
            i = i + 1
          end do
          if (i > n) exit
          j = i
          do while (j <= n .and. line(j:j) /= ' ' .and. line(j:j) /= char(9) .and. line(j:j) /= ',')
            j = j + 1
          end do
          tok = line(i:j-1)
          if (trim(tok) /= "nodorm_crops" .and. n_nodorm < 50) then
            n_nodorm = n_nodorm + 1
            nodorm_crops(n_nodorm) = tok
          end if
          i = j
        end do
      end subroutine parse_nodorm

!!    true if this cold annual skips daylength dormancy
      logical function nodorm_for (cname)
        character(len=*), intent (in) :: cname
        integer :: k
        if (n_nodorm == 0) then
          nodorm_for = cold_ann_nodorm
          return
        end if
        nodorm_for = .false.
        do k = 1, n_nodorm
          if (trim(nodorm_crops(k)) == trim(cname)) then
            nodorm_for = .true.
            return
          end if
        end do
      end function nodorm_for

!!    heat units to maturity = heat units from the actual planting day to this crop's next
!!    scheduled harvest (phu_plant). Crops whose next operation is a kill without harvest
!!    (cover crops) keep the phumat from plant_init.
      subroutine phu_from_planting (j, ipl, idp)
        use plant_module
        use plant_data_module
        use climate_module, only : wgn, wst, wgn_pms, tmp
        use hydrograph_module, only : ob
        use hru_module, only : hru, dormhr
        use mgt_operations_module, only : sched
        use time_module, only : time
        integer, intent (in) :: j, ipl, idp
        integer :: ig, yidx, yrc, dday, ylen
        integer :: iob, iwst, iwgn, k, iday, mo, day_mo, isched, iop, nops, ndays, hday
        integer, dimension(12), parameter :: cum = [0,31,59,90,120,151,181,212,243,273,304,334]
        real :: tave, phutot, sd, sdlat, dayl
        logical :: skip_dorm
        character(len=40) :: crop
        external :: xmon
        isched = hru(j)%mgt_ops
        if (isched <= 0) return
        nops = sched(isched)%num_ops
        if (nops <= 0) return
        crop = pcomdb(pcom(j)%pcomdb)%pl(ipl)%cpnm
        hday = 0
        iop = hru(j)%cur_op
        do k = 1, nops
          iop = iop + 1
          if (iop > nops) iop = 1
          if (sched(isched)%mgt_ops(iop)%op_char /= crop) cycle
          select case (trim(sched(isched)%mgt_ops(iop)%op))
          case ("harv", "hvkl")
            hday = sched(isched)%mgt_ops(iop)%jday
            if (hday <= 0 .and. sched(isched)%mgt_ops(iop)%mon > 0)                                  &
              hday = cum(sched(isched)%mgt_ops(iop)%mon) + sched(isched)%mgt_ops(iop)%day
            exit
          case ("kill")
            return                    !! killed before any harvest: cover crop, keep phumat
          end select
        end do
        if (hday <= 0) return
        ndays = hday - time%day
        if (ndays <= 0) ndays = ndays + 365
        iob = hru(j)%obj_no
        iwst = ob(iob)%wst
        iwgn = wst(iwst)%wco%wgn
        !! cold annuals with daylength dormancy: no heat while dormant, and phuacc restarts at 0 when
        !! dormancy ends (pl_dormant), so only heat after the last dormant day counts
        skip_dorm = (pldb(idp)%typ == "cold_annual" .and. .not. nodorm_for(pldb(idp)%plantnm))
        !! daily measured temperatures (wth.tmp, in memory) for the season when available;
        !! monthly weather-generator means for missing values or a simulated gage
        ig = wst(iwst)%wco%tgage
        yrc = time%yrc
        dday = time%day
        yidx = 0
        if (ig > 0) yidx = time%yrs - tmp(ig)%yrs_start
        phutot = 0.
        do k = 0, ndays - 1
          if (k > 0) then
            dday = dday + 1
            ylen = 365
            if (mod(yrc,4) == 0 .and. (mod(yrc,100) /= 0 .or. mod(yrc,400) == 0)) ylen = 366
            if (dday > ylen) then
              dday = 1
              yrc = yrc + 1
              yidx = yidx + 1
            end if
          end if
          iday = min(dday, 365)
          if (skip_dorm) then
            sd = Asin(.4 * Sin((Real(iday) - 82.) / 58.09))
            sdlat = -wgn_pms(iwgn)%latsin * Tan(sd) / wgn_pms(iwgn)%latcos
            if (sdlat > 1.) then
              dayl = 0.
            else if (sdlat >= -1.) then
              dayl = 7.6394 * Acos(sdlat)
            else
              dayl = 7.6394 * 3.1416
            end if
            !! dormant day: pl_dormant resets phuacc to 0 when a cold annual leaves dormancy, so the
            !! target is the heat accumulated after the last dormant day
            if (dayl - dormhr(j) < wgn_pms(iwgn)%daylmn) then
              phutot = 0.
              cycle
            end if
          end if
          tave = -999.
          if (ig > 0) then
            if (yidx >= 1 .and. yidx <= tmp(ig)%nbyr) then
              if (tmp(ig)%ts(dday,yidx) > -97. .and. tmp(ig)%ts2(dday,yidx) > -97.)                   &
                tave = (tmp(ig)%ts(dday,yidx) + tmp(ig)%ts2(dday,yidx)) / 2.
            end if
          end if
          if (tave < -998.) then
            call xmon (iday, mo, day_mo)
            tave = (wgn(iwgn)%tmpmx(mo) + wgn(iwgn)%tmpmn(mo)) / 2.
          end if
          if (tave > pldb(idp)%t_base) phutot = phutot + (tave - pldb(idp)%t_base)
        end do
        if (phutot > 1.) pcom(j)%plcur(ipl)%phumat = phutot
      end subroutine phu_from_planting

      end module plant_opts_module
