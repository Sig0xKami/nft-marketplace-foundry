# NFT Marketplace

A Solidity smart contract for listing, buying, and canceling ERC-721 NFT sales, with an owner-controlled fee system protected by a time-lock.

Built with [Foundry](https://book.getfoundry.sh/).

## Features

- **List / buy / cancel** — any NFT owner can list a token at a fixed price; any buyer can purchase it by paying that exact price.
- **Protocol fee** — a percentage fee (capped at `MAX_FEE = 8%`) is taken from each sale and kept in the contract for the owner to claim.
- **Fee time-lock** — the owner cannot change the fee immediately. A new fee must be proposed with `proposeFee`, and it only takes effect after a `DELAY_FEE` of 2 days, via `setFee`.
- **Reentrancy protection** — `buyNFT` and `cancelList` are guarded with OpenZeppelin's `ReentrancyGuard`.
- **Custom errors** — every revert path uses a custom error with the relevant arguments (amount, address, etc.) instead of plain strings, for cheaper and more informative reverts.

## Contract overview

| Function | Access | Description |
|---|---|---|
| `listNFT(nftAddress, tokenId, price)` | anyone (NFT owner) | Lists an owned NFT for sale |
| `buyNFT(nftAddress, tokenId)` | anyone | Buys a listed NFT by sending the exact price |
| `cancelList(nftAddress, tokenId)` | listing owner | Cancels an active listing |
| `claimFee(amount)` | owner | Withdraws accumulated protocol fees |
| `proposeFee(prop_)` | owner | Proposes a new fee, starting the 2-day time-lock |
| `setFee()` | owner | Applies the proposed fee once the time-lock has passed |

## Project structure

```
src/
  NFTMarketplace.sol   # the marketplace contract
  mock/MockNFT.sol      # a minimal ERC-721 used only for testing
test/
  TestMarketplace.t.sol # Foundry unit + fuzz tests
```

## Testing

The test suite uses Foundry's fuzzing (`bound`, `vm.assume`) rather than fixed values wherever possible, and covers every revert path, including the two low-level ETH transfers (`buyNFT` paying the seller, `claimFee` paying the owner) using `vm.mockCallRevert` to simulate a failed transfer without a dedicated attacker contract.

```bash
forge test
```

Check coverage:

```bash
forge coverage --report summary
```

`src/NFTMarketplace.sol` is covered at 100% (lines, statements, branches, and functions).

## Build

```bash
forge build
```

## License

MIT
