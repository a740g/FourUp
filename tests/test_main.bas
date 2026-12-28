'-----------------------------------------------------------------------------------------------------------------------
' Four Up: Unit tests and benchmarks for FourUpEngine
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$LET TEST_STRICT = TRUE
$LET TEST_CONSOLE_ONLY = TRUE

'$INCLUDE:'Catch.bi'
'$INCLUDE:'../FourUpEngine.bi'
'$INCLUDE:'../FourUpEngine.bm'

TEST_BEGIN_ALL

Test_InitializeAndReset
Test_CustomDimensionsAndDepth
Test_ValidMovesAndBounds
Test_PlayGravityAndUndo
Test_MultipleInstances
Test_Opponent
Test_WinHorizontal
Test_WinVertical
Test_WinDiagonalSlash
Test_WinDiagonalBackslash
Test_DrawAndFullBoard
Test_SmallBoardUnderFour
Test_SolverImmediateWinOverBlock
Test_SolverImmediateBlocks
Test_SolverForcedWinInThreePlies
Test_SolverMultiDepthConsistency
Test_SolverAvoidsImmediateLossTrap
Test_SolverBridgeFiveInARow
Test_SolverEdgeBoardSizes
Test_SolverForkDefenseAndDraw
Test_SolverDepthOneAndStateIntegrity
Test_SolverSelfPlayAndFullUndo
Test_BenchmarkDepth6Empty
Test_BenchmarkDepth7Empty
Test_BenchmarkDepth8Empty
Test_BenchmarkDepth8Midgame
Test_BenchmarkDepth9Empty
Test_BenchmarkDepth9Midgame
Test_BenchmarkDepth10Empty
Test_BenchmarkDepth10Midgame
Test_BenchmarkDepth11Empty
Test_BenchmarkDepth11Midgame
Test_BenchmarkDepth12Empty

TEST_END_ALL

''' @brief Prints a diagnostic line to stdout without console-width padding.
''' @param message Text line to write.
SUB Test_PrintDiag (message AS STRING)
    DECLARE LIBRARY
        SUB Test_PutS ALIAS "::puts" (message AS STRING)
    END DECLARE

    Test_PutS message + _CHR_NUL
END SUB

''' @brief Logs solver search statistics for a benchmark case.
''' @param label Short benchmark label.
''' @param ctx Game context instance after Game_GetBestMove.
''' @param moveCol Zero-based best move returned.
SUB Test_LogStats (label AS STRING, ctx AS Game, moveCol AS _UNSIGNED _BYTE)
    Test_PrintDiag "    " + label + ": move=" + _TOSTR$(moveCol + 1) + " score=" + _TOSTR$(Game_GetLastScore(ctx)) + " nodes=" + _TOSTR$(Game_GetLastNodes(ctx)) + " pv=[" + Game_GetLastPV(ctx) + "]"
END SUB

''' @brief Counts occupied cells currently stored on the board.
''' @param ctx Game context instance.
''' @return Total number of non-empty cells on the board.
FUNCTION Test_CountOccupiedCells (ctx AS Game) AS LONG
    DIM AS LONG columnIndex, rowIndex, boardWidth, boardHeight, count

    boardWidth = Game_GetBoardWidth(ctx)
    boardHeight = Game_GetBoardHeight(ctx)
    FOR columnIndex = 0 TO boardWidth - 1
        FOR rowIndex = 0 TO boardHeight - 1
            IF Game_GetCell(ctx, columnIndex, rowIndex) <> GAME_BOARD_PLAYER_NONE THEN count = count + 1
        NEXT rowIndex
    NEXT columnIndex

    Test_CountOccupiedCells = count
END FUNCTION

''' @brief Plays a sequence of comma-free digit column moves (0-9) via Game_PlayMove.
''' @param ctx Game context instance.
''' @param moveDigits String of zero-based single-digit column indices.
SUB Test_PlaySequence (ctx AS Game, moveDigits AS STRING)
    CONST TEST_ASC_ZERO& = ASC("0")

    DIM AS LONG index, digitValue

    FOR index = 1 TO LEN(moveDigits)
        digitValue = ASC(moveDigits, index) - TEST_ASC_ZERO
        TEST_REQUIRE Game_PlayMove(ctx, digitValue), "PlaySequence move " + _TOSTR$(index) + " col " + _TOSTR$(digitValue)
    NEXT index
END SUB

