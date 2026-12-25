# Local walkthrough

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

## Interface notes

@notice Independent collateral books share one debt token. Two constructor-selected 18-decimal assets have independent prices. Borrowing and withdrawal require 150% backing. Liquidators burn debt for collateral plus a 5% bonus capped at the available collateral.
@notice Local demonstration asset. Anyone can mint, so never use it as live collateral.
contract DemoAsset is ERC20 {
@notice Create test balances in base units.

- function faucet(address to, uint256 n) external {
@notice The creating engine is the only issuer and settlement authority.
contract Credit is ERC20 {
@notice Issue principal or capitalized interest.

- function issue(address to, uint256 n) external {
@notice Settle only the payer selected by the engine's repayment flow.

- function settle(address from, uint256 n) external {
contract Margin is Ownable {
@notice Publish an 18-decimal price for an approved asset.

- function update(IERC20 asset, uint256 price) external onlyOwner {

- function _price(IERC20 asset) internal view returns (uint256) {
@notice Return maximum debt supported by the user's current collateral.

- function capacity(IERC20 asset, address user) public view returns (uint256) {
@notice Add collateral without consulting the feed.

- function deposit(IERC20 asset, uint256 n) external {
@notice Mint only up to capacity.

- function borrow(IERC20 asset, uint256 n) external {
@notice Burn outstanding principal even during a feed outage.

- function repay(IERC20 asset, uint256 n) external {
@notice Release surplus collateral, bypassing the price check when debt is zero.

- function withdraw(IERC20 asset, uint256 n) external {
@notice Burn caller credit against an unhealthy position and enforce a minimum payout.

- function liquidate(IERC20 asset, address user, uint256 n, uint256 minimum) external {

## Reproduce measurements

Run forge snapshot to refresh .gas-snapshot. Compare numbers only with the same compiler, optimizer and test inputs. Use forge test -vvvv for per-call event and balance traces.
