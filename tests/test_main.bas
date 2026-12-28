'-----------------------------------------------------------------------------------------------------------------------
' Four Up: Black-box unit tests and benchmarks for FourUpEngine
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$LET TEST_STRICT = TRUE
$LET TEST_CONSOLE_ONLY = TRUE

'$INCLUDE:'Catch.bi'
'$INCLUDE:'../source/FourUpEngine.bi'
'$INCLUDE:'../source/FourUpEngine.bm'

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
Test_UndoAfterMarkedWin
Test_DrawAndFullBoard
Test_SmallAndWideBoards
Test_SolverImmediateWinOverBlock
Test_SolverImmediateBlocks
Test_SolverForcedWinInThreePlies
Test_SolverMultiDepthConsistency
Test_SolverAvoidsImmediateLossTrap
Test_SolverBridgeFiveInARow
Test_SolverEdgeCasesAndGameOver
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
SUB Test_LogStats (label AS STRING, ctx AS Game, moveCol AS LONG)
    Test_PrintDiag "    " + label + ": move=" + _TOSTR$(moveCol + 1) + " score=" + _TOSTR$(Game_GetLastScore(ctx)) + " nodes=" + _TOSTR$(Game_GetLastNodes(ctx)) + " pv=[" + Game_GetLastPV(ctx) + "]"
END SUB

''' @brief Counts occupied cells currently stored on the board via the public API.
''' @param ctx Game context instance.
''' @return Total number of non-empty cells on the board.
FUNCTION Test_CountOccupiedCells (ctx AS Game) AS LONG
    DIM AS LONG boardHeight, boardWidth, columnIndex, count, rowIndex

    boardWidth = Game_GetBoardWidth(ctx)
    boardHeight = Game_GetBoardHeight(ctx)
    FOR columnIndex = 0 TO boardWidth - 1
        FOR rowIndex = 0 TO boardHeight - 1
            IF Game_GetCell(ctx, columnIndex, rowIndex) <> GAME_PLAYER_NONE THEN count = count + 1
        NEXT rowIndex
    NEXT columnIndex

    Test_CountOccupiedCells = count
END FUNCTION

''' @brief Plays a sequence of single-digit zero-based column moves via Game_PlayMove.
''' @param ctx Game context instance.
''' @param moveDigits String of zero-based single-digit column indices.
SUB Test_PlaySequence (ctx AS Game, moveDigits AS STRING)
    CONST TEST_ASC_ZERO& = ASC("0")

    DIM AS LONG digitValue, index

    FOR index = 1 TO LEN(moveDigits)
        digitValue = ASC(moveDigits, index) - TEST_ASC_ZERO
        TEST_REQUIRE Game_PlayMove(ctx, digitValue), "PlaySequence move " + _TOSTR$(index) + " col " + _TOSTR$(digitValue)
    NEXT index
END SUB

