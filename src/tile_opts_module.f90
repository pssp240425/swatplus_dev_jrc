      module tile_opts_module
!!    optional tile-drainage switches, read from tile.bsn (see tile_opts_read)
      implicit none
      !! tile flow (original tile equation, codes.bsn tiledrain = 0 only)
      !!  0 (default) = upstream swr_origtile: the shallow water table is estimated from the
      !!      whole-profile water content (sw - sumfc), tile flow starts only when that
      !!      profile-average water table rises above the tile, and the drained water is then
      !!      removed from the layers top-down.
      !!  1 = layered: tile flow = water above field capacity in the layers above the tile
      !!      depth (layer holding the tile counted pro rata), times (1 - exp(-24 / t_fc)),
      !!      capped at drain_co (tiledrain.str); it is removed from those layers in
      !!      proportion to their excess. Water below the tile depth does not drain to the tile.
      integer :: tile_layered = 0

      contains

      subroutine tile_opts_read
!!    tile.bsn layout (free format):
!!      line 1: title
!!      line 2: header   tile_layered
!!      line 3: values   0|1
!!    absent file -> defaults
        logical :: i_exist
        integer :: iu, eof, il
        character(len=500) :: line
        inquire (file="tile.bsn", exist=i_exist)
        if (i_exist) then
          open (newunit=iu, file="tile.bsn", iostat=eof)
          read (iu, '(a)', iostat=eof) line
          read (iu, '(a)', iostat=eof) line
          read (iu, '(a)', iostat=eof) line
          il = 0
          if (eof == 0) read (line, *, iostat=eof) il
          if (eof /= 0 .or. il < 0 .or. il > 1) then
            write (9001,*) "WARNING: tile.bsn could not be parsed; using tile_layered 0"
            il = 0
          end if
          tile_layered = il
          close (iu)
        end if
        write (9001,'(a,i2,a)') " tile options tile_layered: ", tile_layered,                  &
             " (0 = profile water table, 1 = layers above tile depth)"
      end subroutine tile_opts_read

      end module tile_opts_module
