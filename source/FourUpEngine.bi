'-----------------------------------------------------------------------------------------------------------------------
' Four Up: Classic Connect 4 game engine
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

$IF VERSION < 4.8.1 THEN
    $ERROR 'This requires QB64-PE 4.8.1 or newer from https://github.com/QB64-Phoenix-Edition/QB64pe/releases/latest'
$END IF

$UNSTABLE:TYPEFIELDS

CONST GAME_DEFAULT_WIDTH& = 7&
CONST GAME_DEFAULT_HEIGHT& = 6&
CONST GAME_DEFAULT_DEPTH& = 6&
CONST GAME_INVALID_MOVE& = -1&
CONST GAME_PLAYER_NONE~%% = 0~%%
CONST GAME_PLAYER_O~%% = 1~%%
CONST GAME_PLAYER_X~%% = 2~%%
CONST GAME_PLAYER_WIN_FLAG~%% = 4~%%
CONST GAME_PLAYER_O_WIN~%% = GAME_PLAYER_O OR GAME_PLAYER_WIN_FLAG
CONST GAME_PLAYER_X_WIN~%% = GAME_PLAYER_X OR GAME_PLAYER_WIN_FLAG

' Opaque per-instance game context. Consumers should interact with Game only through the public API below.
TYPE Game
    player AS _UNSIGNED _BYTE
    winner AS _UNSIGNED _BYTE
    winMarked AS _BYTE
    boardWidth AS LONG
    boardHeight AS LONG
    maxCells AS LONG
    moveCount AS LONG
    solverMaxDepth AS LONG
    lastNodes AS _UNSIGNED _INTEGER64
    lastScore AS LONG
    lastPv AS STRING
    engineLog AS STRING
    ttBoardWidth AS LONG
    ttBoardHeight AS LONG
    _DYNAMIC board(0 TO 0) AS _UNSIGNED _BYTE
    _DYNAMIC colHeights(0 TO 0) AS LONG
    _DYNAMIC moveHistory(0 TO 0) AS LONG
    _DYNAMIC moveOrder(0 TO 0) AS LONG
    _DYNAMIC zobrist(0 TO 0) AS _UNSIGNED _INTEGER64
    _DYNAMIC ttKeys(0 TO 0) AS _UNSIGNED _INTEGER64
    _DYNAMIC ttScores(0 TO 0) AS LONG
    _DYNAMIC ttDepths(0 TO 0) AS LONG
    _DYNAMIC ttFlags(0 TO 0) AS _UNSIGNED _BYTE
    _DYNAMIC ttBestMoves(0 TO 0) AS LONG
END TYPE

''' @brief Initializes board dimensions, solver search depth, and starting state for a game instance.
''' @param ctx Game context instance to initialize.
''' @param boardWidth Number of columns (>= 1); 0 selects GAME_DEFAULT_WIDTH.
''' @param boardHeight Number of rows (>= 1); 0 selects GAME_DEFAULT_HEIGHT.
''' @param depth Solver search depth in plies (>= 1); 0 selects GAME_DEFAULT_DEPTH.
''' @note Raises _ERR_ILLEGAL_FUNCTION_CALL if any argument is negative.
DECLARE SUB Game_Initialize (ctx AS Game, boardWidth AS LONG, boardHeight AS LONG, depth AS LONG)

''' @brief Resets the board, move history, winner state, diagnostics, and starting player (GAME_PLAYER_O).
''' @param ctx Game context instance to reset.
DECLARE SUB Game_Reset (ctx AS Game)

''' @brief Gets the configured maximum search depth for the Negamax solver.
''' @param ctx Game context instance.
''' @return Search depth in plies.
DECLARE FUNCTION Game_GetSolverMaxDepth (ctx AS Game) AS LONG

''' @brief Sets the maximum search depth for the Negamax solver.
''' @param ctx Game context instance.
''' @param depth Search depth in plies (>= 1); 0 selects GAME_DEFAULT_DEPTH.
''' @note Raises _ERR_ILLEGAL_FUNCTION_CALL if depth is negative.
DECLARE SUB Game_SetSolverMaxDepth (ctx AS Game, depth AS LONG)

''' @brief Gets the number of columns on the game board.
''' @param ctx Game context instance.
''' @return Board width in columns.
DECLARE FUNCTION Game_GetBoardWidth (ctx AS Game) AS LONG

''' @brief Gets the number of rows on the game board.
''' @param ctx Game context instance.
''' @return Board height in rows.
DECLARE FUNCTION Game_GetBoardHeight (ctx AS Game) AS LONG

''' @brief Gets the cell value at the specified column and row.
''' @param ctx Game context instance.
''' @param columnIndex Zero-based column index.
''' @param rowIndex Zero-based row index (0 is the bottom row).
''' @return GAME_PLAYER_NONE, _O, _X, _O_WIN, or _X_WIN; returns GAME_PLAYER_NONE if out of range.
DECLARE FUNCTION Game_GetCell (ctx AS Game, columnIndex AS LONG, rowIndex AS LONG) AS _UNSIGNED _BYTE

