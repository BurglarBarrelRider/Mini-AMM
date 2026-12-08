// import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
// import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
// import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
// import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
// import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";

// /// @title MiniAMM — a constant-product market maker (Uniswap V2 idea) for ONE pair of tokens (STUDENT STARTER)
// /// @notice x * y = k. Liquidity providers deposit both tokens and receive LP shares (this contract IS the LP token).
// ///         Traders swap one token for the other and pay a 0.3% fee that stays in the pool.
// contract MiniAMM is ERC20, ReentrancyGuard {
//     using SafeERC20 for IERC20;

//     // ============================================================
//     //  PROVIDED PART (identical to the student starter file)
//     // ============================================================
//     uint256 public constant MINIMUM_LIQUIDITY = 1000;   // shares locked forever at the first deposit
//     address public constant DEAD = address(0xdEaD);     // where the locked shares live
//     uint256 public constant FEE_NUMERATOR = 997;        // 0.3% fee  ->  trader keeps 997/1000 of the input
//     uint256 public constant FEE_DENOMINATOR = 1000;

//     IERC20 public immutable tokenA;
//     IERC20 public immutable tokenB;
//     uint256 public reserveA;    // the pool's INTERNAL accounting of tokenA (not balanceOf!)
//     uint256 public reserveB;

//     event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB, uint256 shares);
//     event LiquidityRemoved(address indexed provider, uint256 amountA, uint256 amountB, uint256 shares);
//     event Swap(address indexed sender, address indexed tokenIn, uint256 amountIn, uint256 amountOut, address indexed to);

//     constructor(IERC20 a, IERC20 b) ERC20("MiniAMM LP", "MLP") {
//         require(address(a) != address(0) && address(b) != address(0), "zero token");
//         require(address(a) != address(b), "identical tokens");
//         tokenA = a;
//         tokenB = b;
//     }

//     // ============================================================
//     //  YOUR CODE STARTS HERE
//     // ============================================================

//     // ------------------------------------------------------------
//     // STEP 1 — pure math (no state)
//     // quote: how much of the OTHER token keeps the pool ratio.   amountIn * reserveOut / reserveIn
//     //   reverts if amountIn == 0 or any reserve == 0.
//     // getAmountOut: the Uniswap V2 formula with a 0.3% fee (use FEE_NUMERATOR / FEE_DENOMINATOR):
//     //   inWithFee = amountIn * 997
//     //   out = inWithFee * reserveOut / (reserveIn * 1000 + inWithFee)       (integer division, rounds down)
//     //   reverts if amountIn == 0 or any reserve == 0.
//     // ------------------------------------------------------------
//     function quote(uint256 amountIn, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256) {
//         revert("TODO step 1");
//     }

//     function getAmountOut(uint256 amountIn, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256) {
//         revert("TODO step 1");
//     }

//     // ------------------------------------------------------------
//     // STEP 2 — add liquidity (caller must `approve` both tokens first)
//     // Both desired amounts must be > 0.
//     // FIRST deposit (totalSupply() == 0): used = desired amounts,
//     //     shares = sqrt(usedA * usedB)   (use Math.sqrt)   -> must be > MINIMUM_LIQUIDITY,
//     //     mint MINIMUM_LIQUIDITY of them to DEAD (locked forever) and the REST to the caller.
//     // NEXT deposits: keep the pool ratio. Take the amountADesired and compute
//     //     optimalB = quote(amountADesired, reserveA, reserveB).
//     //     If optimalB <= amountBDesired: used = (amountADesired, optimalB)
//     //     else: optimalA = quote(amountBDesired, reserveB, reserveA); used = (optimalA, amountBDesired)
//     //     shares = min( usedA * totalSupply / reserveA , usedB * totalSupply / reserveB )
//     // Always: shares > 0 and shares >= minShares. Pull ONLY the used amounts (safeTransferFrom),
//     // mint the shares, reserveA += usedA, reserveB += usedB, emit LiquidityAdded.
//     // ------------------------------------------------------------
//     function addLiquidity(uint256 amountADesired, uint256 amountBDesired, uint256 minShares)
//         external
//         returns (uint256 usedA, uint256 usedB, uint256 shares)
//     {
//         revert("TODO step 2");
//     }