''' @brief Sets a single cell directly on ctx.board for white-box unit test setup.
''' @param ctx Game context instance.
''' @param columnIndex Zero-based column index.
''' @param rowIndex Zero-based row index.
''' @param player GAME_BOARD_PLAYER_O, GAME_BOARD_PLAYER_X, or GAME_BOARD_PLAYER_NONE.
SUB Test_SetCell (ctx AS Game, columnIndex AS _UNSIGNED _BYTE, rowIndex AS _UNSIGNED _BYTE, player AS _UNSIGNED _BYTE)
    ctx.board(columnIndex * Game_GetBoardHeight(ctx) + rowIndex) = player
END SUB

''' @brief Verifies default initialization, log clearing, and full state reset behavior.
SUB Test_InitializeAndReset ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Initialize defaults and reset"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 0, 0, 0
    TEST_CHECK Game_GetBoardWidth(ctx) = GAME_BOARD_DEFAULT_MAX_X + 1, "default board width"
    TEST_CHECK Game_GetBoardHeight(ctx) = GAME_BOARD_DEFAULT_MAX_Y + 1, "default board height"
    TEST_CHECK Game_GetCell(ctx, 7, 0) = GAME_BOARD_PLAYER_NONE, "out-of-range column returns NONE"
    TEST_CHECK Game_GetCell(ctx, 0, 6) = GAME_BOARD_PLAYER_NONE, "out-of-range row returns NONE"
    TEST_CHECK Game_GetSolverMaxDepth(ctx) = GAME_SOLVER_DEFAULT_DEPTH, "default solver depth"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_BOARD_PLAYER_O, "starting player is O"
    TEST_CHECK Game_GetMoves(ctx) = 0, "starting moves is 0"
    TEST_CHECK_FALSE Game_IsBoardFull(ctx), "empty board is not full"
    TEST_CHECK Game_GetWinner(ctx, _FALSE) = GAME_BOARD_PLAYER_NONE, "no initial winner"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 0, "board has no discs"

    DIM logText AS STRING
    logText = Game_GetEngineLog(ctx)
    TEST_CHECK LEN(logText) > 0, "engine log populated after init"
    TEST_CHECK LEN(Game_GetEngineLog(ctx)) = 0, "engine log cleared after read"

    ' Play one move so turn switches to X, then reset and ensure player returns to O.
    TEST_REQUIRE Game_PlayMove(ctx, 3), "play opening move"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_BOARD_PLAYER_X, "player switched to X"
    Game_Reset ctx
    TEST_CHECK Game_GetPlayer(ctx) = GAME_BOARD_PLAYER_O, "reset restores starting player O"
    TEST_CHECK Game_GetMoves(ctx) = 0, "reset clears move count"
    TEST_CHECK Game_GetLastNodes(ctx) = 0, "reset clears lastNodes"
    TEST_CHECK Game_GetLastScore(ctx) = 0, "reset clears lastScore"
    TEST_CHECK LEN(Game_GetLastPV(ctx)) = 0, "reset clears lastPV"
    TEST_CHECK LEN(Game_GetMoveHistory(ctx)) = 0, "reset clears move history"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 0, "reset clears board"
    TEST_CHECK Game_GetEngineLog(ctx) = "Game board (7 x 6) reset", "reset log message"

    TEST_CASE_END
END SUB

''' @brief Verifies custom dimensions and solver depth configuration.
SUB Test_CustomDimensionsAndDepth ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Initialize custom dimensions and depth"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 8, 5, 4
    TEST_CHECK Game_GetBoardWidth(ctx) = 8, "custom board width"
    TEST_CHECK Game_GetBoardHeight(ctx) = 5, "custom board height"
    TEST_CHECK Game_GetSolverMaxDepth(ctx) = 4, "custom solver depth"
    TEST_CHECK Game_GetEngineLog(ctx) = "Solver depth: 4", "depth log message"

    Game_SetSolverMaxDepth ctx, 0
    TEST_CHECK Game_GetSolverMaxDepth(ctx) = GAME_SOLVER_DEFAULT_DEPTH, "zero depth selects default"
    TEST_CHECK Game_GetEngineLog(ctx) = "Solver depth: " + _TOSTR$(GAME_SOLVER_DEFAULT_DEPTH), "default depth log message"

    TEST_CASE_END
END SUB

''' @brief Verifies valid-move checks for open, full, and out-of-range columns.
SUB Test_ValidMovesAndBounds ()
    DIM ctx AS Game
    DIM rowIndex AS LONG

    TEST_CASE_BEGIN "Valid moves and column bounds"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    TEST_CHECK Game_IsValidMove(ctx, 0), "column 0 valid on empty board"
    TEST_CHECK Game_IsValidMove(ctx, 6), "column 6 valid on empty board"
    TEST_CHECK_FALSE Game_IsValidMove(ctx, 7), "column 7 out of range"
    TEST_CHECK_FALSE Game_IsValidMove(ctx, 255), "column 255 out of range"

    FOR rowIndex = 0 TO 5
        TEST_REQUIRE Game_PlayMove(ctx, 2), "fill column 2 row " + _TOSTR$(rowIndex)
    NEXT rowIndex

    TEST_CHECK_FALSE Game_IsValidMove(ctx, 2), "full column 2 invalid"
    TEST_CHECK_FALSE Game_PlayMove(ctx, 2), "playing into full column fails"
    TEST_CHECK Game_GetMoves(ctx) = 6, "failed play does not increment moves"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_BOARD_PLAYER_O, "failed play does not switch turn"
    TEST_CHECK_FALSE Game_PlayMove(ctx, 7), "playing out of range fails"
    TEST_CHECK Game_GetMoves(ctx) = 6, "out-of-range play does not increment moves"

    TEST_CASE_END
