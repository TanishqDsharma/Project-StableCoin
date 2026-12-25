// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "../src/Margin.sol";
import "forge-std/Test.sol";

contract Suite is Test {
    address actor = address(0xA11CE);
    DemoAsset gold;
    DemoAsset silver;
    Margin bank;

    function setUp() public {
        vm.deal(actor, 100 ether);
        vm.startPrank(actor);
        gold = new DemoAsset();
        silver = new DemoAsset();
        bank = new Margin(gold, silver);
        bank.update(gold, 2 ether);
        bank.update(silver, 1 ether);
        gold.faucet(actor, 100 ether);
        gold.approve(address(bank), 100 ether);
        bank.deposit(gold, 100 ether);
        vm.stopPrank();
    }

    function testWorkflow() public {
        vm.startPrank(actor);
        bank.borrow(gold, 100 ether);
        bank.repay(gold, 10 ether);
        vm.expectRevert();
        bank.withdraw(gold, 50 ether);
        bank.update(gold, 1 ether);
        bank.liquidate(gold, actor, 90 ether, 94 ether);
        assertEq(bank.totalDebt(), 0);
        vm.warp(block.timestamp + 2 hours);
        vm.expectRevert();
        bank.borrow(gold, 1);
        vm.stopPrank();
    }

    function testFuzzRepay(uint64 n) public {
        vm.startPrank(actor);
        uint256 amount = uint256(n) + 1;
        bank.borrow(gold, amount);
        bank.repay(gold, amount);
        assertEq(bank.totalDebt(), 0);
    }

    function invariantAccounting() public view {
        assertTrue(bank.totalDebt() == bank.credit().totalSupply());
    }
}