''' @brief Verifies default initialization, log clearing, bounds-checked getters, and full reset behavior.
SUB Test_InitializeAndReset ()
    DIM ctx AS Game
    DIM logText AS STRING

    TEST_CASE_BEGIN "Initialize defaults and reset"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 0, 0, 0
    TEST_CHECK Game_GetBoardWidth(ctx) = GAME_DEFAULT_WIDTH, "default board width"
    TEST_CHECK Game_GetBoardHeight(ctx) = GAME_DEFAULT_HEIGHT, "default board height"
    TEST_CHECK Game_GetSolverMaxDepth(ctx) = GAME_DEFAULT_DEPTH, "default solver depth"
    TEST_CHECK Game_GetCell(ctx, -1, 0) = GAME_PLAYER_NONE, "negative column returns NONE"
    TEST_CHECK Game_GetCell(ctx, 7, 0) = GAME_PLAYER_NONE, "out-of-range column returns NONE"
    TEST_CHECK Game_GetCell(ctx, 0, -1) = GAME_PLAYER_NONE, "negative row returns NONE"
    TEST_CHECK Game_GetCell(ctx, 0, 6) = GAME_PLAYER_NONE, "out-of-range row returns NONE"
    TEST_CHECK Game_GetMoveAt(ctx, 0) = GAME_INVALID_MOVE, "empty move history returns GAME_INVALID_MOVE"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_O, "starting player is O"
    TEST_CHECK Game_GetMoveCount(ctx) = 0, "starting move count is 0"
    TEST_CHECK_FALSE Game_IsBoardFull(ctx), "empty board is not full"
    TEST_CHECK_FALSE Game_IsGameOver(ctx), "new game is not over"
    TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_NONE, "no initial winner"
    TEST_CHECK_FALSE Game_MarkWinningLine(ctx), "MarkWinningLine returns false without winner"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 0, "board has no discs"

    logText = Game_GetEngineLog(ctx)
    TEST_CHECK logText = "Game board (7 x 6), depth 6", "init log message"
    TEST_CHECK LEN(Game_GetEngineLog(ctx)) = 0, "engine log cleared after read"

    ' Play one move so turn switches to X, then reset and ensure player returns to O.
    TEST_REQUIRE Game_PlayMove(ctx, 3), "play opening move"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_X, "player switched to X"
    Game_Reset ctx
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_O, "reset restores starting player O"
    TEST_CHECK Game_GetMoveCount(ctx) = 0, "reset clears move count"
    TEST_CHECK Game_GetLastNodes(ctx) = 0, "reset clears lastNodes"
    TEST_CHECK Game_GetLastScore(ctx) = 0, "reset clears lastScore"
    TEST_CHECK LEN(Game_GetLastPV(ctx)) = 0, "reset clears lastPV"
    TEST_CHECK Game_GetMoveAt(ctx, 0) = GAME_INVALID_MOVE, "reset clears move history"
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
    TEST_CHECK Game_GetEngineLog(ctx) = "Game board (8 x 5), depth 4", "custom init log message"

    Game_SetSolverMaxDepth ctx, 0
    TEST_CHECK Game_GetSolverMaxDepth(ctx) = GAME_DEFAULT_DEPTH, "zero depth selects default"
    TEST_CHECK Game_GetEngineLog(ctx) = "Solver depth: " + _TOSTR$(GAME_DEFAULT_DEPTH), "default depth log message"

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
    TEST_CHECK_FALSE Game_IsValidMove(ctx, -1), "column -1 out of range"
    TEST_CHECK_FALSE Game_IsValidMove(ctx, 7), "column 7 out of range"
    TEST_CHECK_FALSE Game_IsValidMove(ctx, 255), "column 255 out of range"

    FOR rowIndex = 0 TO 5
        TEST_REQUIRE Game_PlayMove(ctx, 2), "fill column 2 row " + _TOSTR$(rowIndex)
    NEXT rowIndex

    TEST_CHECK_FALSE Game_IsValidMove(ctx, 2), "full column 2 invalid"
    TEST_CHECK_FALSE Game_PlayMove(ctx, 2), "playing into full column fails"
    TEST_CHECK Game_GetMoveCount(ctx) = 6, "failed play does not increment moves"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_O, "failed play does not switch turn"
    TEST_CHECK_FALSE Game_PlayMove(ctx, 7), "playing out of range fails"
    TEST_CHECK Game_GetMoveCount(ctx) = 6, "out-of-range play does not increment moves"

    TEST_CASE_END
END SUB

''' @brief Verifies disc gravity, alternating turns, move history, and undo symmetry.
SUB Test_PlayGravityAndUndo ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Play move, gravity, turns, and undo"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    TEST_REQUIRE Game_PlayMove(ctx, 3), "O plays col 3"
    TEST_REQUIRE Game_PlayMove(ctx, 2), "X plays col 2"
    TEST_REQUIRE Game_PlayMove(ctx, 3), "O plays col 3 again"

    TEST_CHECK Game_GetCell(ctx, 3, 0) = GAME_PLAYER_O, "col 3 row 0 has O"
    TEST_CHECK Game_GetCell(ctx, 2, 0) = GAME_PLAYER_X, "col 2 row 0 has X"
    TEST_CHECK Game_GetCell(ctx, 3, 1) = GAME_PLAYER_O, "col 3 row 1 has O"
    TEST_CHECK Game_GetCell(ctx, 3, 2) = GAME_PLAYER_NONE, "col 3 row 2 empty"
    TEST_CHECK Game_GetMoveCount(ctx) = 3, "3 moves recorded"
    TEST_CHECK Game_GetMoveAt(ctx, 0) = 3, "move 0 is col 3"
    TEST_CHECK Game_GetMoveAt(ctx, 1) = 2, "move 1 is col 2"
    TEST_CHECK Game_GetMoveAt(ctx, 2) = 3, "move 2 is col 3"
    TEST_CHECK Game_GetMoveAt(ctx, -1) = GAME_INVALID_MOVE, "negative move index invalid"
    TEST_CHECK Game_GetMoveAt(ctx, 3) = GAME_INVALID_MOVE, "past-end move index invalid"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_X, "turn is X"

    Game_UndoMove ctx
    TEST_CHECK Game_GetCell(ctx, 3, 1) = GAME_PLAYER_NONE, "undo removed top disc"
    TEST_CHECK Game_GetMoveCount(ctx) = 2, "moves decremented to 2"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_O, "turn reverted to O"

    Game_UndoMove ctx
    Game_UndoMove ctx
    TEST_CHECK Game_GetMoveCount(ctx) = 0, "moves decremented to 0"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_O, "turn back to O"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 0, "board empty after undoing all moves"

    ' Extra undo at 0 moves must be a safe no-op.
    Game_UndoMove ctx
    TEST_CHECK Game_GetMoveCount(ctx) = 0, "extra undo keeps moves at 0"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_O, "extra undo keeps player O"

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

    TEST_CHECK Game_GetBestMove(games(0)) = 4, "instance 0 solver finds fork at col 4"
    TEST_CHECK Game_GetMoveCount(games(0)) = 4, "instance 0 moves unchanged"
    TEST_CHECK Game_GetMoveCount(games(1)) = 3, "instance 1 moves unaffected by instance 0"
    TEST_CHECK Game_GetPlayer(games(0)) = GAME_PLAYER_O, "instance 0 turn is O"
    TEST_CHECK Game_GetPlayer(games(1)) = GAME_PLAYER_X, "instance 1 turn is X"
    TEST_CHECK Game_GetCell(games(0), 3, 0) = GAME_PLAYER_O, "instance 0 board intact"
    TEST_CHECK Game_GetCell(games(1), 3, 0) = GAME_PLAYER_NONE, "instance 1 board isolated from instance 0"

    ' Resetting instance 0 must not alter instance 1.
    Game_Reset games(0)
    TEST_CHECK Game_GetMoveCount(games(0)) = 0, "instance 0 reset to 0 moves"
    TEST_CHECK Game_GetMoveCount(games(1)) = 3, "instance 1 still has 3 moves"
    TEST_CHECK Test_CountOccupiedCells(games(1)) = 3, "instance 1 board still has 3 discs"
    TEST_CHECK Game_GetEngineLog(games(0)) = "Game board (7 x 6) reset", "instance 0 log isolated"
    TEST_CHECK Game_GetEngineLog(games(1)) = "Game board (5 x 4), depth 6", "instance 1 log isolated"

    Game_UndoMove games(1)
    TEST_CHECK Game_GetMoveCount(games(1)) = 2, "instance 1 undo works independently"
    TEST_CHECK Game_GetPlayer(games(1)) = GAME_PLAYER_O, "instance 1 turn reverted"

    TEST_CASE_END