END SUB

''' @brief Verifies disc gravity, alternating turns, move history, and undo symmetry.
SUB Test_PlayGravityAndUndo ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Play move, gravity, turns, and undo"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    TEST_REQUIRE Game_PlayMove(ctx, 3), "O plays col 3"
    TEST_REQUIRE Game_PlayMove(ctx, 3), "X plays col 3"
    TEST_REQUIRE Game_PlayMove(ctx, 3), "O plays col 3 again"

    TEST_CHECK Game_GetCell(ctx, 3, 0) = GAME_BOARD_PLAYER_O, "row 0 has O"
    TEST_CHECK Game_GetCell(ctx, 3, 1) = GAME_BOARD_PLAYER_X, "row 1 has X"
    TEST_CHECK Game_GetCell(ctx, 3, 2) = GAME_BOARD_PLAYER_O, "row 2 has O"
    TEST_CHECK Game_GetCell(ctx, 3, 3) = GAME_BOARD_PLAYER_NONE, "row 3 empty"
    TEST_CHECK Game_GetMoves(ctx) = 3, "3 moves recorded"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_BOARD_PLAYER_X, "turn is X"
    TEST_CHECK LEN(Game_GetMoveHistory(ctx)) = 3, "history length 3"

    Game_UndoMove ctx
    TEST_CHECK Game_GetCell(ctx, 3, 2) = GAME_BOARD_PLAYER_NONE, "undo removed top disc"
    TEST_CHECK Game_GetMoves(ctx) = 2, "moves decremented to 2"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_BOARD_PLAYER_O, "turn reverted to O"

    Game_UndoMove ctx
    Game_UndoMove ctx
    TEST_CHECK Game_GetMoves(ctx) = 0, "moves decremented to 0"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_BOARD_PLAYER_O, "turn back to O"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 0, "board empty after undoing all moves"

    ' Extra undo at 0 moves must be a safe no-op.
    Game_UndoMove ctx
    TEST_CHECK Game_GetMoves(ctx) = 0, "extra undo keeps moves at 0"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_BOARD_PLAYER_O, "extra undo keeps player O"

    TEST_CASE_END
END SUB

''' @brief Verifies multiple Game context instances remain fully isolated across interleaved operations.
SUB Test_MultipleInstances ()
    DIM games(0 TO 1) AS Game

    TEST_CASE_BEGIN "Multiple independent game instances"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize games(0), 7, 6, 4
    Game_Initialize games(1), 5, 4, 6

    TEST_CHECK Game_GetBoardWidth(games(0)) = 7 _ANDALSO Game_GetBoardHeight(games(0)) = 6, "instance 0 dimensions intact"
    TEST_CHECK Game_GetBoardWidth(games(1)) = 5 _ANDALSO Game_GetBoardHeight(games(1)) = 4, "instance 1 dimensions intact"
    TEST_CHECK Game_GetSolverMaxDepth(games(0)) = 4, "instance 0 depth intact"
    TEST_CHECK Game_GetSolverMaxDepth(games(1)) = 6, "instance 1 depth intact"

    ' Interleave moves and solver calls across both contexts.
    Test_PlaySequence games(0), "2036"
    Test_PlaySequence games(1), "012"

    TEST_CHECK Game_GetBestMove(games(0), GAME_BOARD_PLAYER_O) = 4, "instance 0 solver finds fork at col 4"
    TEST_CHECK Game_GetMoves(games(0)) = 4, "instance 0 moves unchanged"
    TEST_CHECK Game_GetMoves(games(1)) = 3, "instance 1 moves unaffected by instance 0"
    TEST_CHECK Game_GetPlayer(games(0)) = GAME_BOARD_PLAYER_O, "instance 0 turn is O"
    TEST_CHECK Game_GetPlayer(games(1)) = GAME_BOARD_PLAYER_X, "instance 1 turn is X"
    TEST_CHECK Game_GetCell(games(0), 3, 0) = GAME_BOARD_PLAYER_O, "instance 0 board intact"
    TEST_CHECK Game_GetCell(games(1), 3, 0) = GAME_BOARD_PLAYER_NONE, "instance 1 board isolated from instance 0"

    ' Resetting instance 0 must not alter instance 1.
    Game_Reset games(0)
    TEST_CHECK Game_GetMoves(games(0)) = 0, "instance 0 reset to 0 moves"
    TEST_CHECK Game_GetMoves(games(1)) = 3, "instance 1 still has 3 moves"
    TEST_CHECK Test_CountOccupiedCells(games(1)) = 3, "instance 1 board still has 3 discs"
    TEST_CHECK Game_GetEngineLog(games(0)) = "Game board (7 x 6) reset", "instance 0 log isolated"
    TEST_CHECK Game_GetEngineLog(games(1)) = "Solver depth: 6", "instance 1 log isolated"

    Game_UndoMove games(1)
    TEST_CHECK Game_GetMoves(games(1)) = 2, "instance 1 undo works independently"
    TEST_CHECK Game_GetPlayer(games(1)) = GAME_BOARD_PLAYER_O, "instance 1 turn reverted"

    TEST_CASE_END
