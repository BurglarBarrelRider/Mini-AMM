# Mini-AMM

# Mini-AMM

A small constant-product automated market maker (Uniswap V2 style) for **one pair of ERC-20 tokens**, written in Solidity. The contract is also the LP token: liquidity providers deposit both tokens, receive shares, and earn a 0.3% fee on every swap.

## Differences from Uniswap V2

Honest comparison:

- **One pool only.** There is no factory and no router; one contract serves one pair.
- **No flash swaps.**
- **No price oracle** (no TWAP accumulators).
- **Single fee tier**, fixed at 0.3%, and no protocol fee.
- Reserves are tracked in storage (`reserveA`, `reserveB`), never read from `balanceOf`.

## Features

| Function | What it does |
|---|---|
| `quote` | Amount of the other token that keeps the pool ratio |
| `getAmountOut` | Output for an exact input, after the 0.3% fee |
| `addLiquidity` | Deposit both tokens, receive LP shares (only the needed amounts are taken) |
| `removeLiquidity` | Burn shares, receive the proportional part of both reserves |
| `swap` | Exact-input swap with a `minAmountOut` slippage guard |
| `getAmountIn` *(bonus)* | Input required for an exact output |
| `sync`, `skim` *(bonus)* | Accept or withdraw tokens sent to the pool directly |

## Deriving `getAmountOut` from `x·y = k`

Let `x = reserveIn`, `y = reserveOut`, `d = amountIn`, `out = amountOut`. The fee is taken from the input, so only `0.997·d` enters the curve.

```
(x + 0.997·d) · (y − out) = x · y          the product must not decrease
y − out = x·y / (x + 0.997·d)
out     = y − x·y / (x + 0.997·d)
out     = y · 0.997·d / (x + 0.997·d)      combine over a common denominator
out     = d·997 · y / (x·1000 + d·997)     multiply top and bottom by 1000
```

The last line is exactly what the contract computes with integers (`FEE_NUMERATOR = 997`, `FEE_DENOMINATOR = 1000`). Integer division rounds down, which favours the pool.

Hand check: `getAmountOut(100, 1000, 1000) = 99700·1000 / (1 000 000 + 99 700) = 90`.

## Price impact of large trades

Pool `1 000 000 A / 1 000 000 B`, selling A for B (spot price 1.0000):

| Trade size (% of reserve) | amountIn | amountOut | Price actually received |
|---|---|---|---|
| 1% | 10 000 | 9 871 | 0.9871 |
| 10% | 100 000 | 90 661 | 0.9066 |
| 50% | 500 000 | 332 665 | 0.6653 |
| 100% | 1 000 000 | 499 248 | 0.4992 |

```
price received
1.00 |#
0.99 |#  <- 1%
0.91 |#####  <- 10%
0.67 |##########  <- 50%
0.50 |#############  <- 100%
```

A big trade moves the price much more than a small one, because it pushes the pool far along the `x·y = k` curve. This is slippage, and it is why every function takes a minimum-output argument.

## Security model

- **Slippage.** The price can change while a transaction waits in the mempool. `addLiquidity` (`minShares`), `removeLiquidity` (`minAmountA/B`) and `swap` (`minAmountOut`) revert if the result is worse than the caller's threshold.
- **Re-entrancy.** Closed twice: every state-changing function uses OpenZeppelin `nonReentrant`, and the code follows *checks → effects → interactions*, so reserves are updated before any token is sent out.
- **Share inflation attack.** The first deposit permanently locks `MINIMUM_LIQUIDITY = 1000` shares at `DEAD`, so the first depositor cannot make one share astronomically expensive.
- **Donations.** Prices come from stored reserves, not `balanceOf`, so sending tokens directly to the pool does not move the price. `sync` and `skim` handle such tokens.
- **Rounding.** Always in favour of the pool (withdrawals and swaps round down, `getAmountIn` rounds up), so the value of one share never decreases.
- **Safe transfers.** All token transfers go through `SafeERC20`.

## Known limitations

- Fee-on-transfer tokens are not supported.
- Rebasing tokens are not supported.
- No protection against sandwich attacks other than `minAmountOut`.
- Not audited. Educational project, do not use with real funds.

## Tests

28 tests written for the Remix **Solidity Unit Testing** plugin (`tests/testAMM_test.sol`), all passing:

- `getAmountOut` against hand-calculated numbers and the examples from the task
- first, proportional and unbalanced deposits (excess tokens are not taken)
- withdrawals, including the last provider (locked shares stay, the pool keeps working)
- swaps in both directions and `minAmountOut`
- reverts: zero amounts, wrong token, empty pool, missing approval (with no side effects)
- donations do not move the price; `sync` and `skim`
- pseudo-random loops: `getAmountOut(x) < reserveOut`, `reserveA × reserveB` never decreases after random swaps, and add-then-remove never makes the pool poorer

To run them: open the project in Remix, activate **Solidity Unit Testing**, select `tests/testAMM_test.sol` and press **Run**.

## Project layout

```
MiniAMM.sol        the pool
MiniToken.sol      minimal token used only by the tests
tests/testAMM_test.sol
```
