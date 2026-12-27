// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

// The minimal slice of the Forge cheatcode interface this kit uses. Vendored so the kit has no dependency on
// forge-std: `forge test` works on a bare checkout. The address is the standard Forge cheatcode address.
address constant VM_ADDRESS = 0x7109709ECfa91a80626fF3989D68f67F5b1DD12D;

interface Vm {
    function warp(uint256 newTimestamp) external;
    function prank(address msgSender) external;
    function startPrank(address msgSender) external;
    function stopPrank() external;
    function deal(address who, uint256 newBalance) external;
    function getNonce(address account) external view returns (uint64);
}
