// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

import {Vm, VM_ADDRESS} from "../src/Vm.sol";
import {ConservationInvariant} from "../test/ConservationInvariant.sol";
import {MiniMarketBuggy} from "./MiniMarketBuggy.sol";
import {MiniMarketAdapter} from "../test/example/MiniMarketAdapter.sol";

/// @notice Negative control. Identical setup to the example, but the target has the one-line exit bug. Expected
/// result: FAIL on C2, with a counterexample sequence that includes an exit. This file lives under `demo/`, which
/// `foundry.toml` excludes from the default `test` path, so a normal `forge test` stays green. Run it explicitly:
///
///     forge test --match-path 'demo/BuggyDemo.t.sol'
///
/// and you should see the kit shrink to a minimal enter→exit sequence and report
/// "inv: C2 sum(positions) + sidecar == reserved: <a> != <b>".
contract BuggyDemoConservationTest is ConservationInvariant {
    Vm internal constant vm = Vm(VM_ADDRESS);

    function setUp() public {
        vm.warp(1_700_000_000);
        MiniMarketBuggy market = new MiniMarketBuggy(4);
        MiniMarketAdapter adapter = new MiniMarketAdapter(
            market, [address(0xA11CE), address(0xB0B), address(0xCA401), address(0xDA7E)], uint40(block.timestamp + 30 days)
        );
        // Note: _initConservation runs a baseline check (passes: the bug only bites after an exit), then the
        // fuzzed sequence trips C2.
        _initConservation(adapter);
    }
}