''' @brief Gets the total number of moves played in the current game.
''' @param ctx Game context instance.
''' @return Number of moves played so far.
DECLARE FUNCTION Game_GetMoveCount (ctx AS Game) AS LONG

''' @brief Gets the zero-based column played at the specified move index.
''' @param ctx Game context instance.
''' @param moveIndex Zero-based move index (0 to Game_GetMoveCount(ctx) - 1).
''' @return Zero-based column index, or GAME_INVALID_MOVE if moveIndex is out of range.
DECLARE FUNCTION Game_GetMoveAt (ctx AS Game, moveIndex AS LONG) AS LONG

''' @brief Gets the player whose turn it is to move.
''' @param ctx Game context instance.
''' @return GAME_PLAYER_O or GAME_PLAYER_X.
DECLARE FUNCTION Game_GetPlayer (ctx AS Game) AS _UNSIGNED _BYTE

''' @brief Returns the opposing player constant for a given player.
''' @param player GAME_PLAYER_O or GAME_PLAYER_X.
''' @return The opposing player constant.
''' @note Raises _ERR_ILLEGAL_FUNCTION_CALL if player is not GAME_PLAYER_O or GAME_PLAYER_X.
DECLARE FUNCTION Game_GetOpponent (player AS _UNSIGNED _BYTE) AS _UNSIGNED _BYTE

''' @brief Checks whether a disc can legally be dropped into the specified column.
''' @param ctx Game context instance.
''' @param columnIndex Zero-based column index.
''' @return _TRUE if the game is not over, columnIndex is in range, and the column is not full; otherwise _FALSE.
DECLARE FUNCTION Game_IsValidMove (ctx AS Game, columnIndex AS LONG) AS _BYTE

''' @brief Checks whether every cell on the board is occupied.
''' @param ctx Game context instance.
''' @return _TRUE if all columns are full, otherwise _FALSE.
DECLARE FUNCTION Game_IsBoardFull (ctx AS Game) AS _BYTE

''' @brief Checks whether the game has ended in a win or a full-board draw.
''' @param ctx Game context instance.
''' @return _TRUE if a winner exists or the board is full, otherwise _FALSE.
DECLARE FUNCTION Game_IsGameOver (ctx AS Game) AS _BYTE

''' @brief Gets the winning player for the current game in O(1) time without mutating the board.
''' @param ctx Game context instance.
''' @return GAME_PLAYER_O, GAME_PLAYER_X, or GAME_PLAYER_NONE.
DECLARE FUNCTION Game_GetWinner (ctx AS Game) AS _UNSIGNED _BYTE

''' @brief Drops a disc for the current player into columnIndex, updates winner state, and switches turns.
''' @param ctx Game context instance.
''' @param columnIndex Zero-based column index.
''' @return _TRUE if the move was legal and applied, otherwise _FALSE.
DECLARE FUNCTION Game_PlayMove (ctx AS Game, columnIndex AS LONG) AS _BYTE

''' @brief Undoes the most recent move, clears any winning marks, and restores the previous player.
''' @param ctx Game context instance.
''' @note Has no effect when no moves have been played.
DECLARE SUB Game_UndoMove (ctx AS Game)

''' @brief Marks the winning alignment of discs on the board with GAME_PLAYER_WIN_FLAG.
''' @param ctx Game context instance.
''' @return _TRUE if a winning line was marked (or already marked), otherwise _FALSE.
''' @note Idempotent; calling Game_UndoMove removes the marks automatically.
DECLARE FUNCTION Game_MarkWinningLine (ctx AS Game) AS _BYTE

''' @brief Finds the best column for the current player using iterative-deepening Negamax with a transposition table.
''' @param ctx Game context instance.
''' @return Zero-based column index of the chosen move, or GAME_INVALID_MOVE if the game is already over.
''' @note Updates lastNodes, lastScore, lastPv, and engineLog without mutating board state.
DECLARE FUNCTION Game_GetBestMove (ctx AS Game) AS LONG

''' @brief Gets the number of search nodes visited by the most recent Game_GetBestMove call.
''' @param ctx Game context instance.
''' @return Total node count from the last search.
DECLARE FUNCTION Game_GetLastNodes (ctx AS Game) AS _UNSIGNED _INTEGER64

''' @brief Gets the root evaluation score produced by the most recent Game_GetBestMove call.
''' @param ctx Game context instance.
''' @return Evaluation score from the searched player's perspective.
DECLARE FUNCTION Game_GetLastScore (ctx AS Game) AS LONG

''' @brief Gets the principal variation line from the most recent Game_GetBestMove call.
''' @param ctx Game context instance.
''' @return Space-separated 1-based column sequence representing the principal variation.
DECLARE FUNCTION Game_GetLastPV (ctx AS Game) AS STRING

''' @brief Returns and clears the latest single-slot status message produced by the engine.
''' @param ctx Game context instance.
''' @return Latest log message, or an empty string if none is pending.
DECLARE FUNCTION Game_GetEngineLog (ctx AS Game) AS STRING
