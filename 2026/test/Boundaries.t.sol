// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "../src/Margin.sol";
import "forge-std/Test.sol";

contract Boundaries is Test {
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

    function testLimits() public {
        vm.startPrank(actor);
        vm.expectRevert();
        bank.update(gold, 0);
        vm.expectRevert();
        bank.deposit(gold, 0);
        vm.expectRevert();
        bank.borrow(gold, 200 ether);
        bank.borrow(gold, 100 ether);
        vm.expectRevert();
        bank.liquidate(gold, actor, 100 ether, 0);
        bank.update(gold, 0.5 ether);
        vm.expectRevert();
        bank.liquidate(gold, actor, 100 ether, 101 ether);
        bank.liquidate(gold, actor, 100 ether, 100 ether);
        assertEq(gold.balanceOf(actor), 100 ether);
        gold.approve(address(bank), 1);
        bank.deposit(gold, 1);
        bank.withdraw(gold, 1);
        vm.stopPrank();
        Credit c = bank.credit();
        vm.expectRevert();
        c.issue(actor, 1);
        vm.expectRevert();
        c.settle(actor, 1);
    }
}