END SUB

''' @brief Verifies Game_GetOpponent swaps player constants symmetrically.
SUB Test_Opponent ()
    TEST_CASE_BEGIN "Game_GetOpponent"
    IF TEST_ABORTED THEN EXIT SUB

    TEST_CHECK Game_GetOpponent(GAME_BOARD_PLAYER_O) = GAME_BOARD_PLAYER_X, "opponent of O is X"
    TEST_CHECK Game_GetOpponent(GAME_BOARD_PLAYER_X) = GAME_BOARD_PLAYER_O, "opponent of X is O"

    TEST_CASE_END
END SUB

''' @brief Verifies horizontal win detection, marking, and idempotent repeated queries.
SUB Test_WinHorizontal ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Win detection - horizontal"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    Test_SetCell ctx, 3, 5, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 4, 5, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 5, 5, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 6, 5, GAME_BOARD_PLAYER_O

    TEST_CHECK Game_GetWinner(ctx, _FALSE) = GAME_BOARD_PLAYER_O, "detects top-right horizontal O win"
    TEST_CHECK Game_GetCell(ctx, 3, 5) = GAME_BOARD_PLAYER_O, "markSpots false leaves cell unchanged"

    TEST_CHECK Game_GetWinner(ctx, _TRUE) = GAME_BOARD_PLAYER_O, "marks winning line and returns O"
    TEST_CHECK Game_GetCell(ctx, 3, 5) = GAME_BOARD_PLAYER_O_WIN, "col 3 marked"
    TEST_CHECK Game_GetCell(ctx, 4, 5) = GAME_BOARD_PLAYER_O_WIN, "col 4 marked"
    TEST_CHECK Game_GetCell(ctx, 5, 5) = GAME_BOARD_PLAYER_O_WIN, "col 5 marked"
    TEST_CHECK Game_GetCell(ctx, 6, 5) = GAME_BOARD_PLAYER_O_WIN, "col 6 marked"

    ' Repeated calls after marking must still report O and must not double-offset cells.
    TEST_CHECK Game_GetWinner(ctx, _FALSE) = GAME_BOARD_PLAYER_O, "repeat unmarked query still returns O"
    TEST_CHECK Game_GetWinner(ctx, _TRUE) = GAME_BOARD_PLAYER_O, "repeat marked query still returns O"
    TEST_CHECK Game_GetCell(ctx, 3, 5) = GAME_BOARD_PLAYER_O_WIN, "cell not double-offset"

    TEST_CASE_END
END SUB

