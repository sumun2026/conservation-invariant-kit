// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0;

/// @notice The small surface a mint-against-reservation target exposes to the reference adapter. A real adapter
/// would call your actual protocol instead; this interface just lets the example and the demo share one adapter.
interface IMiniMarket {
    function enter(address user, uint8 opt, uint256 amount) external;
    function exit(address user, uint8 opt, uint256 principalOut) external;

    function nOptions() external view returns (uint8);
    function held() external view returns (uint256);
    function reserved() external view returns (uint256);
    function penaltyReserved() external view returns (uint256);
    function positionRes(address user, uint8 opt) external view returns (uint256);
    function positionPrincipal(address user, uint8 opt) external view returns (uint256);
    function poolBalance() external view returns (uint256);
    function principalOwed() external view returns (uint256);
}