//     // ------------------------------------------------------------
//     // STEP 3 — remove liquidity
//     // amountA = shares * reserveA / totalSupply,  amountB = shares * reserveB / totalSupply   (round down)
//     // Revert if shares == 0, if any amount rounds to 0, or if amountA < minAmountA / amountB < minAmountB.
//     // Burn the caller's shares (_burn), reduce reserves, send tokens to the caller, emit LiquidityRemoved.
//     // ------------------------------------------------------------
//     function removeLiquidity(uint256 shares, uint256 minAmountA, uint256 minAmountB)
//         external
//         returns (uint256 amountA, uint256 amountB)
//     {
//         revert("TODO step 3");
//     }

//     // ------------------------------------------------------------
//     // STEP 4 — swap an exact input amount
//     // tokenIn must be tokenA or tokenB. `to` != address(0). Reverts if there is no liquidity.
//     // amountOut = getAmountOut(amountIn, reserveIn, reserveOut); revert if amountOut == 0 or < minAmountOut.
//     // Pull amountIn from the caller, UPDATE THE RESERVES, and only then send amountOut to `to`.
//     // Emit Swap.
//     // ------------------------------------------------------------
//     function swap(IERC20 tokenIn, uint256 amountIn, uint256 minAmountOut, address to)
//         external
//         returns (uint256 amountOut)
//     {
//         revert("TODO step 4");
//     }  

//     // ------------------------------------------------------------
//     // STEP 5 — security (no new function!)
//     // Make addLiquidity / removeLiquidity / swap safe against re-entrancy:
//     // ReentrancyGuard is already imported and inherited -> use the `nonReentrant` modifier AND keep the order
//     // "checks -> effects (update reserves) -> interactions (token transfers out)".
//     // The hidden tests attack your pool with a token that calls back into it.
//     // ------------------------------------------------------------

//     // ------------------------------------------------------------
//     // BONUS 1 — getAmountIn: the inverse question "how much must I pay to receive exactly amountOut?"
//     //   numerator   = reserveIn * amountOut * 1000
//     //   denominator = (reserveOut - amountOut) * 997
//     //   result      = numerator / denominator + 1          (the +1 rounds UP, in favour of the pool)
//     //   reverts if amountOut == 0, reserveIn == 0 or amountOut >= reserveOut.
//     // ------------------------------------------------------------
//     function getAmountIn(uint256 amountOut, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256) {
//         revert("TODO bonus 1");
//     }

//     // ------------------------------------------------------------
//     // BONUS 2 — donations
//     // Somebody can send tokens straight to the pool (no function call). The pool must not care (reserves are
//     // internal accounting), but there should be a way to handle it:
//     //   sync():     reserveA / reserveB := the pool's real token balances.
//     //   skim(to):   sends (balance - reserve) of each token to `to`.  Both are callable by anyone.
//     // ------------------------------------------------------------
//     function sync() external {
//         revert("TODO bonus 2");
//     }

//     function skim(address to) external {
//         revert("TODO bonus 2");
//     }
// }



///////////////////



// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";

