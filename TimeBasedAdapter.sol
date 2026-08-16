// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReceiverTemplate} from "./ReceiverTemplate.sol";

/// @dev Minimal interface for the pre-existing TimeBased contract
///      (0xc8bF6fB292BaF1E3784c43953c577E927Db102C5 on Sepolia).
///      TimeBased does not implement IReceiver itself, so it cannot
///      receive CRE-signed reports directly.
interface ITimeBased {
    function count() external;
    function counter() external view returns (uint256);
}

/**
 * @title TimeBasedAdapter
 * @notice IReceiver-compliant adapter that lets a CRE workflow trigger
 *         `count()` on the real, already-deployed TimeBased contract via a
 *         DON-signed report through the KeystoneForwarder.
 *
 *         Write path once deployed:
 *         CRE DON -> KeystoneForwarder -> this.onReport() (ReceiverTemplate)
 *                  -> this._processReport() -> TimeBased.count()
 *
 * @dev Deploy with:
 *      - forwarder: the (Mock, for simulation --broadcast / production) KeystoneForwarder
 *        address for Sepolia — see NEXT_STEPS.md for the exact, verified address.
 *      - timeBasedAddress: 0xc8bF6fB292BaF1E3784c43953c577E927Db102C5
 */
contract TimeBasedAdapter is ReceiverTemplate {
    ITimeBased public immutable timeBased;

    event UpkeepForwarded(address indexed timeBased, uint256 counterBefore);

    constructor(address forwarder, address timeBasedAddress) ReceiverTemplate(forwarder) {
        timeBased = ITimeBased(timeBasedAddress);
    }

    /// @notice Called by CRE Forwarder via ReceiverTemplate after metadata validation
    /// @dev report payload is unused — any signed report triggers one count() call,
    ///      matching the simple "time-based upkeep" behavior originally requested.
    function _processReport(bytes calldata /* report */) internal override {
        emit UpkeepForwarded(address(timeBased), timeBased.counter());
        timeBased.count();
    }
}
