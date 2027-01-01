      subroutine carbon_init_read
!!    read the optional CENTURY initialization file carbon_init.bsn
!!      line 1: title
!!      line 2: header   seq_excl_litter  passive_cap  mathers_fallback
!!      line 3: values   0|1              0.96         0|1     (2nd and 3rd optional)
!!    absent file -> default (0)
      use carbon_module, only : seq_excl_litter, passive_cap, mathers_fallback, org_to_hs, surf_resp_frac, surf_lig_k, surf_lig_ref, lyr_sorb, &
        abco2_file, soil_rsd_decay, soil_resp_frac, mix_fix, abg_resp_frac, csat_mult, csat_silt, till_pools, &
        dom_frac, dom_jmax, dom_k, sfo_on, sfo_mix, sfo_k, sfo_bmix, passive_min
      implicit none
      logical :: i_exist
      integer :: iu, eof, iv, ifb
      real :: cap, ohs, srf, slk, slr
      integer :: isorb
      character(len=500) :: line
      inquire (file="carbon_init.bsn", exist=i_exist)
      if (i_exist) then
        open (newunit=iu, file="carbon_init.bsn", iostat=eof)
        read (iu, '(a)', iostat=eof) line
        read (iu, '(a)', iostat=eof) line
        iv = 0
        cap = 0.96
        ifb = 0
        read (iu, '(a)', iostat=eof) line
        ohs = org_to_hs
        srf = surf_resp_frac
        slk = surf_lig_k; slr = surf_lig_ref
        isorb = lyr_sorb
        read (line, *, iostat=eof) iv, cap, ifb, ohs, srf, slk, slr, isorb   !! 8th optional (jrc20261129c)
        if (eof /= 0) then
          isorb = lyr_sorb; slk = surf_lig_k; slr = surf_lig_ref
          read (line, *, iostat=eof) iv, cap, ifb, ohs, srf, slk, slr   !! 6th-7th optional (jrc20261129a)
        end if
        if (eof /= 0) then
          slk = surf_lig_k; slr = surf_lig_ref
          read (line, *, iostat=eof) iv, cap, ifb, ohs, srf, slk
        end if
        if (eof /= 0) then
          slk = surf_lig_k; slr = surf_lig_ref
          read (line, *, iostat=eof) iv, cap, ifb, ohs, srf     !! 5th value optional (jrc20261128a)
        end if
        if (eof /= 0) then
          srf = surf_resp_frac
          read (line, *, iostat=eof) iv, cap, ifb, ohs
        end if
        if (eof /= 0) then
          ohs = org_to_hs
          read (line, *, iostat=eof) iv, cap, ifb
        end if
        if (eof /= 0) then
          cap = 0.96
          ifb = 0
          read (line, *, iostat=eof) iv, cap
          if (eof /= 0) then
            cap = 0.96
            read (line, *, iostat=eof) iv
          end if
        end if
        if (eof /= 0) then
          write (9001,*) "WARNING: carbon_init.bsn could not be parsed; using defaults"
          iv = 0
          cap = 0.96
          ifb = 0
        end if
        close (iu)
        seq_excl_litter = (iv == 1)
        if (cap > 0. .and. cap < 1.) passive_cap = cap
        mathers_fallback = (ifb == 1)
        if (ohs <= 1.) org_to_hs = ohs
        if (srf >= 0. .and. srf < 1.) surf_resp_frac = srf
        if (slk >= 0.) surf_lig_k = slk
        if (slr > 0. .and. slr < 1.) surf_lig_ref = slr
        if (isorb == 0 .or. isorb == 1) lyr_sorb = isorb
      else
        !! absent file -> suite ("universal") settings used at every test site (2026-11-21):
        !! 1 0.96 0 0. A carbon_init.bsn file, when present, is read exactly as before.
        seq_excl_litter = .true.
        write (9001,*) "carbon_init.bsn absent: suite defaults 1 0.96 0 0"
      end if
      write (9001,'(a,l3,a,f6.3,a,l3)') " carbon init options seq_excl_litter: ", seq_excl_litter, &
           "  passive_cap: ", passive_cap, "  mathers_fallback: ", mathers_fallback
      write (9001,'(a,i2)') " carbon init option lyr_sorb (layer 2..n microbial-C leaching sorption): ", lyr_sorb
      write (9001,'(a,f6.3,a,f6.3)') " carbon init option surf_lig_k (surface decay x exp(-k(lig-ref))): ", surf_lig_k, &
           "  surf_lig_ref: ", surf_lig_ref
      write (9001,'(a,f6.3)') " carbon init option surf_resp_frac (surface-residue C respired at the surface): ", surf_resp_frac
      write (9001,'(a,f6.3)') " carbon init option org_to_hs (0 = all to litter, <0 = 1 - rtof): ", org_to_hs
      !! jrc20261130a: optional carbon_opts.bsn - title line, then 'key value' lines (any order)
      inquire (file="carbon_opts.bsn", exist=i_exist)
      if (i_exist) then
        open (newunit=iu, file="carbon_opts.bsn", iostat=eof)
        read (iu, '(a)', iostat=eof) line
        do
          read (iu, '(a)', iostat=eof) line
          if (eof /= 0) exit
          line = adjustl(line)
          if (line(1:10) == "abco2_file") then
            read (line(11:), *, iostat=eof) isorb; if (eof == 0 .and. (isorb == 0 .or. isorb == 1)) abco2_file = isorb
          else if (line(1:14) == "soil_rsd_decay") then
            read (line(15:), *, iostat=eof) isorb; if (eof == 0 .and. (isorb == 0 .or. isorb == 1)) soil_rsd_decay = isorb
          else if (line(1:7) == "mix_fix") then
            read (line(8:), *, iostat=eof) isorb; if (eof == 0 .and. (isorb == 0 .or. isorb == 1)) mix_fix = isorb
          else if (line(1:10) == "till_pools") then
            read (line(11:), *, iostat=eof) isorb; if (eof == 0 .and. (isorb == 0 .or. isorb == 1)) till_pools = isorb
          else if (line(1:8) == "dom_frac") then
            read (line(9:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0. .and. srf <= 1.) dom_frac = srf
          else if (line(1:8) == "dom_jmax") then
            read (line(9:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0.) dom_jmax = srf
          else if (line(1:5) == "dom_k") then
            read (line(6:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0.) dom_k = srf
          else if (line(1:6) == "sfo_on") then
            read (line(7:), *, iostat=eof) isorb; if (eof == 0 .and. (isorb == 0 .or. isorb == 1)) sfo_on = isorb
          else if (line(1:7) == "sfo_mix") then
            read (line(8:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0. .and. srf <= 1.) sfo_mix = srf
          else if (line(1:8) == "sfo_bmix") then
            read (line(9:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0. .and. srf <= 1.) sfo_bmix = srf
          else if (line(1:5) == "sfo_k") then
            read (line(6:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0. .and. srf <= 1.) sfo_k = srf
          else if (line(1:9) == "csat_mult") then
            read (line(10:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0.) csat_mult = srf
          else if (line(1:9) == "csat_silt") then
            read (line(10:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0. .and. srf <= 1.) csat_silt = srf
          else if (line(1:13) == "abg_resp_frac") then
            read (line(14:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0. .and. srf < 1.) abg_resp_frac = srf
          else if (line(1:11) == "passive_min") then
            read (line(12:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0. .and. srf < 1.) passive_min = srf
          else if (line(1:14) == "soil_resp_frac") then
            read (line(15:), *, iostat=eof) srf; if (eof == 0 .and. srf >= 0. .and. srf < 1.) soil_resp_frac = srf
          end if
          eof = 0
        end do
        close (iu)
      end if
      write (9001,'(a,i2,a,i2,a,f6.3,a,i2)') " carbon opts: abco2_file ", abco2_file, "  soil_rsd_decay ", soil_rsd_decay, &
           "  soil_resp_frac ", soil_resp_frac, "  mix_fix ", mix_fix
      write (9001,'(a,2f7.3)') " carbon opts: csat_mult, csat_silt (saturating humification; 0 = off) ", csat_mult, csat_silt
      write (9001,'(a,i2)') " carbon opts: till_pools (1 = tillage factor on slow + passive humus only) ", till_pools
      write (9001,'(a,f6.3)') " carbon opts: abg_resp_frac (above-ground residue C respired entering litter) ", abg_resp_frac
      if (passive_min > 0.) write (9001,'(a,f6.3)') " carbon opts: passive_min (least passive share, silt + clay >= 35 %) ", passive_min
      write (9001,'(a,3f9.4)') " carbon opts: dom_frac, dom_jmax, dom_k (surface DOM route to slow humus; 0 = off) ", &
           dom_frac, dom_jmax, dom_k
      write (9001,'(a,i2,3f9.5)') " carbon opts: sfo_on, sfo_mix, sfo_k, sfo_bmix (surface organic layer, not soil; 0 = off) ", &
           sfo_on, sfo_mix, sfo_k, sfo_bmix
      return
      end subroutine carbon_init_read
