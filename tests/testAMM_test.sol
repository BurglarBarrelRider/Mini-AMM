// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "remix_tests.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "../MiniAMM.sol";
import "../MiniToken.sol";

// ============================================================
//  Step 1: math
// ============================================================
contract MathTest {
    MiniToken tokenA;
    MiniToken tokenB;
    MiniAMM amm;

    function beforeEach() public {
        tokenA = new MiniToken();
        tokenB = new MiniToken();
        amm = new MiniAMM(IERC20(address(tokenA)), IERC20(address(tokenB)));
    }

    function eq(uint256 actual, uint256 expected, string memory message) internal {
        Assert.equal(actual, expected, message);
    }

    function testGetAmountOutSmallExample() public {
        eq(amm.getAmountOut(100, 1000, 1000), 90, "must be 90");
    }

    function testGetAmountOutTaskExample() public {
        eq(amm.getAmountOut(100_000, 1_000_000, 4_000_000), 362_644, "must be 362644");
    }

    // numbers calculated by hand, separately from the code
    function testGetAmountOutHandCalculated() public {
        eq(amm.getAmountOut(1000, 10_000, 10_000), 906, "case 1");
        eq(amm.getAmountOut(500, 2000, 1000), 199, "case 2");
        eq(amm.getAmountOut(1_000_000, 1_000_000, 1_000_000), 499_248, "case 3");
    }

    function testGetAmountOutTinyInputIsZero() public {
        eq(amm.getAmountOut(1, 1000, 1000), 0, "tiny input gives 0, no revert");
    }

    function testGetAmountOutReverts() public {
        bool r1;
        bool r2;
        bool r3;
        try amm.getAmountOut(0, 1000, 1000) returns (uint256) {} catch { r1 = true; }
        try amm.getAmountOut(100, 0, 1000) returns (uint256) {} catch { r2 = true; }
        try amm.getAmountOut(100, 1000, 0) returns (uint256) {} catch { r3 = true; }
        Assert.ok(r1, "zero amountIn must revert");
        Assert.ok(r2, "zero reserveIn must revert");
        Assert.ok(r3, "zero reserveOut must revert");
    }

    function testQuote() public {
        eq(amm.quote(100, 1000, 4000), 400, "quote must be 400");
        bool reverted;
        try amm.quote(0, 1000, 4000) returns (uint256) {} catch { reverted = true; }
        Assert.ok(reverted, "zero amount must revert");
    }

    // Bonus 1
    function testGetAmountIn() public {
        eq(amm.getAmountIn(90, 1000, 1000), 100, "must be 100");
        bool reverted;
        try amm.getAmountIn(1000, 1000, 1000) returns (uint256) {} catch { reverted = true; }
        Assert.ok(reverted, "amountOut >= reserveOut must revert");
    }

    // "fuzz": getAmountOut(x) < reserveOut for many pseudo-random inputs
    function testRandomAmountOutBelowReserveOut() public {
        for (uint256 i = 0; i < 30; i++) {
            uint256 amountIn = 1 + (uint256(keccak256(abi.encode(i, "in"))) % 1e24);
            uint256 reserveIn = 1 + (uint256(keccak256(abi.encode(i, "rIn"))) % 1e24);
            uint256 reserveOut = 1 + (uint256(keccak256(abi.encode(i, "rOut"))) % 1e24);
            Assert.ok(amm.getAmountOut(amountIn, reserveIn, reserveOut) < reserveOut, "out must be < reserveOut");
        }
    }
}

