      module sfo_module
!!    jrc20261207a: surface organic layer state (one pool per HRU), see carbon_module sfo_on.
!!    Not part of soil1 -> not counted in soil C outputs (seq / total-C operators). Allocated on first use.
      use organic_mineral_mass_module, only : organic_mass, soil1
      implicit none
      type (organic_mass), dimension(:), allocatable :: sfo
      real, dimension(:), allocatable :: sfo_resp_c    !! kg C/ha respired from sfo, cumulative (diagnostic)
      contains
      subroutine sfo_alloc (n)
        integer, intent (in) :: n
        if (.not. allocated(sfo)) then
          allocate (sfo(n)); allocate (sfo_resp_c(n), source = 0.)
        end if
      end subroutine sfo_alloc
      subroutine sfo_to_hs (j, l, mv)
!!      move organic matter mv from the surface organic layer into layer l slow humus at the layer's slow-humus C:N and
!!      C:P at most (N / P above them released to layer nitrate / labile P); N- or P-poor material enters as it is
        integer, intent (in) :: j, l
        type (organic_mass), intent (inout) :: mv
        real :: rn, rp, nneed, pneed
        if (mv%c <= 1.e-12) return
        rn = 0.1; rp = 0.0125
        if (soil1(j)%hs(l)%c > 1.e-6) then
          rn = soil1(j)%hs(l)%n / soil1(j)%hs(l)%c; rp = soil1(j)%hs(l)%p / soil1(j)%hs(l)%c
        end if
        nneed = Min(rn * mv%c, mv%n)          !! N-poor material enters with its own N (hs C:N rises a little);
        soil1(j)%mn(l)%no3 = soil1(j)%mn(l)%no3 + (mv%n - nneed)   !! N above the hs ratio is released
        pneed = Min(rp * mv%c, mv%p)
        soil1(j)%mp(l)%lab = soil1(j)%mp(l)%lab + (mv%p - pneed)
        soil1(j)%hs(l)%c = soil1(j)%hs(l)%c + mv%c
        soil1(j)%hs(l)%m = soil1(j)%hs(l)%m + mv%m
        soil1(j)%hs(l)%n = soil1(j)%hs(l)%n + nneed
        soil1(j)%hs(l)%p = soil1(j)%hs(l)%p + pneed
        mv%n = nneed; mv%p = pneed            !! return what actually moved (C may be reduced)
      end subroutine sfo_to_hs
      end module sfo_module