END SUB

''' @brief Verifies Game_GetOpponent swaps player constants symmetrically.
SUB Test_Opponent ()
    TEST_CASE_BEGIN "Game_GetOpponent"
    IF TEST_ABORTED THEN EXIT SUB

    TEST_CHECK Game_GetOpponent(GAME_PLAYER_O) = GAME_PLAYER_X, "opponent of O is X"
    TEST_CHECK Game_GetOpponent(GAME_PLAYER_X) = GAME_PLAYER_O, "opponent of X is O"

    TEST_CASE_END
END SUB

''' @brief Verifies horizontal win detection, pure query behavior, and idempotent marking.
SUB Test_WinHorizontal ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Win detection - horizontal"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    Test_PlaySequence ctx, "0616263"

    TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_O, "detects horizontal O win"
    TEST_CHECK Game_IsGameOver(ctx), "game marked over on win"
    TEST_CHECK_FALSE Game_IsValidMove(ctx, 4), "no moves allowed after win"
    TEST_CHECK Game_GetCell(ctx, 0, 0) = GAME_PLAYER_O, "GetWinner does not mutate board"

    TEST_CHECK Game_MarkWinningLine(ctx), "MarkWinningLine returns true"
    TEST_CHECK Game_GetCell(ctx, 0, 0) = GAME_PLAYER_O_WIN, "col 0 marked"
    TEST_CHECK Game_GetCell(ctx, 1, 0) = GAME_PLAYER_O_WIN, "col 1 marked"
    TEST_CHECK Game_GetCell(ctx, 2, 0) = GAME_PLAYER_O_WIN, "col 2 marked"
    TEST_CHECK Game_GetCell(ctx, 3, 0) = GAME_PLAYER_O_WIN, "col 3 marked"

    ' Repeated calls after marking must remain idempotent.
    TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_O, "repeat winner query still returns O"
    TEST_CHECK Game_MarkWinningLine(ctx), "repeat MarkWinningLine returns true"
    TEST_CHECK Game_GetCell(ctx, 0, 0) = GAME_PLAYER_O_WIN, "cell not double-marked"

    TEST_CASE_END
