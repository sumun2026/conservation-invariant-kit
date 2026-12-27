// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

import {IReserveSystem} from "../src/IReserveSystem.sol";

/// @notice Generic random-sequence driver. Forge's invariant runner calls these three entry points in arbitrary
/// order with fuzzed arguments; each simply forwards to the adapter. Census counters let the test assert the
/// sequence actually exercised each path (a harness that never enters or never exits proves nothing).
contract ConservationHandler {
    IReserveSystem public immutable sys;

    uint256 public enters;
    uint256 public exits;
    uint256 public warps;

    constructor(IReserveSystem sys_) {
        sys = sys_;
    }

    function enter(uint256 actorSeed, uint256 optionSeed, uint256 amountSeed) external {
        sys.enter(actorSeed, optionSeed, amountSeed);
        enters++;
    }

    function exit(uint256 actorSeed, uint256 optionSeed, uint256 fractionSeed) external {
        sys.exit(actorSeed, optionSeed, fractionSeed);
        exits++;
    }

    function warp(uint256 secondsSeed) external {
        sys.warp(secondsSeed);
        warps++;
    }
}
