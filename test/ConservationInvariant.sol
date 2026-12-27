// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

import {Asserts} from "../src/Asserts.sol";
import {IReserveSystem} from "../src/IReserveSystem.sol";
import {ConservationHandler} from "./ConservationHandler.sol";

/// @title ConservationInvariant — the reusable base. Extend it, deploy your target, build an IReserveSystem
/// adapter, and call `_initConservation(adapter)` at the end of your `setUp`. The three invariants below then run
/// after every step of every fuzzed buy-in / exit / re-enter / warp sequence.
///
/// The three properties are what a reserved-inflation, double-count, reserved-leak or principal-loss bug breaks:
///
///   C1  held == reserved
///         The global quota ledger and the system's own reservation accumulator never diverge. If a buy-in
///         over-reserves or an exit releases a different amount on each side, this is the first to fail.
///
///   C2  sumPositionReserved + sidecarReserved == reserved
///         The reservation decomposes exactly into live positions plus the sidecar bucket — nothing created from
///         nothing, nothing lost. (On a partial exit the released penalty quota typically leaves the position and
///         lands in the sidecar; this equation is what keeps that honest.)
///
///   C3  poolBalance >= principalOwed
///         The pool always holds at least the principal it still owes: no one can exit with more principal than
///         they put in, and no principal is ever stranded. This is the direct "theft or permanent-lock of
///         principal" guard in balance terms.
///
/// There is no forge-std here. Forge discovers the fuzz target through the public `targetContracts()` function and
/// discovers the invariants by their `invariant_` prefix.
abstract contract ConservationInvariant is Asserts {
    IReserveSystem internal _sys;
    ConservationHandler internal _handler;

    /// Call at the end of the subclass's setUp, once the target is deployed and seeded.
    function _initConservation(IReserveSystem sys_) internal {
        _sys = sys_;
        _handler = new ConservationHandler(sys_);
        // Fail fast if the invariants are trivially true on an untouched system (a sign the adapter is mis-wired).
        _assertConservation("baseline");
    }

    /// Forge reads this to decide which contract to drive (project has no forge-std StdInvariant).
    function targetContracts() public view returns (address[] memory t) {
        t = new address[](1);
        t[0] = address(_handler);
    }

    function _assertConservation(string memory tag) internal view {
        uint256 reserved = _sys.reserved();
        assertEq(_sys.held(), reserved, string.concat(tag, ": C1 held == reserved"));
        assertEq(
            _sys.sumPositionReserved() + _sys.sidecarReserved(),
            reserved,
            string.concat(tag, ": C2 sum(positions) + sidecar == reserved")
        );
        assertGe(_sys.poolBalance(), _sys.principalOwed(), string.concat(tag, ": C3 pool >= principal owed"));
    }

    function invariant_conservation() public view {
        _assertConservation("inv");
    }
}
