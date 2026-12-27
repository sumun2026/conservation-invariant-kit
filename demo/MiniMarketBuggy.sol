// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

import {IMiniMarket} from "../test/example/MiniMarket.sol";

/// @notice MiniMarketCorrect with ONE line changed, to prove the kit catches a real accounting break. On exit the
/// released amount omits the penalty share `penR`:
///
///     uint256 released = res - keep;        // BUG: should be `res - keep - penR`
///
/// So the global ledger (`held`/`reserved`) drops by `res - keep`, but the position drops by `res - keep` AND the
/// sidecar still gains `penR`. The reservation now double-counts `penR`: `sum(positions) + sidecar` exceeds
/// `reserved` by exactly the penalty share. C1 still holds (held tracks reserved); C2 fails. This is the class of
/// bug — "an exit released the wrong amount" — the kit exists to surface.
contract MiniMarketBuggy is IMiniMarket {
    uint256 public constant RATIO = 10;
    uint256 public constant PENALTY_BPS = 300;

    uint8 internal immutable _n;

    uint256 public held;
    uint256 public reserved;
    uint256 public penaltyReserved;
    uint256 public totalPrincipal;
    uint256 public penaltyPool;

    mapping(address => mapping(uint8 => uint256)) public positionRes;
    mapping(address => mapping(uint8 => uint256)) public positionPrincipal;

    constructor(uint8 nOpt) {
        _n = nOpt;
    }

    function nOptions() external view returns (uint8) {
        return _n;
    }

    function poolBalance() external view returns (uint256) {
        return totalPrincipal + penaltyPool;
    }

    function principalOwed() external view returns (uint256) {
        return totalPrincipal;
    }

    function enter(address user, uint8 opt, uint256 amount) external {
        require(opt < _n && amount > 0, "bad enter");
        uint256 res = amount * RATIO;
        held += res;
        reserved += res;
        positionRes[user][opt] += res;
        positionPrincipal[user][opt] += amount;
        totalPrincipal += amount;
    }

    function exit(address user, uint8 opt, uint256 h) external {
        uint256 pp = positionPrincipal[user][opt];
        require(opt < _n && h > 0 && h <= pp, "bad exit");
        uint256 res = positionRes[user][opt];

        uint256 penalty = (h * PENALTY_BPS) / 10_000;
        uint256 keep = (res * (pp - h)) / pp;
        uint256 penR = (res * penalty) / pp;
        uint256 released = res - keep; // ← BUG: drops the `- penR` term

        positionRes[user][opt] = keep;
        positionPrincipal[user][opt] = pp - h;
        reserved -= released;
        held -= released;
        penaltyReserved += penR;

        totalPrincipal -= h;
        penaltyPool += penalty;
    }
}