END SUB

''' @brief Verifies vertical win detection and spot marking.
SUB Test_WinVertical ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Win detection - vertical"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    Test_PlaySequence ctx, "60504010"

    TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_X, "detects left-edge vertical X win"
    TEST_CHECK Game_MarkWinningLine(ctx), "MarkWinningLine returns true"
    TEST_CHECK Game_GetCell(ctx, 0, 0) = GAME_PLAYER_X_WIN, "row 0 marked"
    TEST_CHECK Game_GetCell(ctx, 0, 1) = GAME_PLAYER_X_WIN, "row 1 marked"
    TEST_CHECK Game_GetCell(ctx, 0, 2) = GAME_PLAYER_X_WIN, "row 2 marked"
    TEST_CHECK Game_GetCell(ctx, 0, 3) = GAME_PLAYER_X_WIN, "row 3 marked"

    TEST_CASE_END
END SUB

''' @brief Verifies ascending diagonal (/) win detection and spot marking.
SUB Test_WinDiagonalSlash ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Win detection - diagonal /"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    Test_PlaySequence ctx, "01122323363"

    TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_O, "detects / diagonal O win"
    TEST_CHECK Game_MarkWinningLine(ctx), "MarkWinningLine returns true"
    TEST_CHECK Game_GetCell(ctx, 0, 0) = GAME_PLAYER_O_WIN, "(0,0) marked"
    TEST_CHECK Game_GetCell(ctx, 1, 1) = GAME_PLAYER_O_WIN, "(1,1) marked"
    TEST_CHECK Game_GetCell(ctx, 2, 2) = GAME_PLAYER_O_WIN, "(2,2) marked"
    TEST_CHECK Game_GetCell(ctx, 3, 3) = GAME_PLAYER_O_WIN, "(3,3) marked"

    TEST_CASE_END
END SUB