/// @title MiniAMM — a constant-product market maker (Uniswap V2 idea) for ONE pair of tokens (STUDENT STARTER)
/// @notice x * y = k. Liquidity providers deposit both tokens and receive LP shares (this contract IS the LP token).
///         Traders swap one token for the other and pay a 0.3% fee that stays in the pool.
contract MiniAMM is ERC20, ReentrancyGuard {
    using SafeERC20 for IERC20;

    // ============================================================
    //  PROVIDED PART (identical to the student starter file)
    // ============================================================
    uint256 public constant MINIMUM_LIQUIDITY = 1000;   // shares locked forever at the first deposit
    address public constant DEAD = address(0xdEaD);     // where the locked shares live
    uint256 public constant FEE_NUMERATOR = 997;        // 0.3% fee  ->  trader keeps 997/1000 of the input
    uint256 public constant FEE_DENOMINATOR = 1000;

    IERC20 public immutable tokenA;
    IERC20 public immutable tokenB;
    uint256 public reserveA;    // the pool's INTERNAL accounting of tokenA (not balanceOf!)
    uint256 public reserveB;

    event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB, uint256 shares);
    event LiquidityRemoved(address indexed provider, uint256 amountA, uint256 amountB, uint256 shares);
    event Swap(address indexed sender, address indexed tokenIn, uint256 amountIn, uint256 amountOut, address indexed to);

    constructor(IERC20 a, IERC20 b) ERC20("MiniAMM LP", "MLP") {
        require(address(a) != address(0) && address(b) != address(0), "zero token");
        require(address(a) != address(b), "identical tokens");
        tokenA = a;
        tokenB = b;
    }

    // ============================================================
    //  YOUR CODE STARTS HERE
    // ============================================================

    // ------------------------------------------------------------
    // STEP 1 — pure math (no state)
    // quote: how much of the OTHER token keeps the pool ratio.   amountIn * reserveOut / reserveIn
    //   reverts if amountIn == 0 or any reserve == 0.
    // getAmountOut: the Uniswap V2 formula with a 0.3% fee (use FEE_NUMERATOR / FEE_DENOMINATOR):
    //   inWithFee = amountIn * 997
    //   out = inWithFee * reserveOut / (reserveIn * 1000 + inWithFee)       (integer division, rounds down)
    //   reverts if amountIn == 0 or any reserve == 0.
    // ------------------------------------------------------------

    /// @notice How much of the other token keeps the pool ratio.
    /// @return amountIn * reserveOut / reserveIn (rounded down)
    function quote(uint256 amountIn, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256) {
        // Первыми идут проверки
        require(amountIn > 0, "zero amount");
        require(reserveIn > 0 && reserveOut > 0, "no liquidity");

        // По условию пропорция: amountIn / reserveIn = X / reserveOut
        return (amountIn * reserveOut) / reserveIn;
    }

    /// @notice How much a trader receives for `amountIn`, after the 0.3% fee (rounded down).
    function getAmountOut(uint256 amountIn, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256) {
        require(amountIn > 0, "zero amount");
        require(reserveIn > 0 && reserveOut > 0, "no liquidity");

        // Вход после комиссии (умножаем на 997, потому что комиссия 3 из 1000)
        uint256 inWithFee = amountIn * FEE_NUMERATOR;

        // Формула: out = inWithFee * reserveOut / (reserveIn * 1000 + inWithFee)
        uint256 top = inWithFee * reserveOut;
        uint256 bottom = reserveIn * FEE_DENOMINATOR + inWithFee;
        return top / bottom;
    }

    // ------------------------------------------------------------
    // STEP 2 — add liquidity (caller must `approve` both tokens first)
    // Both desired amounts must be > 0.
    // FIRST deposit (totalSupply() == 0): used = desired amounts,
    //     shares = sqrt(usedA * usedB)   (use Math.sqrt)   -> must be > MINIMUM_LIQUIDITY,
    //     mint MINIMUM_LIQUIDITY of them to DEAD (locked forever) and the REST to the caller.
    // NEXT deposits: keep the pool ratio. Take the amountADesired and compute
    //     optimalB = quote(amountADesired, reserveA, reserveB).
    //     If optimalB <= amountBDesired: used = (amountADesired, optimalB)
    //     else: optimalA = quote(amountBDesired, reserveB, reserveA); used = (optimalA, amountBDesired)
    //     shares = min( usedA * totalSupply / reserveA , usedB * totalSupply / reserveB )
    // Always: shares > 0 and shares >= minShares. Pull ONLY the used amounts (safeTransferFrom),
    // mint the shares, reserveA += usedA, reserveB += usedB, emit LiquidityAdded.
    // ------------------------------------------------------------

    /// @notice Deposit both tokens and get LP shares. Approve both tokens first.
    /// @dev Only the "used" amounts are taken from the caller, the excess stays with them.
    /// @param minShares Revert if the caller would get fewer shares than this.
    /// @return usedA tokenA actually deposited
    /// @return usedB tokenB actually deposited
    /// @return shares LP shares minted to the caller
    function addLiquidity(uint256 amountADesired, uint256 amountBDesired, uint256 minShares)
        external
        nonReentrant
        returns (uint256 usedA, uint256 usedB, uint256 shares)
    {
        // 1. Проверки
        require(amountADesired > 0 && amountBDesired > 0, "zero amount");

        uint256 supply = totalSupply();      // сколько долей уже выдано
        bool isFirstDeposit = (supply == 0); // пул ещё пустой?

        // 2. Считаем, сколько токенов берём и сколько долей выдаём
        if (isFirstDeposit) {
            // Первый вкладчик сам задаёт цену: берём всё, что он предложил
            usedA = amountADesired;
            usedB = amountBDesired;

            uint256 allShares = Math.sqrt(usedA * usedB);
            require(allShares > MINIMUM_LIQUIDITY, "too small");

            // 1000 долей уйдут на DEAD, остальное получит вкладчик
            shares = allShares - MINIMUM_LIQUIDITY;
        } else {
            // Следующие вкладчики обязаны сохранить пропорцию пула.
            // Сначала пробуем отдать весь A и подобрать к нему B
            uint256 optimalB = quote(amountADesired, reserveA, reserveB);

            if (optimalB <= amountBDesired) {
                usedA = amountADesired;
                usedB = optimalB;
            } else {
                // B не хватает, поэтому отдаём весь B и подбираем A
                usedA = quote(amountBDesired, reserveB, reserveA);
                usedB = amountBDesired;
            }

            // Доли считаем по обоим токенам и берём меньшее число
            uint256 sharesFromA = (usedA * supply) / reserveA;
            uint256 sharesFromB = (usedB * supply) / reserveB;
            shares = Math.min(sharesFromA, sharesFromB);
        }

        require(shares > 0, "zero shares");
        require(shares >= minShares, "slippage");

        // 3. Забираем у вкладчика ТОЛЬКО использованные суммы
        tokenA.safeTransferFrom(msg.sender, address(this), usedA);
        tokenB.safeTransferFrom(msg.sender, address(this), usedB);

        // 4. Выдаём доли
        if (isFirstDeposit) {
            _mint(DEAD, MINIMUM_LIQUIDITY); // навсегда заблокированы
        }
        _mint(msg.sender, shares);

        // 5. Обновляем записи о резервах
        reserveA += usedA;
        reserveB += usedB;

        emit LiquidityAdded(msg.sender, usedA, usedB, shares);
    }

    // ------------------------------------------------------------
    // STEP 3 — remove liquidity
    // amountA = shares * reserveA / totalSupply,  amountB = shares * reserveB / totalSupply   (round down)
    // Revert if shares == 0, if any amount rounds to 0, or if amountA < minAmountA / amountB < minAmountB.
    // Burn the caller's shares (_burn), reduce reserves, send tokens to the caller, emit LiquidityRemoved.
    // ------------------------------------------------------------

    /// @notice Burn LP shares and take back your part of the pool.
    /// @param minAmountA Revert if you would get less tokenA than this.
    /// @param minAmountB Revert if you would get less tokenB than this.
    function removeLiquidity(uint256 shares, uint256 minAmountA, uint256 minAmountB)
        external
        nonReentrant
        returns (uint256 amountA, uint256 amountB)
    {
        // 1. Проверки
        require(shares > 0, "zero shares");

        // 2. Считаем свою часть пула (деление вниз: пул не отдаёт лишнего)
        uint256 supply = totalSupply();
        amountA = (shares * reserveA) / supply;
        amountB = (shares * reserveB) / supply;

        require(amountA > 0 && amountB > 0, "zero amount");
        require(amountA >= minAmountA, "slippage A");
        require(amountB >= minAmountB, "slippage B");

        // 3. Сначала меняем своё состояние
        _burn(msg.sender, shares); // откатится сам, если долей не хватает
        reserveA -= amountA;
        reserveB -= amountB;

        // 4. И только потом отправляем токены
        tokenA.safeTransfer(msg.sender, amountA);
        tokenB.safeTransfer(msg.sender, amountB);

        emit LiquidityRemoved(msg.sender, amountA, amountB, shares);
    }

    // ------------------------------------------------------------
    // STEP 4 — swap an exact input amount
    // tokenIn must be tokenA or tokenB. `to` != address(0). Reverts if there is no liquidity.
    // amountOut = getAmountOut(amountIn, reserveIn, reserveOut); revert if amountOut == 0 or < minAmountOut.
    // Pull amountIn from the caller, UPDATE THE RESERVES, and only then send amountOut to `to`.
    // Emit Swap.
    // ------------------------------------------------------------

    /// @notice Sell exactly `amountIn` of `tokenIn` and receive the other token at `to`.
    /// @param minAmountOut Revert if the output would be smaller than this.
    function swap(IERC20 tokenIn, uint256 amountIn, uint256 minAmountOut, address to)
        external
        nonReentrant
        returns (uint256 amountOut)
    {
        // 1. Проверки
        bool sellingA = (address(tokenIn) == address(tokenA));
        bool sellingB = (address(tokenIn) == address(tokenB));
        require(sellingA || sellingB, "invalid token");
        require(to != address(0), "zero address");
        require(reserveA > 0 && reserveB > 0, "no liquidity");

        // 2. Считаем, сколько трейдер получит
        if (sellingA) {
            amountOut = getAmountOut(amountIn, reserveA, reserveB);
        } else {
            amountOut = getAmountOut(amountIn, reserveB, reserveA);
        }
        require(amountOut > 0, "zero output");
        require(amountOut >= minAmountOut, "slippage");

        // 3. Забираем токены у трейдера
        tokenIn.safeTransferFrom(msg.sender, address(this), amountIn);

        // 4. Обновляем резервы и ТОЛЬКО ПОСЛЕ ЭТОГО отправляем токены наружу
        if (sellingA) {
            reserveA += amountIn;
            reserveB -= amountOut;
            tokenB.safeTransfer(to, amountOut);
        } else {
            reserveB += amountIn;
            reserveA -= amountOut;
            tokenA.safeTransfer(to, amountOut);
        }

        emit Swap(msg.sender, address(tokenIn), amountIn, amountOut, to);
    }

    // ------------------------------------------------------------
    // STEP 5 — security (no new function!)
    // Make addLiquidity / removeLiquidity / swap safe against re-entrancy:
    // ReentrancyGuard is already imported and inherited -> use the `nonReentrant` modifier AND keep the order
    // "checks -> effects (update reserves) -> interactions (token transfers out)".
    // The hidden tests attack your pool with a token that calls back into it.
    // ------------------------------------------------------------

    // Уже сделано выше: `nonReentrant` стоит на каждой функции, меняющей состояние,
    // а резервы всегда обновляются до того, как токены уходят наружу.

    // ------------------------------------------------------------
    // BONUS 1 — getAmountIn: the inverse question "how much must I pay to receive exactly amountOut?"
    //   numerator   = reserveIn * amountOut * 1000
    //   denominator = (reserveOut - amountOut) * 997
    //   result      = numerator / denominator + 1          (the +1 rounds UP, in favour of the pool)
    //   reverts if amountOut == 0, reserveIn == 0 or amountOut >= reserveOut.
    // ------------------------------------------------------------

    /// @notice How much you must pay in to receive exactly `amountOut` (rounded up, in favour of the pool).
    function getAmountIn(uint256 amountOut, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256) {
        require(amountOut > 0, "zero amount");
        require(reserveIn > 0, "no liquidity");
        require(amountOut < reserveOut, "not enough liquidity");

        uint256 top = reserveIn * amountOut * FEE_DENOMINATOR;
        uint256 bottom = (reserveOut - amountOut) * FEE_NUMERATOR;

        return top / bottom + 1; // +1 округляет вверх, в пользу пула
    }

    // ------------------------------------------------------------
    // BONUS 2 — donations
    // Somebody can send tokens straight to the pool (no function call). The pool must not care (reserves are
    // internal accounting), but there should be a way to handle it:
    //   sync():     reserveA / reserveB := the pool's real token balances.
    //   skim(to):   sends (balance - reserve) of each token to `to`.  Both are callable by anyone.
    // ------------------------------------------------------------

    /// @notice Accept donated tokens into the reserves.
    function sync() external nonReentrant {
        reserveA = tokenA.balanceOf(address(this));
        reserveB = tokenB.balanceOf(address(this));
    }

    /// @notice Send donated tokens (balance - reserve) to `to`. Reserves stay the same.
    function skim(address to) external nonReentrant {
        require(to != address(0), "zero address");

        // Лишнее = реальный баланс минус то, что записано в резервах
        uint256 extraA = tokenA.balanceOf(address(this)) - reserveA;
        uint256 extraB = tokenB.balanceOf(address(this)) - reserveB;

        if (extraA > 0) tokenA.safeTransfer(to, extraA);
        if (extraB > 0) tokenB.safeTransfer(to, extraB);
    }
}