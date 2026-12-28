'-----------------------------------------------------------------------------------------------------------------------
' Four Up: Classic Connect 4 game
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

$IF VERSION < 4.8.1 THEN
    $ERROR 'This requires QB64-PE 4.8.1 or newer from https://github.com/QB64-Phoenix-Edition/QB64pe/releases/latest'
$END IF

$UNSTABLE:TYPEFIELDS

CONST GAME_SOLVER_INFINITY& = 2147483647&
CONST GAME_SOLVER_DEFAULT_DEPTH~%% = 6~%%
CONST GAME_BOARD_DEFAULT_MAX_X~%% = 6~%%
CONST GAME_BOARD_DEFAULT_MAX_Y~%% = 5~%%
CONST GAME_BOARD_PLAYER_NONE~%% = 0~%%
CONST GAME_BOARD_PLAYER_O~%% = 1~%%
CONST GAME_BOARD_PLAYER_X~%% = 129~%%
CONST GAME_BOARD_PLAYER_WIN_OFFSET~%% = 64~%%
CONST GAME_BOARD_PLAYER_O_WIN~%% = GAME_BOARD_PLAYER_O + GAME_BOARD_PLAYER_WIN_OFFSET
CONST GAME_BOARD_PLAYER_X_WIN~%% = GAME_BOARD_PLAYER_X + GAME_BOARD_PLAYER_WIN_OFFSET

TYPE Game
    player AS _UNSIGNED _BYTE ' the current player (to play)
    moveHistory AS STRING ' the move history (player 1: 1, 2, 3...; player 2: 129, 130, 131...)
    moves AS _UNSIGNED INTEGER ' total number of moves played
    boardMaxX AS _UNSIGNED _BYTE
    boardMaxY AS _UNSIGNED _BYTE
    solverMaxDepth AS _UNSIGNED _BYTE
    engineLog AS STRING
    lastNodes AS _UNSIGNED _INTEGER64 ' nodes visited in the last Game_GetBestMove call
    lastScore AS LONG ' root score returned by the last Game_GetBestMove call
    lastPv AS STRING ' space-separated 1-based principal variation from the last search
    ttBoardMaxX AS _UNSIGNED _BYTE ' board width for which tt*/zobrist were initialized
    ttBoardMaxY AS _UNSIGNED _BYTE ' board height for which tt*/zobrist were initialized
    _DYNAMIC board(0 TO 0) AS _UNSIGNED _BYTE ' 1D column-major board: col * (boardMaxY + 1) + row
    _DYNAMIC colHeights(0 TO 0) AS LONG ' solver-local column disc counts
    _DYNAMIC moveOrder(0 TO 0) AS LONG ' solver center-first column ordering
    _DYNAMIC zobrist(0 TO 0) AS _UNSIGNED _INTEGER64 ' 1D Zobrist keys: [0..maxCells-1] O, [maxCells..2*maxCells-1] X
    _DYNAMIC ttKeys(0 TO 0) AS _UNSIGNED _INTEGER64 ' transposition table position keys
    _DYNAMIC ttScores(0 TO 0) AS LONG ' transposition table node scores
    _DYNAMIC ttDepths(0 TO 0) AS _UNSIGNED _BYTE ' transposition table search depths
    _DYNAMIC ttFlags(0 TO 0) AS _UNSIGNED _BYTE ' transposition table entry flags
    _DYNAMIC ttBestMoves(0 TO 0) AS _UNSIGNED _BYTE ' transposition table best moves
END TYPE

''' @brief Resets the game board, move state, solver buffers, and starting player for a fresh game.
''' @param ctx Game context instance to reset.
DECLARE SUB Game_Reset (ctx AS Game)

''' @brief Returns and clears the pending log message produced by the engine.
''' @param ctx Game context instance.
''' @return The latest engine log message, or an empty string if none is pending.
DECLARE FUNCTION Game_GetEngineLog (ctx AS Game) AS STRING

''' @brief Gets the maximum search depth configured for the Negamax solver.
''' @param ctx Game context instance.
''' @return The solver maximum depth in plies.
DECLARE FUNCTION Game_GetSolverMaxDepth (ctx AS Game) AS _UNSIGNED _BYTE

''' @brief Sets the maximum search depth for the Negamax solver.
''' @param ctx Game context instance.
''' @param depth Search depth in plies; 0 selects GAME_SOLVER_DEFAULT_DEPTH.
DECLARE SUB Game_SetSolverMaxDepth (ctx AS Game, depth AS _UNSIGNED _BYTE)

''' @brief Initializes the game board dimensions, solver depth, and starting player.
''' @param ctx Game context instance to initialize.
''' @param boardWidth Number of columns (1 to 127); 0 selects GAME_BOARD_DEFAULT_MAX_X + 1.
''' @param boardHeight Number of rows (1 to 255); 0 selects GAME_BOARD_DEFAULT_MAX_Y + 1.
''' @param depth Search depth in plies; 0 selects GAME_SOLVER_DEFAULT_DEPTH.
''' @note Raises _ERR_ILLEGAL_FUNCTION_CALL if boardWidth exceeds 127.
DECLARE SUB Game_Initialize (ctx AS Game, boardWidth AS _UNSIGNED _BYTE, boardHeight AS _UNSIGNED _BYTE, depth AS _UNSIGNED _BYTE)

''' @brief Gets the number of columns on the game board.
''' @param ctx Game context instance.
''' @return Board width in columns.
DECLARE FUNCTION Game_GetBoardWidth (ctx AS Game) AS _UNSIGNED _BYTE