''' @brief Verifies descending diagonal (\) win detection and spot marking.
SUB Test_WinDiagonalBackslash ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Win detection - diagonal \"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    Test_PlaySequence ctx, "065544343303"

    TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_X, "detects \ diagonal X win"
    TEST_CHECK Game_MarkWinningLine(ctx), "MarkWinningLine returns true"
    TEST_CHECK Game_GetCell(ctx, 6, 0) = GAME_PLAYER_X_WIN, "(6,0) marked"
    TEST_CHECK Game_GetCell(ctx, 5, 1) = GAME_PLAYER_X_WIN, "(5,1) marked"
    TEST_CHECK Game_GetCell(ctx, 4, 2) = GAME_PLAYER_X_WIN, "(4,2) marked"
    TEST_CHECK Game_GetCell(ctx, 3, 3) = GAME_PLAYER_X_WIN, "(3,3) marked"

    TEST_CASE_END
END SUB

''' @brief Verifies Game_UndoMove clears winning marks and resumes play cleanly.
SUB Test_UndoAfterMarkedWin ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Undo after marked win"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 0
    Test_PlaySequence ctx, "0616263"
    TEST_CHECK Game_MarkWinningLine(ctx), "mark winning line"

    Game_UndoMove ctx
    TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_NONE, "winner cleared after undo"
    TEST_CHECK_FALSE Game_IsGameOver(ctx), "game resumed after undo"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_O, "O turn restored"
    TEST_CHECK Game_GetCell(ctx, 0, 0) = GAME_PLAYER_O, "col 0 win flag cleared"
    TEST_CHECK Game_GetCell(ctx, 1, 0) = GAME_PLAYER_O, "col 1 win flag cleared"
    TEST_CHECK Game_GetCell(ctx, 2, 0) = GAME_PLAYER_O, "col 2 win flag cleared"
    TEST_CHECK Game_GetCell(ctx, 3, 0) = GAME_PLAYER_NONE, "winning disc removed"
    TEST_CHECK Game_IsValidMove(ctx, 3), "col 3 playable again"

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

    TEST_CHECK Game_GetMoveCount(ctx) = 16, "16 moves fill 4x4 board"
    TEST_CHECK Game_IsBoardFull(ctx), "board reports full"
    TEST_CHECK Game_IsGameOver(ctx), "game reports over on draw"
    TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_NONE, "no winner on drawn board"
    TEST_CHECK_FALSE Game_IsValidMove(ctx, 0), "col 0 full"
    TEST_CHECK_FALSE Game_IsValidMove(ctx, 3), "col 3 full"
    TEST_CHECK Game_GetBestMove(ctx) = GAME_INVALID_MOVE, "solver returns GAME_INVALID_MOVE on full board"

    TEST_CASE_END
END SUB

''' @brief Verifies boards smaller than 4x4 and wider than the old 127-column limit work cleanly.
SUB Test_SmallAndWideBoards ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Small (<4x4) and wide (>127 col) boards"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 3, 3, 4
    WHILE NOT Game_IsGameOver(ctx)
        moveCol = Game_GetBestMove(ctx)
        TEST_REQUIRE Game_IsValidMove(ctx, moveCol), "solver move valid on 3x3"
        TEST_REQUIRE Game_PlayMove(ctx, moveCol), "play move on 3x3"
        TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_NONE, "no winner possible on 3x3"
    WEND

    TEST_CHECK Game_GetMoveCount(ctx) = 9, "3x3 plays to 9-move draw"

    ' Verify arbitrary width > 127 works (old 1-byte move history capped width at 127).
    Game_Initialize ctx, 130, 6, 2
    TEST_CHECK Game_GetBoardWidth(ctx) = 130, "wide board width is 130"
    TEST_REQUIRE Game_PlayMove(ctx, 129), "O plays col 129"
    TEST_REQUIRE Game_PlayMove(ctx, 128), "X plays col 128"
    TEST_CHECK Game_GetMoveAt(ctx, 0) = 129, "move 0 stores col 129"
    TEST_CHECK Game_GetMoveAt(ctx, 1) = 128, "move 1 stores col 128"
    TEST_CHECK Game_GetCell(ctx, 129, 0) = GAME_PLAYER_O, "col 129 has O"
    TEST_CHECK Game_GetCell(ctx, 128, 0) = GAME_PLAYER_X, "col 128 has X"
    Game_UndoMove ctx
    TEST_CHECK Game_GetCell(ctx, 128, 0) = GAME_PLAYER_NONE, "undo removed col 128 disc"
    Game_UndoMove ctx
    TEST_CHECK Game_GetCell(ctx, 129, 0) = GAME_PLAYER_NONE, "undo removed col 129 disc"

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
    TEST_CHECK Game_GetBestMove(ctx) = 0, "O takes immediate win in col 0"
    ' Center-first order checks cols 3, 2, 4, 1, 5, 0 (6 nodes) and stops before col 6.
    TEST_CHECK Game_GetLastNodes(ctx) = 6, "immediate win checks center-first up to col 0 (6 nodes)"
    TEST_CHECK Game_GetLastScore(ctx) > 2000000000&, "immediate win sets mate score"
    TEST_CHECK Game_GetLastPV(ctx) = "1", "immediate win PV is col 1 (1-based)"
    TEST_CHECK Game_GetMoveCount(ctx) = 6, "solver did not alter move count"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 6, "solver did not alter board"

    TEST_CASE_END
END SUB

''' @brief Verifies solver blocks immediate threats in all four directions using legal game sequences.
SUB Test_SolverImmediateBlocks ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - immediate blocks"
    IF TEST_ABORTED THEN EXIT SUB

    ' Horizontal threat: O has cols 0, 1, 2 on row 0; X must block col 3.
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "06162"
    TEST_CHECK Game_GetBestMove(ctx) = 3, "blocks horizontal threat at col 3"

    ' Vertical threat: O has 3 stacked in col 2; X must block col 2.
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "20212"
    TEST_CHECK Game_GetBestMove(ctx) = 2, "blocks vertical threat at col 2"

    ' Diagonal / threat: O at (0,0), (1,1), (2,2); X must block col 3.
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "0112232336"
    TEST_CHECK Game_GetBestMove(ctx) = 3, "blocks / diagonal threat at col 3"

    ' Diagonal \ threat: O at (3,3), (4,2), (5,1); col 6 is empty so X must block col 6.
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "33443530405"
    TEST_CHECK Game_GetBestMove(ctx) = 6, "blocks \ diagonal threat at col 6"

    TEST_CASE_END
