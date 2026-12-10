      subroutine proc_bsn

      use time_module
      use output_path_module
      
      use plant_opts_module, only : plant_opts_read
      use snow_opts_module, only : snow_opts_read
      use n_opts_module, only : n_opts_read
      use tile_opts_module, only : tile_opts_read
      use hydro_opts_module, only : hydro_opts_read
      implicit none
      
      external :: basin_print_codes_read, basin_prm_default, basin_read_cc, basin_read_objs, &
                  basin_read_prm, carbon_bsn_read, carbon_layers_read, &
                  co2_read, readcio_read, time_read, p_parm_read, carbon_init_read
      
      call readcio_read

!!!  open file to print all output files that are written
      call open_output_file(9000, "files_out.out")
      write (9000,*) "files_out.out - OUTPUT FILES WRITTEN"      
!!!  open diagnostics.out file to print problems with various files
     call open_output_file(9001, "diagnostics.out", 8000)  !!ext to 8000 recl per email 8/2/21 - Kai-Uwe
     write (9001,*) "DIAGNOSTICS.OUT FILE" 
!!!  open drainage areas output file
     call open_output_file(9004, "area_calc.out", 80000)
                
      call basin_read_cc
      call basin_read_objs
      call time_read
      
      !if (time%step > 0) then
        time%dtm = 1440. / time%step
      !end if
             
      call basin_read_prm
      call basin_prm_default
      call basin_print_codes_read
      call co2_read
      call carbon_bsn_read
      call carbon_layers_read
      call p_parm_read
      call carbon_init_read
      call plant_opts_read
      call snow_opts_read
      call n_opts_read
      call tile_opts_read
      call hydro_opts_read

      return
      
      end subroutine proc_bsn
