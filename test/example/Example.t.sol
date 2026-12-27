// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

import {Vm, VM_ADDRESS} from "../../src/Vm.sol";
import {ConservationInvariant} from "../ConservationInvariant.sol";
import {MiniMarketCorrect} from "./MiniMarketCorrect.sol";
import {MiniMarketAdapter} from "./MiniMarketAdapter.sol";

/// @notice Worked example: deploy a correct mint-against-reservation market, wrap it in the reference adapter, and
/// let the kit fuzz arbitrary buy-in / partial-exit / re-enter / warp sequences. Expected result: PASS — the
/// invariants hold after every step. This is the template to copy for a real target: swap MiniMarketCorrect +
/// MiniMarketAdapter for your protocol + your adapter, keep everything below.
contract ExampleConservationTest is ConservationInvariant {
    Vm internal constant vm = Vm(VM_ADDRESS);

    address constant A = address(0xA11CE);
    address constant B = address(0xB0B);
    address constant C = address(0xCA401);
    address constant D = address(0xDA7E);

    function setUp() public {
        vm.warp(1_700_000_000);
        MiniMarketCorrect market = new MiniMarketCorrect(4);
        MiniMarketAdapter adapter = new MiniMarketAdapter(market, [A, B, C, D], uint40(block.timestamp + 30 days));
        _initConservation(adapter);
    }
}