END SUB

''' @brief Verifies solver creates an open-ended 3-in-a-row fork winning in 3 plies.
SUB Test_SolverForcedWinInThreePlies ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - forced win in 3 plies"
    IF TEST_ABORTED THEN EXIT SUB

    ' Row 0: X _ O O _ _ X. Playing col 4 yields X _ O O O _ X (wins at both 1 and 5 next turn).
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "2036"
    TEST_CHECK Game_GetBestMove(ctx) = 4, "O creates unblockable fork at col 4"

    TEST_CASE_END
END SUB

''' @brief Verifies solver consistently picks the forced 3-ply winning fork across depths 4 through 8.
SUB Test_SolverMultiDepthConsistency ()
    DIM ctx AS Game
    DIM depth AS LONG

    TEST_CASE_BEGIN "Solver - multi-depth fork consistency"
    IF TEST_ABORTED THEN EXIT SUB

    FOR depth = 4 TO 8
        Game_Initialize ctx, 7, 6, depth
        Test_PlaySequence ctx, "2036"
        TEST_CHECK Game_GetBestMove(ctx) = 4, "depth " + _TOSTR$(depth) + " finds fork at col 4"
        TEST_CHECK Game_GetMoveCount(ctx) = 4, "depth " + _TOSTR$(depth) + " preserves move count"
    NEXT depth

    TEST_CASE_END
END SUB

''' @brief Verifies solver avoids gifting the opponent an immediate winning square above its own disc.
SUB Test_SolverAvoidsImmediateLossTrap ()
    DIM ctx AS Game
    DIM oMove AS LONG

    TEST_CASE_BEGIN "Solver - avoids gifting win above"
    IF TEST_ABORTED THEN EXIT SUB

    ' Row 2: X X X _ _ _ _, Row 1: X O X _ _ _ O, Row 0: O X O O _ _ O.
    ' Col 3 has height 1, so playing col 3 places O at (3,1) directly below X's winning square (3,2).
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "012012306162"
    oMove = Game_GetBestMove(ctx)
    TEST_CHECK oMove <> 3, "O avoids playing under X's winning square at (3,2)"
    TEST_CHECK Game_IsValidMove(ctx, oMove), "chosen move is valid"

    TEST_CASE_END
END SUB

''' @brief Verifies winning detection and marking handle a bridging move that creates five in a row.
SUB Test_SolverBridgeFiveInARow ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - bridge five in a row"
    IF TEST_ABORTED THEN EXIT SUB

    ' O at cols 0, 1, 3, 4 on row 0; X split across cols 5 and 6 so X has no win; col 2 bridges 5-in-a-row.
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "06153645"
    TEST_CHECK Game_GetBestMove(ctx) = 2, "O bridges five in a row at col 2"
    TEST_REQUIRE Game_PlayMove(ctx, 2), "O plays bridging move"
    TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_O, "board reports O winner"
    TEST_CHECK Game_MarkWinningLine(ctx), "marks winning line"
    TEST_CHECK Game_GetCell(ctx, 0, 0) = GAME_PLAYER_O_WIN, "col 0 marked"
    TEST_CHECK Game_GetCell(ctx, 1, 0) = GAME_PLAYER_O_WIN, "col 1 marked"
    TEST_CHECK Game_GetCell(ctx, 2, 0) = GAME_PLAYER_O_WIN, "col 2 marked"
    TEST_CHECK Game_GetCell(ctx, 3, 0) = GAME_PLAYER_O_WIN, "col 3 marked"
    TEST_CHECK Game_GetCell(ctx, 4, 0) = GAME_PLAYER_O_WIN, "col 4 marked"

    TEST_CASE_END
