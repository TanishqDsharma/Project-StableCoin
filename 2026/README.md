# Margin

Independent collateral books share one debt token. Two constructor-selected 18-decimal assets have independent prices. Borrowing and withdrawal require 150% backing. Liquidators burn debt for collateral plus a 5% bonus capped at the available collateral.

**Unaudited educational build. Use a disposable Anvil chain only.**

## Run locally

Use Bash with Git, Make and Foundry. The CI target is Foundry 1.11.0 and solc 0.8.39. Run these commands from the directory containing this README.

```sh
make deps
make check
make demo
forge test --gas-report
forge coverage
```

Run `anvil` in a second terminal on its default port. Use `make local` to send the demonstration transactions from its first unlocked account. The demo creates a fresh deployment on each run. Never point it at a public endpoint.

## Architecture

```mermaid
flowchart LR
  User --> Margin
  Margin --> Accounting["Collateral value"]
  Accounting --> Result["Borrow limit"]
```

At a 150% requirement, 300 units of collateral support 200 debt units. Price inputs use 18 decimals.

## Verification

The workflow test executes the scripted scenario and checks resulting balances or state transitions. The fuzz suite runs 1,000 cases. The invariant suite checks the following property after randomized calls.

```solidity
bank.totalDebt()==bank.credit().totalSupply()
```

See [the walkthrough](docs/GUIDE.md) for call order and the generated interface reference. [Review trust assumptions](SECURITY.md) before adapting any contract.