// ============================================================
//  Steps 2 and 3: add and remove liquidity
// ============================================================
contract LiquidityTest {
    MiniToken tokenA;
    MiniToken tokenB;
    MiniAMM amm;
    address constant DEAD = address(0xdEaD);

    function beforeEach() public {
        tokenA = new MiniToken();
        tokenB = new MiniToken();
        amm = new MiniAMM(IERC20(address(tokenA)), IERC20(address(tokenB)));

        tokenA.mint(address(this), 1e30);
        tokenB.mint(address(this), 1e30);
        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);
    }

    function eq(uint256 actual, uint256 expected, string memory message) internal {
        Assert.equal(actual, expected, message);
    }

    function A() internal view returns (IERC20) {
        return IERC20(address(tokenA));
    }

    function seed() internal {
        amm.addLiquidity(1_000_000, 4_000_000, 0);
    }

    function testFirstDeposit() public {
        (uint256 usedA, uint256 usedB, uint256 shares) = amm.addLiquidity(1_000_000, 4_000_000, 0);

        eq(usedA, 1_000_000, "usedA");
        eq(usedB, 4_000_000, "usedB");
        eq(shares, 1_999_000, "shares returned");
        eq(amm.balanceOf(address(this)), 1_999_000, "provider shares");
        eq(amm.balanceOf(DEAD), 1000, "locked shares");
        eq(amm.totalSupply(), 2_000_000, "total supply");
        eq(amm.reserveA(), 1_000_000, "reserveA");
        eq(amm.reserveB(), 4_000_000, "reserveB");
    }

    function testSecondDepositProportional() public {
        seed();
        (uint256 usedA, uint256 usedB, uint256 shares) = amm.addLiquidity(100_000, 400_000, 0);

        eq(usedA, 100_000, "usedA");
        eq(usedB, 400_000, "usedB");
        eq(shares, 200_000, "shares");
        eq(amm.reserveA(), 1_100_000, "reserveA");
        eq(amm.reserveB(), 4_400_000, "reserveB");
    }

    function testUnbalancedDepositExcessBIsNotTaken() public {
        seed();
        uint256 before = tokenB.balanceOf(address(this));

        (uint256 usedA, uint256 usedB,) = amm.addLiquidity(100_000, 1_000_000, 0);

        eq(usedA, 100_000, "usedA");
        eq(usedB, 400_000, "usedB");
        eq(before - tokenB.balanceOf(address(this)), 400_000, "only used B taken");
    }

    function testUnbalancedDepositExcessAIsNotTaken() public {
        seed();
        uint256 before = tokenA.balanceOf(address(this));

        (uint256 usedA, uint256 usedB, uint256 shares) = amm.addLiquidity(1_000_000, 100_000, 0);

        eq(usedA, 25_000, "usedA");
        eq(usedB, 100_000, "usedB");
        eq(shares, 50_000, "shares");
        eq(before - tokenA.balanceOf(address(this)), 25_000, "only used A taken");
    }

    function testAddLiquidityReverts() public {
        bool zeroA;
        bool zeroB;
        bool slippage;
        bool tooSmall;
        try amm.addLiquidity(0, 5, 0) returns (uint256, uint256, uint256) {} catch { zeroA = true; }
        try amm.addLiquidity(5, 0, 0) returns (uint256, uint256, uint256) {} catch { zeroB = true; }
        // we would get 1 999 000 shares, but demand 2 000 000
        try amm.addLiquidity(1_000_000, 4_000_000, 2_000_000) returns (uint256, uint256, uint256) {} catch { slippage = true; }
        try amm.addLiquidity(1, 1, 0) returns (uint256, uint256, uint256) {} catch { tooSmall = true; }

        Assert.ok(zeroA, "zero A must revert");
        Assert.ok(zeroB, "zero B must revert");
        Assert.ok(slippage, "minShares must revert");
        Assert.ok(tooSmall, "tiny first deposit must revert");
    }

    function testAddLiquidityWithoutApproveReverts() public {
        tokenA.approve(address(amm), 0); // take the approval back

        bool reverted;
        try amm.addLiquidity(1_000_000, 4_000_000, 0) returns (uint256, uint256, uint256) {} catch { reverted = true; }

        Assert.ok(reverted, "must revert without approve");
        eq(amm.totalSupply(), 0, "no shares minted");
        eq(amm.reserveA(), 0, "reserves untouched");
    }

    function testRemoveLiquidity() public {
        seed();
        uint256 aBefore = tokenA.balanceOf(address(this));
        uint256 bBefore = tokenB.balanceOf(address(this));

        (uint256 amountA, uint256 amountB) = amm.removeLiquidity(1_000_000, 0, 0);

        eq(amountA, 500_000, "amountA");
        eq(amountB, 2_000_000, "amountB");
        eq(amm.reserveA(), 500_000, "reserveA");
        eq(amm.reserveB(), 2_000_000, "reserveB");
        eq(amm.balanceOf(address(this)), 999_000, "shares left");
        eq(tokenA.balanceOf(address(this)) - aBefore, 500_000, "received A");
        eq(tokenB.balanceOf(address(this)) - bBefore, 2_000_000, "received B");
    }

    function testLastProviderCannotTakeLockedShares() public {
        seed();
        uint256 allShares = amm.balanceOf(address(this));

        (uint256 amountA, uint256 amountB) = amm.removeLiquidity(allShares, 0, 0);

        eq(amountA, 999_500, "amountA");
        eq(amountB, 3_998_000, "amountB");
        eq(amm.totalSupply(), 1000, "only locked shares remain");
        eq(amm.reserveA(), 500, "reserveA left");
        eq(amm.reserveB(), 2000, "reserveB left");

        // the pool still works
        uint256 out = amm.swap(A(), 100, 0, address(this));
        eq(out, 332, "pool still works");
    }

    function testRemoveLiquidityReverts() public {
        seed();
        bool zeroShares;
        bool roundsToZero;
        bool slippageA;
        bool tooManyShares;
        try amm.removeLiquidity(0, 0, 0) returns (uint256, uint256) {} catch { zeroShares = true; }
        try amm.removeLiquidity(1, 0, 0) returns (uint256, uint256) {} catch { roundsToZero = true; }
        try amm.removeLiquidity(1_000_000, 500_001, 0) returns (uint256, uint256) {} catch { slippageA = true; }
        try amm.removeLiquidity(2_000_000, 0, 0) returns (uint256, uint256) {} catch { tooManyShares = true; }

        Assert.ok(zeroShares, "zero shares must revert");
        Assert.ok(roundsToZero, "amount rounding to 0 must revert");
        Assert.ok(slippageA, "minAmountA must revert");
        Assert.ok(tooManyShares, "more shares than owned must revert");
    }

    // loop with pseudo-random values: add + remove never makes the pool poorer
    function testRandomAddThenRemoveNeverHurtsPool() public {
        seed();
        for (uint256 i = 0; i < 15; i++) {
            uint256 a = 1000 + (uint256(keccak256(abi.encode(i, "a"))) % 1e9);
            uint256 b = 1000 + (uint256(keccak256(abi.encode(i, "b"))) % 1e9);
            uint256 reserveABefore = amm.reserveA();
            uint256 reserveBBefore = amm.reserveB();

            (,, uint256 shares) = amm.addLiquidity(a, b, 0);
            amm.removeLiquidity(shares, 0, 0);

            Assert.ok(amm.reserveA() >= reserveABefore, "reserveA shrank");
            Assert.ok(amm.reserveB() >= reserveBBefore, "reserveB shrank");
        }
    }
}