''' @brief Verifies vertical win detection and spot marking.
SUB Test_WinVertical ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Win detection - vertical"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    Test_SetCell ctx, 0, 2, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 0, 3, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 0, 4, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 0, 5, GAME_BOARD_PLAYER_X

    TEST_CHECK Game_GetWinner(ctx, _TRUE) = GAME_BOARD_PLAYER_X, "detects left-edge vertical X win"
    TEST_CHECK Game_GetCell(ctx, 0, 2) = GAME_BOARD_PLAYER_X_WIN, "row 2 marked"
    TEST_CHECK Game_GetCell(ctx, 0, 3) = GAME_BOARD_PLAYER_X_WIN, "row 3 marked"
    TEST_CHECK Game_GetCell(ctx, 0, 4) = GAME_BOARD_PLAYER_X_WIN, "row 4 marked"
    TEST_CHECK Game_GetCell(ctx, 0, 5) = GAME_BOARD_PLAYER_X_WIN, "row 5 marked"
    TEST_CHECK Game_GetWinner(ctx, _FALSE) = GAME_BOARD_PLAYER_X, "repeat query still returns X"

    TEST_CASE_END
END SUB

''' @brief Verifies ascending diagonal (/) win detection and spot marking.
SUB Test_WinDiagonalSlash ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Win detection - diagonal /"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    Test_SetCell ctx, 3, 2, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 4, 3, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 5, 4, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 6, 5, GAME_BOARD_PLAYER_O

    TEST_CHECK Game_GetWinner(ctx, _TRUE) = GAME_BOARD_PLAYER_O, "detects / diagonal O win"
    TEST_CHECK Game_GetCell(ctx, 3, 2) = GAME_BOARD_PLAYER_O_WIN, "(3,2) marked"
    TEST_CHECK Game_GetCell(ctx, 4, 3) = GAME_BOARD_PLAYER_O_WIN, "(4,3) marked"
    TEST_CHECK Game_GetCell(ctx, 5, 4) = GAME_BOARD_PLAYER_O_WIN, "(5,4) marked"
    TEST_CHECK Game_GetCell(ctx, 6, 5) = GAME_BOARD_PLAYER_O_WIN, "(6,5) marked"

    TEST_CASE_END
END SUB

''' @brief Verifies descending diagonal (\) win detection and spot marking.
SUB Test_WinDiagonalBackslash ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Win detection - diagonal \"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    Test_SetCell ctx, 6, 0, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 5, 1, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 4, 2, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 3, 3, GAME_BOARD_PLAYER_X

    TEST_CHECK Game_GetWinner(ctx, _TRUE) = GAME_BOARD_PLAYER_X, "detects \ diagonal X win"
    TEST_CHECK Game_GetCell(ctx, 6, 0) = GAME_BOARD_PLAYER_X_WIN, "(6,0) marked"
    TEST_CHECK Game_GetCell(ctx, 5, 1) = GAME_BOARD_PLAYER_X_WIN, "(5,1) marked"
    TEST_CHECK Game_GetCell(ctx, 4, 2) = GAME_BOARD_PLAYER_X_WIN, "(4,2) marked"
    TEST_CHECK Game_GetCell(ctx, 3, 3) = GAME_BOARD_PLAYER_X_WIN, "(3,3) marked"

    TEST_CASE_END
END SUB

''' @brief Verifies full-board draw detection on a 4x4 board with no alignment of four.
SUB Test_DrawAndFullBoard ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Draw and full board detection"
    IF TEST_ABORTED THEN EXIT SUB

    ' Construct a 4x4 drawn board via legal moves:
    ' row 3: O X O X
    ' row 2: O X O X
    ' row 1: X O X O
    ' row 0: O X O X
    Game_Initialize ctx, 4, 4, 4
    Test_PlaySequence ctx, "0123103201232103"

    TEST_CHECK Game_GetMoves(ctx) = 16, "16 moves fill 4x4 board"
    TEST_CHECK Game_IsBoardFull(ctx), "board reports full"
    TEST_CHECK Game_GetWinner(ctx, _FALSE) = GAME_BOARD_PLAYER_NONE, "no winner on drawn board"
    TEST_CHECK_FALSE Game_IsValidMove(ctx, 0), "col 0 full"
    TEST_CHECK_FALSE Game_IsValidMove(ctx, 3), "col 3 full"

    TEST_CASE_END
END SUB