END SUB

''' @brief Verifies solver handles 1x1, even-width (6x5), and finished-game queries cleanly.
SUB Test_SolverEdgeCasesAndGameOver ()
    DIM ctx AS Game

    TEST_CASE_BEGIN "Solver - edge board sizes and game over"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 1, 1, 4
    TEST_CHECK Game_GetBestMove(ctx) = 0, "1x1 returns col 0"
    TEST_REQUIRE Game_PlayMove(ctx, 0), "1x1 move applied"
    TEST_CHECK Game_IsBoardFull(ctx), "1x1 board is full"
    TEST_CHECK Game_GetBestMove(ctx) = GAME_INVALID_MOVE, "finished 1x1 returns GAME_INVALID_MOVE"

    Game_Initialize ctx, 6, 5, 4
    TEST_CHECK Game_IsValidMove(ctx, Game_GetBestMove(ctx)), "even-width 6x5 returns valid move"

    ' Already-won game returns GAME_INVALID_MOVE from solver.
    Game_Initialize ctx, 7, 6, 4
    Test_PlaySequence ctx, "0616263"
    TEST_CHECK Game_GetBestMove(ctx) = GAME_INVALID_MOVE, "won game returns GAME_INVALID_MOVE"

    TEST_CASE_END
END SUB

''' @brief Verifies solver blocks an opponent's 3-ply fork and finishes a drawn 4x4 endgame.
SUB Test_SolverForkDefenseAndDraw ()
    DIM ctx AS Game
    DIM xMove AS LONG

    TEST_CASE_BEGIN "Solver - fork defense and draw endgame"
    IF TEST_ABORTED THEN EXIT SUB

    ' Row 0: X _ O O _ _ X with X to move (dummy move on col 6 stacked at (6,1)).
    ' Any move other than col 1 or col 4 lets O play col 4 and force a win in 3 plies.
    Game_Initialize ctx, 7, 6, 5
    Test_PlaySequence ctx, "20360"
    xMove = Game_GetBestMove(ctx)
    TEST_CHECK (xMove = 1 _ORELSE xMove = 4), "X blocks O's 3-ply fork at col 1 or 4"

    ' Near-full 4x4 board (14 moves played, top cells in cols 0 and 3 remain empty).
    ' Col 3 completes O's / diagonal (0,0)-(1,1)-(2,2)-(3,3); col 0 leads to a draw.
    Game_Initialize ctx, 4, 4, 6
    Test_PlaySequence ctx, "01231032012321"
    TEST_CHECK Game_GetBestMove(ctx) = 3, "O takes winning diagonal in col 3"

    TEST_REQUIRE Game_PlayMove(ctx, 0), "O plays drawing move col 0"
    TEST_CHECK Game_GetBestMove(ctx) = 3, "X plays only remaining move col 3"
    TEST_REQUIRE Game_PlayMove(ctx, 3), "X finishes endgame"
    TEST_CHECK Game_IsBoardFull(ctx), "board reaches full draw"
    TEST_CHECK Game_GetWinner(ctx) = GAME_PLAYER_NONE, "endgame finishes as draw"

    TEST_CASE_END
END SUB

