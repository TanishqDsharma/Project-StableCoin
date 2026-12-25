// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
/// @notice Independent collateral books share one debt token. Two constructor-selected 18-decimal assets have independent prices. Borrowing and withdrawal require 150% backing. Liquidators burn debt for collateral plus a 5% bonus capped at the available collateral.
/// @notice Local demonstration asset. Anyone can mint, so never use it as live collateral.

contract DemoAsset is ERC20 {
    constructor() ERC20("Demo", "DEMO") {}
    /// @notice Create test balances in base units.

    function faucet(address to, uint256 n) external {
        _mint(to, n);
    }
}
/// @notice The creating engine is the only issuer and settlement authority.

contract Credit is ERC20 {
    address private immutable engine = msg.sender;

    constructor() ERC20("Credit", "CRD") {}
    /// @notice Issue principal or capitalized interest.

    function issue(address to, uint256 n) external {
        require(msg.sender == engine);
        _mint(to, n);
    }
    /// @notice Settle only the payer selected by the engine's repayment flow.

    function settle(address from, uint256 n) external {
        require(msg.sender == engine);
        _burn(from, n);
    }
}

contract Margin is Ownable {
    using SafeERC20 for IERC20;

    struct Book {
        uint256 locked;
        uint256 owed;
    }

    struct Feed {
        uint256 price;
        uint256 updated;
    }

    mapping(IERC20 => Feed) public feeds;
    mapping(IERC20 => mapping(address => Book)) public books;
    Credit public immutable credit = new Credit();
    uint256 public totalDebt;

    event Price(IERC20 indexed asset, uint256 price);
    event Liquidated(address indexed borrower, uint256 paid, uint256 seized);

    constructor(IERC20 a, IERC20 b) Ownable(msg.sender) {
        require(a != b);
        feeds[a].price = 1;
        feeds[b].price = 1;
    }
    /// @notice Publish an 18-decimal price for an approved asset.

    function update(IERC20 asset, uint256 price) external onlyOwner {
        require(feeds[asset].price > 0 && price > 0);
        feeds[asset] = Feed(price, block.timestamp);
        emit Price(asset, price);
    }

    function _price(IERC20 asset) internal view returns (uint256) {
        Feed memory f = feeds[asset];
        require(f.updated != 0 && block.timestamp <= f.updated + 1 hours);
        return f.price;
    }
    /// @notice Return maximum debt supported by the user's current collateral.

    function capacity(IERC20 asset, address user) public view returns (uint256) {
        return books[asset][user].locked * _price(asset) / 1.5 ether;
    }
    /// @notice Add collateral without consulting the feed.

    function deposit(IERC20 asset, uint256 n) external {
        require(feeds[asset].price > 0 && n > 0);
        asset.safeTransferFrom(msg.sender, address(this), n);
        books[asset][msg.sender].locked += n;
    }
    /// @notice Mint only up to capacity.

    function borrow(IERC20 asset, uint256 n) external {
        Book storage b = books[asset][msg.sender];
        b.owed += n;
        require(n > 0 && b.owed <= capacity(asset, msg.sender));
        totalDebt += n;
        credit.issue(msg.sender, n);
    }
    /// @notice Burn outstanding principal even during a feed outage.

    function repay(IERC20 asset, uint256 n) external {
        books[asset][msg.sender].owed -= n;
        totalDebt -= n;
        credit.settle(msg.sender, n);
    }
    /// @notice Release surplus collateral, bypassing the price check when debt is zero.

    function withdraw(IERC20 asset, uint256 n) external {
        Book storage b = books[asset][msg.sender];
        b.locked -= n;
        require(b.owed == 0 || b.owed <= capacity(asset, msg.sender));
        asset.safeTransfer(msg.sender, n);
    }
    /// @notice Burn caller credit against an unhealthy position and enforce a minimum payout.

    function liquidate(IERC20 asset, address user, uint256 n, uint256 minimum) external {
        Book storage b = books[asset][user];
        require(b.owed > capacity(asset, user));
        uint256 seized = n * 1.05 ether / _price(asset);
        if (seized > b.locked) seized = b.locked;
        require(seized >= minimum && seized > 0);
        b.owed -= n;
        totalDebt -= n;
        b.locked -= seized;
        credit.settle(msg.sender, n);
        asset.safeTransfer(msg.sender, seized);
        emit Liquidated(user, n, seized);
    }
}