''' @brief Verifies boards smaller than 4 cells in width or height do not underflow or crash.
SUB Test_SmallBoardUnderFour ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Small board under 4x4"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 3, 3, 4
    WHILE NOT Game_IsBoardFull(ctx)
        moveCol = Game_GetBestMove(ctx, Game_GetPlayer(ctx))
        TEST_REQUIRE Game_IsValidMove(ctx, moveCol), "solver move valid on 3x3"
        TEST_REQUIRE Game_PlayMove(ctx, moveCol), "play move on 3x3"
        TEST_CHECK Game_GetWinner(ctx, _FALSE) = GAME_BOARD_PLAYER_NONE, "no winner possible on 3x3"
    WEND

    TEST_CHECK Game_GetMoves(ctx) = 9, "3x3 plays to 9-move draw"

    TEST_CASE_END
END SUB

''' @brief Verifies solver chooses an immediate winning move even when opponent also threatens a win.
SUB Test_SolverImmediateWinOverBlock ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - immediate win priority"
    IF TEST_ABORTED THEN EXIT SUB

    ' O has 3 vertically in col 0; X has 3 vertically in col 1. O to play must win in col 0.
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "010101"
    TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O) = 0, "O takes immediate win in col 0"
    ' Center-first order checks cols 3, 2, 4, 1, 5, 0 (6 nodes) and stops before col 6.
    TEST_CHECK Game_GetLastNodes(ctx) = 6, "immediate win checks center-first up to col 0 (6 nodes)"
    TEST_CHECK Game_GetLastScore(ctx) > GAME_SOLVER_INFINITY - 1024&, "immediate win sets mate score"
    TEST_CHECK Game_GetLastPV(ctx) = "1", "immediate win PV is col 1 (1-based)"
    TEST_CHECK Game_GetMoves(ctx) = 6, "solver did not alter move count"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 6, "solver did not alter board"

    TEST_CASE_END
END SUB

''' @brief Verifies solver blocks immediate threats in all four directions.
SUB Test_SolverImmediateBlocks ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - immediate blocks"
    IF TEST_ABORTED THEN EXIT SUB

    ' Horizontal threat: O has cols 0, 1, 2 on row 0; X must block col 3.
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "06162"
    TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_X) = 3, "blocks horizontal threat at col 3"

    ' Vertical threat: O has 3 stacked in col 2; X must block col 2.
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "20212"
    TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_X) = 2, "blocks vertical threat at col 2"

    ' Diagonal / threat built with gravity-supported discs:
    ' O at (0,0), (1,1), (2,2); col 3 has height 3 so (3,3) wins for O. X must block col 3.
    Game_Initialize ctx, 7, 6, 4
    Test_SetCell ctx, 0, 0, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 1, 0, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 1, 1, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 2, 0, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 2, 1, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 2, 2, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 3, 0, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 3, 1, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 3, 2, GAME_BOARD_PLAYER_X
    TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_X) = 3, "blocks / diagonal threat at col 3"

    ' Diagonal \ threat built with gravity-supported discs:
    ' O at (3,3), (4,2), (5,1); col 6 is empty so (6,0) wins for O. X must block col 6.
    Game_Initialize ctx, 7, 6, 4
    Test_SetCell ctx, 3, 0, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 3, 1, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 3, 2, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 3, 3, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 4, 0, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 4, 1, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 4, 2, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 5, 0, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 5, 1, GAME_BOARD_PLAYER_O
    TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_X) = 6, "blocks \ diagonal threat at col 6"

    TEST_CASE_END
END SUB

''' @brief Verifies solver creates an open-ended 3-in-a-row fork winning in 3 plies.
SUB Test_SolverForcedWinInThreePlies ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - forced win in 3 plies"
    IF TEST_ABORTED THEN EXIT SUB

    ' Row 0: X _ O O _ _ X
    ' Playing col 4 yields X _ O O O _ X (wins at both col 1 and col 5 next turn).
    ' Playing col 1 yields X O O O _ _ X (X blocks col 4, no fork).
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "2036"
    TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O) = 4, "O creates unblockable fork at col 4"

    TEST_CASE_END
END SUB

