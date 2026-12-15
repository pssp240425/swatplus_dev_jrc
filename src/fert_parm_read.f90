      subroutine fert_parm_read
      
      use input_file_module
      use maximum_data_module
      use fertilizer_data_module
      
      implicit none
   
      integer :: it = 0               !none       |counter
      character (len=80) :: titldum = ""!           |title of file
      character (len=80) :: header = "" !           |header of file
      integer :: eof = 0              !           |end of file
      integer :: imax = 0             !none       |determine max number for array (imax) and total number in file
      integer :: mfrt = 0             !           |
      logical :: i_exist              !none       |check to determine if file exists
      
      
      eof = 0
      imax = 0
      mfrt = 0
      
      inquire (file=in_parmdb%fert_frt, exist=i_exist)
      if (.not. i_exist .or. in_parmdb%fert_frt == "null") then
         allocate (fertdb(0:0))
      else
      do  
        open (107,file=in_parmdb%fert_frt)
        read (107,*,iostat=eof) titldum
        if (eof < 0) exit
        read (107,*,iostat=eof) header
        if (eof < 0) exit
           do while (eof == 0) 
             read (107,*,iostat=eof) titldum
             if (eof < 0) exit
             imax = imax + 1
           end do
           
        allocate (fertdb(0:imax))
        
        rewind (107)
        read (107,*,iostat=eof) titldum
        if (eof < 0) exit
        read (107,*,iostat=eof) header
        if (eof < 0) exit
        
        do it = 1, imax
          read (107,*,iostat=eof) fertdb(it)
          if (eof < 0) exit
          !! jrc20261215a: fertilizer.frt has no carbon fraction. The fractions cannot tell a manure
          !! from an organic or slow-release fertilizer (the rest of the mass may be water, ash, K, S,
          !! a carrier ...), so every entry with organic N or P is noted.
          if (fertdb(it)%forgn > 0. .or. fertdb(it)%forgp > 0.) then
            write (9001,*) "NOTE: fertilizer.frt entry ", trim(fertdb(it)%fertnm), " has organic N/P",       &
              " (forgn =", fertdb(it)%forgn, ", forgp =", fertdb(it)%forgp, "). Applied with fert, its",     &
              " organic N and P are added without carbon. A manure should be listed in manure_om.frt",      &
              " (with fcbn) and applied with manu."
          end if
        end do
       exit
      enddo
      endif
      
      db_mx%fertparm  = imax 
      
      close (107)
      return
      end subroutine fert_parm_read