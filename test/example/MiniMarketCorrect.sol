// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

import {IMiniMarket} from "./MiniMarket.sol";

/// @notice A compact, self-contained mint-against-reservation market that conserves correctly — the reference the
/// kit's example runs against. It mirrors the real pattern: a deposit reserves `RATIO x` quota; a partial exit of
/// principal `h` from a key of principal `pp` with reservation `res` keeps `floor(res*(pp-h)/pp)`, moves the
/// penalty's share `floor(res*penalty/pp)` into a sidecar bucket, and releases the remainder from the global
/// ledger. The pool keeps collected penalties, so it always covers the principal still owed.
///
/// `held`, `reserved` and the per-position reservations move in lockstep by construction; the kit's invariants
/// are a genuine test of that arithmetic, not a tautology (see MiniMarketBuggy for a one-line break).
contract MiniMarketCorrect is IMiniMarket {
    uint256 public constant RATIO = 10; // quota reserved per unit principal
    uint256 public constant PENALTY_BPS = 300; // 3% early-exit penalty, kept in the pool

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
        return totalPrincipal + penaltyPool; // remaining principal plus penalties collected into the pool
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
        uint256 keep = (res * (pp - h)) / pp; // reservation that stays with the shrunk position
        uint256 penR = (res * penalty) / pp; // the penalty's share of the reservation → sidecar
        uint256 released = res - keep - penR; // returned to the global ledger

        positionRes[user][opt] = keep;
        positionPrincipal[user][opt] = pp - h;
        reserved -= released;
        held -= released;
        penaltyReserved += penR;

        totalPrincipal -= h; // principal reduced by the full exited amount
        penaltyPool += penalty; // penalty stays in the pool
        // net principal `h - penalty` is paid out (no token movement in this toy; pool accounting above reflects it)
    }
}
