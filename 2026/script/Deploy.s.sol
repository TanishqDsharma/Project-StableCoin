// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "../src/Margin.sol";
import "forge-std/Script.sol";

contract Deploy is Script {
    function run() external {
        address actor = msg.sender;
        vm.startBroadcast(actor);
        DemoAsset gold = new DemoAsset();
        DemoAsset silver = new DemoAsset();
        Margin bank = new Margin(gold, silver);
        bank.update(gold, 2 ether);
        bank.update(silver, 1 ether);
        gold.faucet(actor, 100 ether);
        gold.approve(address(bank), 100 ether);
        bank.deposit(gold, 100 ether);
        vm.stopBroadcast();
    }
}

contract LocalDemo is Script {
    function run() external {
        address actor = msg.sender;
        vm.startBroadcast(actor);
        DemoAsset gold = new DemoAsset();
        DemoAsset silver = new DemoAsset();
        Margin bank = new Margin(gold, silver);
        bank.update(gold, 2 ether);
        bank.update(silver, 1 ether);
        gold.faucet(actor, 100 ether);
        gold.approve(address(bank), 100 ether);
        bank.deposit(gold, 100 ether);
        bank.borrow(gold, 100 ether);
        bank.repay(gold, 10 ether);
        vm.stopBroadcast();
    }
}