''' @brief Verifies solver consistently picks the forced 3-ply winning fork across depths 4 through 8.
SUB Test_SolverMultiDepthConsistency ()
    DIM ctx AS Game
    DIM depth AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Solver - multi-depth fork consistency"
    IF TEST_ABORTED THEN EXIT SUB

    FOR depth = 4 TO 8
        Game_Initialize ctx, 7, 6, depth
        Test_PlaySequence ctx, "2036"
        TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O) = 4, "depth " + _TOSTR$(depth) + " finds fork at col 4"
        TEST_CHECK Game_GetMoves(ctx) = 4, "depth " + _TOSTR$(depth) + " preserves move count"
    NEXT depth

    TEST_CASE_END
END SUB

''' @brief Verifies solver avoids gifting the opponent an immediate winning square above its own disc.
SUB Test_SolverAvoidsImmediateLossTrap ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - avoids gifting win above"
    IF TEST_ABORTED THEN EXIT SUB

    ' Board (row 2 down to row 0):
    ' row 2: X X X _
    ' row 1: X O X _
    ' row 0: O X O O
    ' Col 3 has height 1, so playing col 3 places O at (3,1) directly below X's winning square (3,2).
    Game_Initialize ctx, 7, 6, 4
    Test_SetCell ctx, 0, 0, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 0, 1, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 0, 2, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 1, 0, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 1, 1, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 1, 2, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 2, 0, GAME_BOARD_PLAYER_O
    Test_SetCell ctx, 2, 1, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 2, 2, GAME_BOARD_PLAYER_X
    Test_SetCell ctx, 3, 0, GAME_BOARD_PLAYER_O
    DIM oMove AS _UNSIGNED _BYTE
    oMove = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK oMove <> 3, "O avoids playing under X's winning square at (3,2)"
    TEST_CHECK Game_IsValidMove(ctx, oMove), "chosen move is valid"

    TEST_CASE_END
END SUB

''' @brief Verifies incremental win detection catches a bridging move that creates five in a row.
SUB Test_SolverBridgeFiveInARow ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - bridge five in a row"
    IF TEST_ABORTED THEN EXIT SUB

    ' O at cols 0, 1, 3, 4 on row 0; col 2 completes a 5-in-a-row win for O.
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "06163646"
    TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O) = 2, "O bridges five in a row at col 2"
    TEST_REQUIRE Game_PlayMove(ctx, 2), "O plays bridging move"
    TEST_CHECK Game_GetWinner(ctx, _FALSE) = GAME_BOARD_PLAYER_O, "board reports O winner"

    TEST_CASE_END
END SUB

''' @brief Verifies solver handles 1x1, even-width (6x5), and bypassed solverMaxDepth = 0 safely.
SUB Test_SolverEdgeBoardSizes ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - edge board sizes and zero depth"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 1, 1, 4
    TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O) = 0, "1x1 returns col 0"
    TEST_REQUIRE Game_PlayMove(ctx, 0), "1x1 move applied"
    TEST_CHECK Game_IsBoardFull(ctx), "1x1 board is full"

    Game_Initialize ctx, 6, 5, 4
    TEST_CHECK Game_IsValidMove(ctx, Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)), "even-width 6x5 returns valid move"

    ' Bypass Game_SetSolverMaxDepth to ensure 0 does not underflow _UNSIGNED _BYTE.
    ctx.solverMaxDepth = 0
    TEST_CHECK Game_IsValidMove(ctx, Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)), "bypassed depth 0 does not underflow"

    TEST_CASE_END
END SUB

''' @brief Verifies solver blocks an opponent's 3-ply fork and finishes a drawn 4x4 endgame.
SUB Test_SolverForkDefenseAndDraw ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - fork defense and draw endgame"
    IF TEST_ABORTED THEN EXIT SUB

    ' Row 0: X _ O O _ _ X (X to move).
    ' Any move other than col 1 or col 4 lets O play col 4 and force a win in 3 plies.
    Game_Initialize ctx, 7, 6, 5
    Test_PlaySequence ctx, "2036"
    DIM xMove AS _UNSIGNED _BYTE
    xMove = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_X)
    TEST_CHECK (xMove = 1 _ORELSE xMove = 4), "X blocks O's 3-ply fork at col 1 or 4"

    ' Near-full 4x4 board (14 moves played, top cells in cols 0 and 3 remain empty).
    ' Col 3 completes O's / diagonal (0,0)-(1,1)-(2,2)-(3,3); col 0 leads to a draw.
    Game_Initialize ctx, 4, 4, 6
    Test_PlaySequence ctx, "01231032012321"
    TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O) = 3, "O takes winning diagonal in col 3"

    ' Verify exact draw continuation when O plays col 0 first: only col 3 remains for X -> draw.
    TEST_REQUIRE Game_PlayMove(ctx, 0), "O plays drawing move col 0"
    TEST_CHECK Game_GetBestMove(ctx, GAME_BOARD_PLAYER_X) = 3, "X plays only remaining move col 3"
    TEST_REQUIRE Game_PlayMove(ctx, 3), "X finishes endgame"
    TEST_CHECK Game_IsBoardFull(ctx), "board reaches full draw"
    TEST_CHECK Game_GetWinner(ctx, _FALSE) = GAME_BOARD_PLAYER_NONE, "endgame finishes as draw"

    TEST_CASE_END
END SUB

''' @brief Verifies depth 1, empty-board opening preference, and non-mutation of state.
SUB Test_SolverDepthOneAndStateIntegrity ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - depth 1 and state integrity"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 1
    DIM historyBefore AS STRING
    historyBefore = Game_GetMoveHistory(ctx)
    DIM bestMove AS _UNSIGNED _BYTE
    bestMove = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, bestMove), "depth 1 returns valid move"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_BOARD_PLAYER_O, "player unchanged after solver"
    TEST_CHECK Game_GetMoves(ctx) = 0, "moves unchanged after solver"
    TEST_CHECK Game_GetMoveHistory(ctx) = historyBefore, "history unchanged after solver"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 0, "board empty after solver"

    Game_Initialize ctx, 7, 6, 6
    bestMove = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK bestMove = 3, "empty 7x6 opening prefers center column 3"

    TEST_CASE_END
