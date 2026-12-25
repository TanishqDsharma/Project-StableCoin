# Collateral accounting

Each account keeps separate books for each approved asset. A healthy book satisfies locked * price >= owed * 1.5e18. Prices have an hour of validity. Deposit and repayment remain available during a feed outage. A debt-free book can withdraw without refreshing the feed.

Liquidation burns caller credit and releases up to floor(repaid * 1.05e18 / price) units. A minimum payout protects the caller from rounding. A severe price drop can exhaust collateral before retiring all liabilities. The example has no insurance fund.

## Local walkthrough

Deploy.run initializes the contracts. LocalDemo.run also performs the interactions below. The broadcast sender owns the initial balances and roles. Amounts use base units unless scaled by ether.

~~~solidity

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

~~~

## Contract reference

### `faucet`

Create test balances in base units.

~~~solidity
function faucet(address to, uint256 n) external
~~~

### `issue`

Issue principal or capitalized interest.

~~~solidity
function issue(address to, uint256 n) external
~~~

### `settle`

Settle only the payer selected by the engine's repayment flow.

~~~solidity
function settle(address from, uint256 n) external
~~~

### `update`

Publish an 18-decimal price for an approved asset.

~~~solidity
function update(IERC20 asset, uint256 price) external onlyOwner
~~~

### `capacity`

Return maximum debt supported by the user's current collateral.

~~~solidity
function capacity(IERC20 asset, address user) public view returns (uint256)
~~~

### `deposit`

Add collateral without consulting the feed.

~~~solidity
function deposit(IERC20 asset, uint256 n) external
~~~

### `borrow`

Mint only up to capacity.

~~~solidity
function borrow(IERC20 asset, uint256 n) external
~~~

### `repay`

Burn outstanding principal even during a feed outage.

~~~solidity
function repay(IERC20 asset, uint256 n) external
~~~

### `withdraw`

Release surplus collateral, bypassing the price check when debt is zero.

~~~solidity
function withdraw(IERC20 asset, uint256 n) external
~~~

### `liquidate`

Burn caller credit against an unhealthy position and enforce a minimum payout.

~~~solidity
function liquidate(IERC20 asset, address user, uint256 n, uint256 minimum) external
~~~

## Reproduce verification

Use `forge test --match-contract Boundaries -vvvv` for edge cases and `forge test --match-contract Suite` for the complete workflow, fuzz cases and invariants. Run `forge coverage` and inspect the row for `src/Margin.sol`. The combined total also includes dependency code. A passing invariant only checks the property written in the test over the generated calls.

Local verification used Forge 1.3.5 and Solidity 0.8.30 with the Cancun EVM and 200 optimizer runs. The configuration targets Solidity 0.8.39. Regenerate gas measurements with `forge snapshot` when changing the compiler.

## Continuous integration configuration

The following workflow is provided for review. It is inactive until installed at `.github/workflows/portfolio.yml` in the repository root.

~~~yaml
name: Portfolio checks
on: [push, pull_request]
permissions:
  contents: read
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          submodules: false
      - uses: foundry-rs/foundry-toolchain@v1
        with:
          version: v1.11.0
      - run: |
          if [ -d 2026 ]; then cd 2026; fi
          make deps check demo
          forge test --gas-report
          forge coverage
~~~
