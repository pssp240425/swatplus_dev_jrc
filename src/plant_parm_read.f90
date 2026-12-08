      subroutine plant_parm_read
      
      use input_file_module
      use maximum_data_module
      use plant_data_module
      use basin_module
      
      implicit none 
      
      external :: search
      integer :: ic = 0                   !none       |plant counter
      character (len=80) :: titldum = ""  !           |title of file
      character (len=80) :: header = ""   !           |header of file
      integer :: eof = 0              !           |end of file
      integer :: imax = 0             !none       |determine max number for array (imax) and total number in file
      integer :: mpl = 0              !           | 
      logical :: i_exist              !none       |check to determine if file exists
      character (len=2000) :: hdrline = ""  !        |jrc-peren: full header line
      character (len=2000) :: line = ""     !        |jrc-peren: full record line
      logical :: has_rttov = .false.        !        |jrc-peren: header has an rt_tov column
      integer :: nhdr = 0                   !        |jrc-peren: number of header tokens
      
      
      eof = 0
      imax = 0
      mpl = 0

      inquire (file=in_parmdb%plants_plt, exist=i_exist)
      if (.not. i_exist .or. in_parmdb%plants_plt == " null") then
        allocate (pldb(0:0))
        allocate (plcp(0:0))
        allocate (pl_class(0:0))
        if (bsn_cc%cswat == 2) allocate (res_part_fracs(0:0))
      else
      do
        open (104,file=in_parmdb%plants_plt)
        read (104,*,iostat=eof) titldum
        if (eof < 0) exit
        read (104,*,iostat=eof) header
        if (eof < 0) exit
          do while (eof == 0)
            read (104,*,iostat=eof) titldum
            if (eof < 0) exit
            imax = imax + 1
          end do
        allocate (pldb(0:imax))
        allocate (plcp(0:imax))
        allocate (pl_class(0:imax))
        if (bsn_cc%cswat == 2) allocate (res_part_fracs(0:imax))
        
        rewind (104)
        read (104,*,iostat=eof) titldum
        if (eof < 0) exit
        !! jrc-peren: read the whole header to detect the optional rt_tov column
        read (104,'(a)',iostat=eof) hdrline
        if (eof < 0) exit
        nhdr = ntok (hdrline)
        has_rttov = (index(' '//trim(hdrline)//' ', ' rt_tov ') > 0)
        write (9001,*) "plants.plt rt_tov column (jrc-peren): ", has_rttov
        
        do ic = 1, imax
          read (104,'(a)',iostat=eof) line
          if (eof < 0) exit
          !! jrc-peren: files without rt_tov get -1 (plant.bsn settings) inserted before the description
          if (.not. has_rttov) call insert_rttov (line, nhdr)
          if (bsn_cc%nam1 == 0) then
            read (line,*,iostat=eof) pldb(ic)
          else
            read (line,*,iostat=eof) pldb(ic), pl_class(ic)
          end if
          if (eof > 0) write (9001,*) "WARNING: plants.plt record could not be read: ", trim(line(1:60))
          eof = 0
          pldb(ic)%mat_yrs = Max (1, pldb(ic)%mat_yrs)
          if (bsn_cc%cswat == 2) then
            res_part_fracs(ic)%lig_frac_abg = pldb(ic)%input_lignin_fracs%lig_frac_abg
            res_part_fracs(ic)%lig_frac_blg = pldb(ic)%input_lignin_fracs%lig_frac_blg
            res_part_fracs(ic)%str_frac_abg = res_part_fracs(ic)%lig_frac_abg / .80 
            res_part_fracs(ic)%str_frac_blg = res_part_fracs(ic)%lig_frac_blg / .80 
            res_part_fracs(ic)%meta_frac_abg = 1.0 - res_part_fracs(ic)%str_frac_abg  
            res_part_fracs(ic)%meta_frac_blg = 1.0 - res_part_fracs(ic)%str_frac_blg 
          endif
              
        end do
        
        exit
      enddo
      endif

      db_mx%plantparm = imax
      
      close (104)
      return

      contains

      !! jrc-peren: number of blank/tab separated tokens
      integer function ntok (str)
        character (len=*), intent (in) :: str
        integer :: i
        logical :: inw
        ntok = 0
        inw = .false.
        do i = 1, len_trim(str)
          if (str(i:i) == ' ' .or. str(i:i) == char(9)) then
            inw = .false.
          else if (.not. inw) then
            ntok = ntok + 1
            inw = .true.
          end if
        end do
      end function ntok

      !! jrc-peren: old layout (no rt_tov). A record with nh tokens ends with the description:
      !! insert " -1" before it. A record with nh-1 tokens (no description) gets " -1" appended.
      subroutine insert_rttov (str, nh)
        character (len=*), intent (inout) :: str
        integer, intent (in) :: nh
        integer :: i, nt, k
        nt = ntok (str)
        if (nt == nh) then
          i = len_trim(str)
          do while (i > 1 .and. str(i:i) /= ' ' .and. str(i:i) /= char(9))
            i = i - 1
          end do
          k = len_trim(str)
          str = str(1:i) // ' -1 ' // str(i+1:k)
        else if (nt == nh - 1) then
          str = trim(str) // ' -1'
        end if
      end subroutine insert_rttov

      end subroutine plant_parm_read