END SUB

''' @brief Plays a deterministic self-play game and verifies full undo restores the initial state.
SUB Test_SolverSelfPlayAndFullUndo ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE
    DIM AS LONG stepIndex, totalMoves

    TEST_CASE_BEGIN "Solver self-play and full undo"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 5, 4, 4

    WHILE Game_GetWinner(ctx, _FALSE) = GAME_BOARD_PLAYER_NONE _ANDALSO NOT Game_IsBoardFull(ctx)
        moveCol = Game_GetBestMove(ctx, Game_GetPlayer(ctx))
        TEST_REQUIRE Game_IsValidMove(ctx, moveCol), "self-play move valid"
        TEST_REQUIRE Game_PlayMove(ctx, moveCol), "self-play move applied"
    WEND

    totalMoves = Game_GetMoves(ctx)
    TEST_CHECK totalMoves = Test_CountOccupiedCells(ctx), "move count matches occupied cells"
    TEST_CHECK Game_GetWinner(ctx, _FALSE) <> GAME_BOARD_PLAYER_NONE _ORELSE Game_IsBoardFull(ctx), "game reached terminal state"

    FOR stepIndex = 1 TO totalMoves
        Game_UndoMove ctx
    NEXT stepIndex

    TEST_CHECK Game_GetMoves(ctx) = 0, "all moves undone"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_BOARD_PLAYER_O, "starting player restored"
    TEST_CHECK LEN(Game_GetMoveHistory(ctx)) = 0, "move history empty"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 0, "board completely cleared"

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-6 search from an empty 7x6 board.
SUB Test_BenchmarkDepth6Empty ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 6 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 6
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    TEST_CHECK Game_GetLastNodes(ctx) > 0, "node counter populated"
    TEST_CHECK LEN(Game_GetLastPV(ctx)) > 0, "PV populated"
    Test_LogStats "d6-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-7 search from an empty 7x6 board.
SUB Test_BenchmarkDepth7Empty ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 7 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 7
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d7-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-8 search from an empty 7x6 board.
SUB Test_BenchmarkDepth8Empty ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 8 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 8
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d8-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-8 search from a balanced midgame 7x6 position with no 1-ply win/block.
SUB Test_BenchmarkDepth8Midgame ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 8 midgame 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 8
    Test_PlaySequence ctx, "33245016"
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d8-midgame", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-9 search from an empty 7x6 board.
SUB Test_BenchmarkDepth9Empty ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 9 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 9
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d9-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-9 search from a balanced midgame 7x6 position with no 1-ply win/block.
SUB Test_BenchmarkDepth9Midgame ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 9 midgame 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 9
    Test_PlaySequence ctx, "33245016"
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d9-midgame", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-10 search from an empty 7x6 board.
SUB Test_BenchmarkDepth10Empty ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 10 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 10
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d10-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-10 search from a balanced midgame 7x6 position with no 1-ply win/block.
SUB Test_BenchmarkDepth10Midgame ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 10 midgame 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 10
    Test_PlaySequence ctx, "33245016"
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d10-midgame", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-11 search from an empty 7x6 board.
SUB Test_BenchmarkDepth11Empty ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 11 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 11
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d11-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-11 search from a balanced midgame 7x6 position with no 1-ply win/block.
SUB Test_BenchmarkDepth11Midgame ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 11 midgame 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 11
    Test_PlaySequence ctx, "33245016"
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d11-midgame", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-12 search from an empty 7x6 board.
SUB Test_BenchmarkDepth12Empty ()
    DIM ctx AS Game
    DIM moveCol AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Benchmark - depth 12 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 12
    moveCol = Game_GetBestMove(ctx, GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d12-empty", ctx, moveCol

    TEST_CASE_END
END SUB
