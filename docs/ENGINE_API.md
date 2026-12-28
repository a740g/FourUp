# FourUpEngine API Reference

`FourUpEngine` ([FourUpEngine.bi](../source/FourUpEngine.bi) / [FourUpEngine.bm](../source/FourUpEngine.bm)) is a self-contained, multi-instance Connect 4 game engine and Negamax AI solver for QB64-PE 4.8.1+.

## Design Overview

- **Multi-instance context (`Game`):** All game and solver state lives inside a `Game` UDT instance with zero module-level globals and zero `SHARED` variables. Multiple independent games can coexist safely (including inside arrays).
- **Opaque handle convention:** Treat `TYPE Game` fields as internal. Use the public `Game_*` procedures below so invariants (`colHeights`, `moveHistory`, `winner`, `winMarked`, `boardWidth`/`boardHeight`) stay consistent.
- **Expandable board dimensions:** Uses 1D column-major `_DYNAMIC` arrays (`columnIndex * boardHeight + rowIndex`) with `$UNSTABLE:TYPEFIELDS`, supporting arbitrary widths and heights (not limited to 7×6 or 127 columns).
- **Coordinate system:** Columns are `0` to `Game_GetBoardWidth(ctx) - 1` (left to right). Rows are `0` to `Game_GetBoardHeight(ctx) - 1`, where **`0` is the bottom row**.
- **O(1) runtime queries:** Column heights, move count, full-board detection, win state, play, and undo run in constant time.
- **Solver:** Iterative-deepening Negamax with alpha-beta pruning, incremental 4-axis win checks, center-first move ordering, TT-first move ordering, a lazily allocated 65,536-entry context-owned Zobrist transposition table (deterministic SplitMix64 keys, never modifies `RND`), ply-adjusted mate scores, and exact draw (`0`) scoring.

## Inclusion Order

```qb64
'$INCLUDE:'FourUpEngine.bi'
' ... your code ...
'$INCLUDE:'FourUpEngine.bm'
```

## Constants

| Constant | Type | Value | Meaning |
| --- | --- | --- | --- |
| `GAME_DEFAULT_WIDTH` | `LONG` | `7` | Default board width when `0` is passed to `Game_Initialize`. |
| `GAME_DEFAULT_HEIGHT` | `LONG` | `6` | Default board height when `0` is passed to `Game_Initialize`. |
| `GAME_DEFAULT_DEPTH` | `LONG` | `6` | Default solver search depth when `0` is passed. |
| `GAME_INVALID_MOVE` | `LONG` | `-1` | Sentinel returned for invalid move indices or when no legal move exists. |
| `GAME_PLAYER_NONE` | `_UNSIGNED _BYTE` | `0` | Empty cell / no winner. |
| `GAME_PLAYER_O` | `_UNSIGNED _BYTE` | `1` | First player (always starts after `Game_Reset` / `Game_Initialize`). |
| `GAME_PLAYER_X` | `_UNSIGNED _BYTE` | `2` | Second player. |
| `GAME_PLAYER_WIN_FLAG` | `_UNSIGNED _BYTE` | `4` | Bit flag OR'd onto winning discs by `Game_MarkWinningLine`. |
| `GAME_PLAYER_O_WIN` | `_UNSIGNED _BYTE` | `5` | Player O disc marked as part of a winning line. |
| `GAME_PLAYER_X_WIN` | `_UNSIGNED _BYTE` | `6` | Player X disc marked as part of a winning line. |

## Public Procedures

### Lifecycle

#### `Game_Initialize (ctx AS Game, boardWidth AS LONG, boardHeight AS LONG, depth AS LONG)`

Initializes board dimensions, solver depth, and resets the game state so `GAME_PLAYER_O` moves first. Passing `0` selects `GAME_DEFAULT_WIDTH`, `GAME_DEFAULT_HEIGHT`, or `GAME_DEFAULT_DEPTH`. Raises `_ERR_ILLEGAL_FUNCTION_CALL` if any argument is negative. Sets a single summary log message (`"Game board (W x H), depth D"`).

#### `Game_Reset (ctx AS Game)`

Clears the board, move history, move count, winner/mark flags, and solver diagnostics (`lastNodes`, `lastScore`, `lastPv`), and restores `GAME_PLAYER_O` as the starting player. If called on an uninitialized `Game` context, initializes default dimensions and depth first. The transposition table is retained when board dimensions remain unchanged (accelerating subsequent games).

### Configuration

#### `Game_GetSolverMaxDepth (ctx AS Game) AS LONG`

Returns the configured maximum search depth in plies.

#### `Game_SetSolverMaxDepth (ctx AS Game, depth AS LONG)`

Sets the maximum solver search depth in plies (`0` selects `GAME_DEFAULT_DEPTH`). Raises `_ERR_ILLEGAL_FUNCTION_CALL` if `depth < 0`.

### Board & State Queries

#### `Game_GetBoardWidth (ctx AS Game) AS LONG`

Returns the number of columns on the board.

#### `Game_GetBoardHeight (ctx AS Game) AS LONG`

Returns the number of rows on the board.

#### `Game_GetCell (ctx AS Game, columnIndex AS LONG, rowIndex AS LONG) AS _UNSIGNED _BYTE`

Returns the cell token at `(columnIndex, rowIndex)` (`GAME_PLAYER_NONE`, `GAME_PLAYER_O`, `GAME_PLAYER_X`, `GAME_PLAYER_O_WIN`, or `GAME_PLAYER_X_WIN`). Returns `GAME_PLAYER_NONE` if coordinates are out of range.

#### `Game_GetMoveCount (ctx AS Game) AS LONG`

