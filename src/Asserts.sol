// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

/// @notice Tiny assertion helpers that revert with a readable message (value mismatch included). An invariant
/// function that reverts is reported by Forge as a failed invariant, with this message and the counterexample
/// sequence. Vendored so the kit needs no forge-std.
abstract contract Asserts {
    function assertEq(uint256 a, uint256 b, string memory tag) internal pure {
        if (a != b) revert(string.concat(tag, ": ", _u(a), " != ", _u(b)));
    }

    function assertGe(uint256 a, uint256 b, string memory tag) internal pure {
        if (a < b) revert(string.concat(tag, ": ", _u(a), " < ", _u(b)));
    }

    function assertTrue(bool ok, string memory tag) internal pure {
        if (!ok) revert(tag);
    }

    function _u(uint256 v) private pure returns (string memory) {
        if (v == 0) return "0";
        uint256 n = v;
        uint256 len;
        while (n != 0) {
            len++;
            n /= 10;
        }
        bytes memory b = new bytes(len);
        while (v != 0) {
            b[--len] = bytes1(uint8(48 + v % 10));
            v /= 10;
        }
        return string(b);
    }
}
