'-----------------------------------------------------------------------------------------------------------------------
' Four Up: Classic Connect 4 game
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

$IF VERSION < 4.8.1 THEN
    $ERROR 'This requires QB64-PE 4.8.1 or newer from https://github.com/QB64-Phoenix-Edition/QB64pe/releases/latest'
$END IF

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
END TYPE

' This holds the state of the game
DIM Game_State AS Game
' This array is the actual game board where (0, 0) is the left-bottom position
REDIM Game_Board(0 TO 0, 0 TO 0) AS _UNSIGNED _BYTE

''' @brief Resets the game board, move state, and starting player for a fresh game.
DECLARE SUB Game_Reset ()

''' @brief Returns and clears the pending log message produced by the engine.
''' @return The latest engine log message, or an empty string if none is pending.
DECLARE FUNCTION Game_GetEngineLog () AS STRING

''' @brief Gets the maximum search depth configured for the Negamax solver.
''' @return The solver maximum depth in plies.
DECLARE FUNCTION Game_GetSolverMaxDepth () AS _UNSIGNED _BYTE

''' @brief Sets the maximum search depth for the Negamax solver.
''' @param depth Search depth in plies; 0 selects GAME_SOLVER_DEFAULT_DEPTH.
DECLARE SUB Game_SetSolverMaxDepth (depth AS _UNSIGNED _BYTE)

''' @brief Initializes the game board dimensions, solver depth, and starting player.
''' @param boardWidth Number of columns (1 to 127); 0 selects GAME_BOARD_DEFAULT_MAX_X + 1.
''' @param boardHeight Number of rows (1 to 255); 0 selects GAME_BOARD_DEFAULT_MAX_Y + 1.
''' @param depth Search depth in plies; 0 selects GAME_SOLVER_DEFAULT_DEPTH.
''' @note Raises _ERR_ILLEGAL_FUNCTION_CALL if boardWidth exceeds 127.
DECLARE SUB Game_Initialize (boardWidth AS _UNSIGNED _BYTE, boardHeight AS _UNSIGNED _BYTE, depth AS _UNSIGNED _BYTE)

''' @brief Gets the total number of moves played in the current game.
''' @return The number of moves played so far.
DECLARE FUNCTION Game_GetMoves () AS _UNSIGNED INTEGER

''' @brief Checks whether a disc can be dropped into the specified column.
''' @param columnIndex Zero-based column index.
''' @return _TRUE if the column is in range and its top cell is empty, otherwise _FALSE.
DECLARE FUNCTION Game_IsValidMove (columnIndex AS _UNSIGNED _BYTE) AS _BYTE

''' @brief Checks whether all columns on the board are completely filled.
''' @return _TRUE if the board has no empty top cells, otherwise _FALSE.
DECLARE FUNCTION Game_IsBoardFull () AS _BYTE

''' @brief Finds the winning player if four consecutive discs align.
''' @param markSpots _TRUE to mark the four winning cells with GAME_BOARD_PLAYER_WIN_OFFSET, otherwise _FALSE.
''' @return GAME_BOARD_PLAYER_O, GAME_BOARD_PLAYER_X, or GAME_BOARD_PLAYER_NONE.
''' @note Idempotent when called again after winning cells have already been marked.
DECLARE FUNCTION Game_GetWinner (markSpots AS _BYTE) AS _UNSIGNED _BYTE

''' @brief Drops a disc for the current player into the specified column and switches turns.
''' @param columnIndex Zero-based column index.
''' @return _TRUE if the move was valid and applied, otherwise _FALSE.
DECLARE FUNCTION Game_PlayMove (columnIndex AS _UNSIGNED _BYTE) AS _BYTE

''' @brief Undoes the most recent move and switches back to the previous player.
''' @note Has no effect when no moves have been played.
DECLARE SUB Game_UndoMove ()

''' @brief Gets the player whose turn it is to move.
''' @return GAME_BOARD_PLAYER_O or GAME_BOARD_PLAYER_X.
DECLARE FUNCTION Game_GetPlayer () AS _UNSIGNED _BYTE

''' @brief Returns the opposing player identifier for a given player.
''' @param player GAME_BOARD_PLAYER_O or GAME_BOARD_PLAYER_X.
''' @return The opposing player constant.
''' @note Raises _ERR_INTERNAL_ERROR if player is not a valid player constant.
DECLARE FUNCTION Game_GetOpponent (player AS _UNSIGNED _BYTE) AS _UNSIGNED _BYTE

''' @brief Finds the best column for the given player using Negamax with alpha-beta pruning.
''' @param player Player to evaluate (GAME_BOARD_PLAYER_O or GAME_BOARD_PLAYER_X).
''' @return Zero-based column index of the chosen move.
''' @note Records solver diagnostics in Game_State.engineLog.
DECLARE FUNCTION Game_GetBestMove (player AS _UNSIGNED _BYTE) AS _UNSIGNED _BYTE
