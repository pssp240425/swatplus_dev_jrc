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
          !! jrc20261215b: org_n means urea-type (amide) N, so two checks are reliable. Mass that is not
          !! N or P can be K, S, a carrier or water, so the fraction sum cannot show missing carbon.
          if (fertdb(it)%forgn > 0.466) then
            write (9001,*) "WARNING: fertilizer.frt entry ", trim(fertdb(it)%fertnm), " has org_n =",        &
              fertdb(it)%forgn, ", more than urea's 0.466, so it cannot be urea-type N. A manure or",        &
              " other organic material should be listed in manure_om.frt (with fcbn) and applied with manu."
          end if
          if (fertdb(it)%forgp > 0.) then
            write (9001,*) "WARNING: fertilizer.frt entry ", trim(fertdb(it)%fertnm), " has org_p =",        &
              fertdb(it)%forgp, ". Mineral fertilizers carry no organic P; a manure or organic fertilizer",  &
              " (fish, seed or meat-and-bone meal, biosolids) should be listed in manure_om.frt (with",      &
              " fcbn) and applied with manu."
          end if
        end do
       exit
      enddo
      endif
      
      db_mx%fertparm  = imax 
      
      close (107)
      return
      end subroutine fert_parm_read