''' @brief Verifies depth 1, empty-board opening preference, and non-mutation of state.
SUB Test_SolverDepthOneAndStateIntegrity ()
    DIM ctx AS Game
    DIM bestMove AS LONG

    TEST_CASE_BEGIN "Solver - depth 1 and state integrity"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 1
    bestMove = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, bestMove), "depth 1 returns valid move"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_O, "player unchanged after solver"
    TEST_CHECK Game_GetMoveCount(ctx) = 0, "moves unchanged after solver"
    TEST_CHECK Game_GetMoveAt(ctx, 0) = GAME_INVALID_MOVE, "history unchanged after solver"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 0, "board empty after solver"

    Game_Initialize ctx, 7, 6, 6
    bestMove = Game_GetBestMove(ctx)
    TEST_CHECK bestMove = 3, "empty 7x6 opening prefers center column 3"

    TEST_CASE_END
END SUB

''' @brief Plays a deterministic self-play game and verifies full undo restores the initial state.
SUB Test_SolverSelfPlayAndFullUndo ()
    DIM ctx AS Game
    DIM AS LONG moveCol, stepIndex, totalMoves

    TEST_CASE_BEGIN "Solver self-play and full undo"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 5, 4, 4

    WHILE NOT Game_IsGameOver(ctx)
        moveCol = Game_GetBestMove(ctx)
        TEST_REQUIRE Game_IsValidMove(ctx, moveCol), "self-play move valid"
        TEST_REQUIRE Game_PlayMove(ctx, moveCol), "self-play move applied"
    WEND

    totalMoves = Game_GetMoveCount(ctx)
    TEST_CHECK totalMoves = Test_CountOccupiedCells(ctx), "move count matches occupied cells"
    TEST_CHECK Game_IsGameOver(ctx), "game reached terminal state"

    FOR stepIndex = 1 TO totalMoves
        Game_UndoMove ctx
    NEXT stepIndex

    TEST_CHECK Game_GetMoveCount(ctx) = 0, "all moves undone"
    TEST_CHECK Game_GetPlayer(ctx) = GAME_PLAYER_O, "starting player restored"
    TEST_CHECK Game_GetMoveAt(ctx, 0) = GAME_INVALID_MOVE, "move history empty"
    TEST_CHECK Test_CountOccupiedCells(ctx) = 0, "board completely cleared"

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-6 search from an empty 7x6 board.
SUB Test_BenchmarkDepth6Empty ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 6 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 6
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    TEST_CHECK Game_GetLastNodes(ctx) > 0, "node counter populated"
    TEST_CHECK LEN(Game_GetLastPV(ctx)) > 0, "PV populated"
    Test_LogStats "d6-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-7 search from an empty 7x6 board.
SUB Test_BenchmarkDepth7Empty ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 7 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 7
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d7-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-8 search from an empty 7x6 board.
SUB Test_BenchmarkDepth8Empty ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 8 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 8
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d8-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-8 search from a balanced midgame 7x6 position with no 1-ply win/block.
SUB Test_BenchmarkDepth8Midgame ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 8 midgame 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 8
    Test_PlaySequence ctx, "33245016"
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d8-midgame", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-9 search from an empty 7x6 board.
SUB Test_BenchmarkDepth9Empty ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 9 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 9
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d9-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-9 search from a balanced midgame 7x6 position with no 1-ply win/block.
SUB Test_BenchmarkDepth9Midgame ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 9 midgame 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 9
    Test_PlaySequence ctx, "33245016"
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d9-midgame", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-10 search from an empty 7x6 board.
SUB Test_BenchmarkDepth10Empty ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 10 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 10
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d10-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-10 search from a balanced midgame 7x6 position with no 1-ply win/block.
SUB Test_BenchmarkDepth10Midgame ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 10 midgame 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 10
    Test_PlaySequence ctx, "33245016"
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d10-midgame", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-11 search from an empty 7x6 board.
SUB Test_BenchmarkDepth11Empty ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 11 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 11
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d11-empty", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-11 search from a balanced midgame 7x6 position with no 1-ply win/block.
SUB Test_BenchmarkDepth11Midgame ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 11 midgame 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 11
    Test_PlaySequence ctx, "33245016"
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d11-midgame", ctx, moveCol

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-12 search from an empty 7x6 board.
SUB Test_BenchmarkDepth12Empty ()
    DIM ctx AS Game
    DIM moveCol AS LONG

    TEST_CASE_BEGIN "Benchmark - depth 12 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize ctx, 7, 6, 12
    moveCol = Game_GetBestMove(ctx)
    TEST_CHECK Game_IsValidMove(ctx, moveCol), "valid move returned"
    Test_LogStats "d12-empty", ctx, moveCol

    TEST_CASE_END
END SUB
