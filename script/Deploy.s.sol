// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console2} from "forge-std/Script.sol";
import {DVToken} from "../src/DVToken.sol";

contract Deploy is Script {
    function run() external returns (DVToken token) {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);
        token = new DVToken();
        vm.stopBroadcast();

        console2.log("DVToken deployed at:", address(token));
    }
}
