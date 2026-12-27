// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

import {Vm, VM_ADDRESS} from "../../src/Vm.sol";
import {IReserveSystem} from "../../src/IReserveSystem.sol";
import {IMiniMarket} from "./MiniMarket.sol";

/// @notice Reference adapter: wraps any IMiniMarket as an IReserveSystem the kit can drive. This is the ~60 lines
/// you rewrite for a real target — map fuzz seeds to a valid actor/option/amount, perform the action pranked as
/// the actor, and swallow reverts so the sequence continues. The probe getters are straight pass-throughs plus the
/// per-position sum over the (fixed) actor x option grid.
contract MiniMarketAdapter is IReserveSystem {
    Vm internal constant vm = Vm(VM_ADDRESS);

    IMiniMarket internal immutable market;
    address[4] internal actors;
    uint8 internal immutable n;
    uint40 internal immutable windowEnd;

    constructor(IMiniMarket market_, address[4] memory actors_, uint40 windowEnd_) {
        market = market_;
        actors = actors_;
        n = market_.nOptions();
        windowEnd = windowEnd_;
    }

    function _b(uint256 x, uint256 lo, uint256 hi) internal pure returns (uint256) {
        if (hi <= lo) return lo;
        return lo + (x % (hi - lo + 1));
    }

    // ───────── drivers ─────────

    function enter(uint256 actorSeed, uint256 optionSeed, uint256 amountSeed) external {
        address u = actors[actorSeed % 4];
        uint8 opt = uint8(optionSeed % n);
        uint256 amount = _b(amountSeed, 1e18, 50_000e18);
        vm.prank(u);
        try market.enter(u, opt, amount) {} catch {}
    }

    function exit(uint256 actorSeed, uint256 optionSeed, uint256 fractionSeed) external {
        address u = actors[actorSeed % 4];
        uint8 opt = uint8(optionSeed % n);
        uint256 pp = market.positionPrincipal(u, opt);
        if (pp == 0) return;
        uint256 h = _b(fractionSeed, 1, pp);
        vm.prank(u);
        try market.exit(u, opt, h) {} catch {}
    }

    function warp(uint256 secondsSeed) external {
        uint256 t = block.timestamp + _b(secondsSeed, 1, 2 days);
        if (t >= windowEnd) t = uint256(windowEnd) - 1;
        vm.warp(t);
    }

    // ───────── probes ─────────

    function held() external view returns (uint256) {
        return market.held();
    }

    function reserved() external view returns (uint256) {
        return market.reserved();
    }

    function sidecarReserved() external view returns (uint256) {
        return market.penaltyReserved();
    }

    function sumPositionReserved() external view returns (uint256 s) {
        for (uint256 k = 0; k < 4; ++k) {
            for (uint8 opt = 0; opt < n; ++opt) {
                s += market.positionRes(actors[k], opt);
            }
        }
    }

    function poolBalance() external view returns (uint256) {
        return market.poolBalance();
    }

    function principalOwed() external view returns (uint256) {
        return market.principalOwed();
    }
}
