      subroutine p_parm_read
!!    ~ ~ ~ PURPOSE ~ ~ ~
!!    read the optional phosphorus parameter file phosphorus.bsn
!!    file layout (free format, one data line):
!!      line 1: title
!!      line 2: header   cp_bm  cp_hs  cp_hp  p_limit_decomp  lat_solp
!!      line 3: values   80.    80.    80.    1               1
!!    p_limit_decomp and lat_solp are integers: 1 = on, 0 = off.
!!    if the file is absent the defaults in carbon_module are used.
      use carbon_module, only : cp_bm, cp_hs, cp_hp, p_limit_decomp, lat_solp_on
      implicit none
      logical :: i_exist
      integer :: eof, iu, ilim, ilat
      character(len=500) :: line

      inquire (file="phosphorus.bsn", exist=i_exist)
      if (i_exist) then
        open (newunit=iu, file="phosphorus.bsn", iostat=eof)
        read (iu, '(a)', iostat=eof) line
        read (iu, '(a)', iostat=eof) line
        ilim = 1
        ilat = 1
        read (iu, *, iostat=eof) cp_bm, cp_hs, cp_hp, ilim, ilat
        if (eof /= 0) then
          write (9001,*) "WARNING: phosphorus.bsn could not be parsed; using defaults"
          cp_bm = 80.
          cp_hs = 80.
          cp_hp = 80.
          ilim = 1
          ilat = 1
        end if
        close (iu)
        p_limit_decomp = (ilim == 1)
        lat_solp_on = (ilat == 1)
      end if
      cp_bm = max(1., cp_bm)
      cp_hs = max(1., cp_hs)
      cp_hp = max(1., cp_hp)
      write (9001,'(a,3f10.2,2l3)') " phosphorus parameters cp_bm cp_hs cp_hp p_limit lat_solp: ", &
                                  cp_bm, cp_hs, cp_hp, p_limit_decomp, lat_solp_on
      return
      end subroutine p_parm_read