Returns the number of moves played in the current game.

#### `Game_GetMoveAt (ctx AS Game, moveIndex AS LONG) AS LONG`

Returns the zero-based column index played at `moveIndex` (`0` to `Game_GetMoveCount(ctx) - 1`), or `GAME_INVALID_MOVE` (`-1`) if out of range.

#### `Game_GetPlayer (ctx AS Game) AS _UNSIGNED _BYTE`

Returns the player whose turn it is to move (`GAME_PLAYER_O` or `GAME_PLAYER_X`).

#### `Game_GetOpponent (player AS _UNSIGNED _BYTE) AS _UNSIGNED _BYTE`

Returns `GAME_PLAYER_X` for `GAME_PLAYER_O` and vice versa. Raises `_ERR_ILLEGAL_FUNCTION_CALL` for any other value.

#### `Game_IsValidMove (ctx AS Game, columnIndex AS LONG) AS _BYTE`

Returns `_TRUE` if the game is not over, `0 <= columnIndex < Game_GetBoardWidth(ctx)`, and the column is not full; otherwise `_FALSE`.

#### `Game_IsBoardFull (ctx AS Game) AS _BYTE`

Returns `_TRUE` if all cells on the board are occupied, otherwise `_FALSE`.

#### `Game_IsGameOver (ctx AS Game) AS _BYTE`

Returns `_TRUE` if a winner has been detected or the board is full, otherwise `_FALSE`.

#### `Game_GetWinner (ctx AS Game) AS _UNSIGNED _BYTE`

Returns `GAME_PLAYER_O`, `GAME_PLAYER_X`, or `GAME_PLAYER_NONE` in O(1) time without mutating the board.

### Gameplay

#### `Game_PlayMove (ctx AS Game, columnIndex AS LONG) AS _BYTE`

Drops a disc for the current player into `columnIndex`, updates `winner` incrementally, and switches turns. Returns `_TRUE` if applied, or `_FALSE` if the game is over or the column is invalid/full.

#### `Game_UndoMove (ctx AS Game)`

Undoes the most recent move, clears any `GAME_PLAYER_WIN_FLAG` marks if the winning line had been marked, resets `winner` to `GAME_PLAYER_NONE`, and restores the previous player. Safe no-op when `Game_GetMoveCount(ctx) = 0`.

#### `Game_MarkWinningLine (ctx AS Game) AS _BYTE`

Marks all contiguous discs along every winning axis passing through the final winning move using `GAME_PLAYER_WIN_FLAG`. Returns `_TRUE` if a winner exists (idempotent when called again), otherwise `_FALSE`.

### Solver & Diagnostics

#### `Game_GetBestMove (ctx AS Game) AS LONG`

Returns the best zero-based column for the current player (`Game_GetPlayer(ctx)`), or `GAME_INVALID_MOVE` (`-1`) if the game is already over. Checks immediate 1-ply wins and 1-ply blocks first in center-first order, then runs iterative-deepening Negamax with the context's Zobrist transposition table. Never mutates board state, turn, or move history. Updates `lastNodes`, `lastScore`, `lastPv`, and `engineLog`.

#### `Game_GetLastNodes (ctx AS Game) AS _UNSIGNED _INTEGER64`

Returns the total number of search nodes visited by the most recent `Game_GetBestMove` call.

#### `Game_GetLastScore (ctx AS Game) AS LONG`

Returns the root evaluation score from the searched player's perspective:

- Positive values favor the current player; negative values favor the opponent; `0` indicates an even position or draw.
- Forced wins/losses lie near `±(2147483647 - 256 - plies)`, so faster wins score strictly higher than slower wins and slower losses score strictly higher than faster losses.
- Note: an immediate 1-ply block returns before full search with `lastScore = 0` and a 1-move PV.

#### `Game_GetLastPV (ctx AS Game) AS STRING`

Returns the principal variation from the most recent `Game_GetBestMove` call as space-separated **1-based** column numbers (e.g., `"4 4 3 5"`).

#### `Game_GetEngineLog (ctx AS Game) AS STRING`

Returns and clears the latest single-slot status message produced by `Game_Initialize`, `Game_Reset`, `Game_SetSolverMaxDepth`, or `Game_GetBestMove`. Returns an empty string if no message is pending.

## Notes on Transposition Table & Memory

- Transposition table (`65,536` entries) and Zobrist key buffers are allocated lazily on the first `Game_GetBestMove` call for a context; passive `Game` instances do not allocate them.
- Changing board dimensions via `Game_Initialize` automatically rebuilds Zobrist keys and clears the transposition table on the next search.
- Because `Game_Reset` keeps the table when dimensions match, repeated games on the same context reuse cached evaluations safely.

## Minimal Usage Example

```qb64
OPTION _EXPLICIT
$CONSOLE:ONLY

'$INCLUDE:'FourUpEngine.bi'

DIM match AS Game
Game_Initialize match, 7, 6, 8

WHILE NOT Game_IsGameOver(match)
    DIM bestCol AS LONG
    bestCol = Game_GetBestMove(match)
    IF bestCol = GAME_INVALID_MOVE THEN EXIT WHILE
    IF NOT Game_PlayMove(match, bestCol) THEN EXIT WHILE
WEND

IF Game_GetWinner(match) <> GAME_PLAYER_NONE THEN
    IF Game_MarkWinningLine(match) THEN
        PRINT "Winner:"; Game_GetWinner(match); "in"; Game_GetMoveCount(match); "moves"
    END IF
ELSE
    PRINT "Draw!"
END IF

SYSTEM

'$INCLUDE:'FourUpEngine.bm'
```