// ============================================================
//  Steps 4 and 5: swap, donations, invariant
// ============================================================
contract SwapTest {
    MiniToken tokenA;
    MiniToken tokenB;
    MiniAMM amm;

    function beforeEach() public {
        tokenA = new MiniToken();
        tokenB = new MiniToken();
        amm = new MiniAMM(IERC20(address(tokenA)), IERC20(address(tokenB)));

        tokenA.mint(address(this), 1e30);
        tokenB.mint(address(this), 1e30);
        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);
    }

    function eq(uint256 actual, uint256 expected, string memory message) internal {
        Assert.equal(actual, expected, message);
    }

    function A() internal view returns (IERC20) {
        return IERC20(address(tokenA));
    }

    function B() internal view returns (IERC20) {
        return IERC20(address(tokenB));
    }

    function seed() internal {
        amm.addLiquidity(1_000_000, 4_000_000, 0);
    }

    function testSwapAtoB() public {
        seed();
        uint256 bBefore = tokenB.balanceOf(address(this));

        uint256 out = amm.swap(A(), 100_000, 0, address(this));

        eq(out, 362_644, "amountOut");
        eq(amm.reserveA(), 1_100_000, "reserveA");
        eq(amm.reserveB(), 3_637_356, "reserveB");
        eq(tokenB.balanceOf(address(this)) - bBefore, 362_644, "received B");
        eq(amm.reserveA() * amm.reserveB(), 4_001_091_600_000, "k grew");
    }

    function testSwapBtoA() public {
        seed();
        uint256 aBefore = tokenA.balanceOf(address(this));

        uint256 out = amm.swap(B(), 400_000, 0, address(this));

        eq(out, 90_661, "amountOut");
        eq(amm.reserveA(), 909_339, "reserveA");
        eq(amm.reserveB(), 4_400_000, "reserveB");
        eq(tokenA.balanceOf(address(this)) - aBefore, 90_661, "received A");
    }

    function testSwapMinAmountOut() public {
        seed();
        bool reverted;
        // one more than the pool will really give
        try amm.swap(A(), 100_000, 362_645, address(this)) returns (uint256) {} catch { reverted = true; }
        Assert.ok(reverted, "minAmountOut must revert");

        // exactly what the pool gives passes
        eq(amm.swap(A(), 100_000, 362_644, address(this)), 362_644, "exact min passes");
    }

    function testSwapReverts() public {
        bool emptyPool;
        try amm.swap(A(), 100, 0, address(this)) returns (uint256) {} catch { emptyPool = true; }
        Assert.ok(emptyPool, "empty pool must revert");

        seed();

        bool invalidToken;
        bool zeroTo;
        bool zeroAmount;
        try amm.swap(IERC20(address(0x1234)), 100, 0, address(this)) returns (uint256) {} catch { invalidToken = true; }
        try amm.swap(A(), 100, 0, address(0)) returns (uint256) {} catch { zeroTo = true; }
        try amm.swap(A(), 0, 0, address(this)) returns (uint256) {} catch { zeroAmount = true; }

        Assert.ok(invalidToken, "foreign token must revert");
        Assert.ok(zeroTo, "zero recipient must revert");
        Assert.ok(zeroAmount, "zero amount must revert");
    }

    function testSwapZeroOutputReverts() public {
        amm.addLiquidity(1_000_000, 1_000_000, 0); // pool 1:1
        bool reverted;
        try amm.swap(A(), 1, 0, address(this)) returns (uint256) {} catch { reverted = true; }
        Assert.ok(reverted, "output 0 must revert");
    }

    function testSwapWithoutApproveRevertsWithoutSideEffects() public {
        seed();
        tokenA.approve(address(amm), 0);

        bool reverted;
        try amm.swap(A(), 100_000, 0, address(this)) returns (uint256) {} catch { reverted = true; }

        Assert.ok(reverted, "must revert without approve");
        eq(amm.reserveA(), 1_000_000, "reserveA untouched");
        eq(amm.reserveB(), 4_000_000, "reserveB untouched");
    }

    function testDonationDoesNotMovePrice() public {
        seed();
        tokenA.transfer(address(amm), 500_000); // a plain "donation"

        eq(amm.reserveA(), 1_000_000, "reserves unchanged");
        eq(amm.swap(A(), 100_000, 0, address(this)), 362_644, "same price as without donation");
    }

    // Bonus 2
    function testSkimSendsDonationAndKeepsReserves() public {
        seed();
        tokenA.transfer(address(amm), 500_000);
        tokenB.transfer(address(amm), 7);

        address receiver = address(0xBEEF);
        amm.skim(receiver);

        eq(tokenA.balanceOf(receiver), 500_000, "A skimmed");
        eq(tokenB.balanceOf(receiver), 7, "B skimmed");
        eq(amm.reserveA(), 1_000_000, "reserveA unchanged");
        eq(amm.reserveB(), 4_000_000, "reserveB unchanged");
    }

    function testSyncAcceptsDonation() public {
        seed();
        tokenA.transfer(address(amm), 500_000);

        amm.sync();

        eq(amm.reserveA(), 1_500_000, "reserveA includes donation");
        eq(amm.reserveB(), 4_000_000, "reserveB unchanged");
    }

    // INVARIANT: after any sequence of swaps reserveA * reserveB never decreases
    function testRandomSwapsKNeverDecreases() public {
        seed();
        uint256 k = amm.reserveA() * amm.reserveB();

        for (uint256 i = 0; i < 30; i++) {
            uint256 r = uint256(keccak256(abi.encode(i, "swap")));
            uint256 amountIn = 1000 + (r % 1_000_000);
            IERC20 tokenIn = (r % 2 == 0) ? A() : B();

            // if the output rounds to 0 the pool reverts, we just skip that swap
            try amm.swap(tokenIn, amountIn, 0, address(this)) returns (uint256) {} catch {}

            uint256 newK = amm.reserveA() * amm.reserveB();
            Assert.ok(newK >= k, "k decreased");
            k = newK;
        }
    }
}