''' @brief Gets the number of rows on the game board.
''' @param ctx Game context instance.
''' @return Board height in rows.
DECLARE FUNCTION Game_GetBoardHeight (ctx AS Game) AS _UNSIGNED _BYTE

''' @brief Gets the cell value at the specified column and row.
''' @param ctx Game context instance.
''' @param columnIndex Zero-based column index.
''' @param rowIndex Zero-based row index (0 is the bottom row).
''' @return GAME_BOARD_PLAYER_NONE, _O, _X, _O_WIN, or _X_WIN; returns GAME_BOARD_PLAYER_NONE if out of range.
DECLARE FUNCTION Game_GetCell (ctx AS Game, columnIndex AS _UNSIGNED _BYTE, rowIndex AS _UNSIGNED _BYTE) AS _UNSIGNED _BYTE

''' @brief Gets the encoded move history string for the current game.
''' @param ctx Game context instance.
''' @return Raw move history bytes (one byte per played move).
DECLARE FUNCTION Game_GetMoveHistory (ctx AS Game) AS STRING

''' @brief Gets the total number of moves played in the current game.
''' @param ctx Game context instance.
''' @return The number of moves played so far.
DECLARE FUNCTION Game_GetMoves (ctx AS Game) AS _UNSIGNED INTEGER

''' @brief Checks whether a disc can be dropped into the specified column.
''' @param ctx Game context instance.
''' @param columnIndex Zero-based column index.
''' @return _TRUE if the column is in range and its top cell is empty, otherwise _FALSE.
DECLARE FUNCTION Game_IsValidMove (ctx AS Game, columnIndex AS _UNSIGNED _BYTE) AS _BYTE

''' @brief Checks whether all columns on the board are completely filled.
''' @param ctx Game context instance.
''' @return _TRUE if the board has no empty top cells, otherwise _FALSE.
DECLARE FUNCTION Game_IsBoardFull (ctx AS Game) AS _BYTE

''' @brief Finds the winning player if four consecutive discs align.
''' @param ctx Game context instance.
''' @param markSpots _TRUE to mark the four winning cells with GAME_BOARD_PLAYER_WIN_OFFSET, otherwise _FALSE.
''' @return GAME_BOARD_PLAYER_O, GAME_BOARD_PLAYER_X, or GAME_BOARD_PLAYER_NONE.
''' @note Idempotent when called again after winning cells have already been marked.
DECLARE FUNCTION Game_GetWinner (ctx AS Game, markSpots AS _BYTE) AS _UNSIGNED _BYTE

''' @brief Drops a disc for the current player into the specified column and switches turns.
''' @param ctx Game context instance.
''' @param columnIndex Zero-based column index.
''' @return _TRUE if the move was valid and applied, otherwise _FALSE.
DECLARE FUNCTION Game_PlayMove (ctx AS Game, columnIndex AS _UNSIGNED _BYTE) AS _BYTE

''' @brief Undoes the most recent move and switches back to the previous player.
''' @param ctx Game context instance.
''' @note Has no effect when no moves have been played.
DECLARE SUB Game_UndoMove (ctx AS Game)

''' @brief Gets the player whose turn it is to move.
''' @param ctx Game context instance.
''' @return GAME_BOARD_PLAYER_O or GAME_BOARD_PLAYER_X.
DECLARE FUNCTION Game_GetPlayer (ctx AS Game) AS _UNSIGNED _BYTE

''' @brief Returns the opposing player identifier for a given player.
''' @param player GAME_BOARD_PLAYER_O or GAME_BOARD_PLAYER_X.
''' @return The opposing player constant.
''' @note Raises _ERR_INTERNAL_ERROR if player is not a valid player constant.
DECLARE FUNCTION Game_GetOpponent (player AS _UNSIGNED _BYTE) AS _UNSIGNED _BYTE

''' @brief Finds the best column for the given player using iterative-deepening Negamax with a transposition table.
''' @param ctx Game context instance.
''' @param player Player to evaluate (GAME_BOARD_PLAYER_O or GAME_BOARD_PLAYER_X).
''' @return Zero-based column index of the chosen move.
''' @note Updates ctx.engineLog, ctx.lastNodes, ctx.lastScore, and ctx.lastPv.
DECLARE FUNCTION Game_GetBestMove (ctx AS Game, player AS _UNSIGNED _BYTE) AS _UNSIGNED _BYTE

''' @brief Gets the number of search nodes visited by the most recent Game_GetBestMove call.
''' @param ctx Game context instance.
''' @return Total node count from the last search.
DECLARE FUNCTION Game_GetLastNodes (ctx AS Game) AS _UNSIGNED _INTEGER64

''' @brief Gets the root evaluation score produced by the most recent Game_GetBestMove call.
''' @param ctx Game context instance.
''' @return Score from the perspective of the searched player.
DECLARE FUNCTION Game_GetLastScore (ctx AS Game) AS LONG

''' @brief Gets the principal variation line from the most recent Game_GetBestMove call.
''' @param ctx Game context instance.
''' @return Space-separated 1-based column sequence representing the principal variation.
DECLARE FUNCTION Game_GetLastPV (ctx AS Game) AS STRING
