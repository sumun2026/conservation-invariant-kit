// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

/// @title IReserveSystem — the one adapter an auditor writes to aim this kit at a protocol.
/// @notice A "mint-against-reservation" system is any protocol that reserves a global quota (mintable supply,
/// credit line, backing) proportional to principal that users deposit, releases part of it as positions shrink,
/// and holds the real principal in a pool. $UNRIG-style 10x mint reservations, over-collateralized credit lines,
/// and backing-ratio vaults all fit. This adapter exposes the five numbers whose relationships must hold at every
/// instant, plus three fuzzable actions. Implement it over your target (handle pranks, sizing and try/catch inside
/// the action methods) and hand an instance to ConservationInvariant. See test/example for a reference adapter.
interface IReserveSystem {
    // ───────────────────────── probes (read-only accounting getters) ─────────────────────────

    /// Total quota the global ledger records as held/minted-against by the system right now.
    function held() external view returns (uint256);

    /// The system's own `reserved` accumulator (what it believes is reserved across all positions).
    function reserved() external view returns (uint256);

    /// Sum of every live position's own reservation. With `sidecarReserved`, this must reconstruct `reserved`.
    function sumPositionReserved() external view returns (uint256);

    /// Reservation held at the system level but not attributed to any live position (e.g. a penalty bucket that
    /// a partial exit moves reservation into). Return 0 if the design has no such bucket.
    function sidecarReserved() external view returns (uint256);

    /// The real principal the pool actually holds (token balance, or internal accounting of it).
    function poolBalance() external view returns (uint256);

    /// The principal the system still owes back to depositors. `poolBalance` must never fall below this.
    function principalOwed() external view returns (uint256);

    // ───────────────────────── drivers (fuzzed actions; revert-tolerant) ─────────────────────────
    // The handler forwards raw fuzz seeds; the adapter maps them to a valid actor/option/amount and performs the
    // action (pranking as the chosen actor). An action that cannot apply should simply return without reverting.

    /// A deposit / buy-in / draw: reserve quota against fresh principal.
    function enter(uint256 actorSeed, uint256 optionSeed, uint256 amountSeed) external;

    /// A partial or full exit / repay / withdraw: shrink a position and release its share of the reservation.
    function exit(uint256 actorSeed, uint256 optionSeed, uint256 fractionSeed) external;

    /// Advance time, staying inside any trading/accrual window the target enforces.
    function warp(uint256 secondsSeed) external;
}
