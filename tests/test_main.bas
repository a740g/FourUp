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

TEST_END_ALL

''' @brief Counts occupied cells currently stored on Game_Board.
''' @return Total number of non-empty cells on the board.
FUNCTION Test_CountOccupiedCells () AS LONG
    SHARED Game_State AS Game
    SHARED Game_Board() AS _UNSIGNED _BYTE

    DIM AS LONG columnIndex, rowIndex, count

    FOR rowIndex = 0 TO Game_State.boardMaxY
        FOR columnIndex = 0 TO Game_State.boardMaxX
            IF Game_Board(columnIndex, rowIndex) <> GAME_BOARD_PLAYER_NONE THEN count = count + 1
        NEXT columnIndex
    NEXT rowIndex

    Test_CountOccupiedCells = count
END FUNCTION

''' @brief Plays a sequence of comma-free digit column moves (0-9) via Game_PlayMove.
''' @param moveDigits String of zero-based single-digit column indices.
SUB Test_PlaySequence (moveDigits AS STRING)
    CONST TEST_ASC_ZERO& = ASC("0")

    DIM AS LONG index, digitValue

    FOR index = 1 TO LEN(moveDigits)
        digitValue = ASC(moveDigits, index) - TEST_ASC_ZERO
        TEST_REQUIRE Game_PlayMove(digitValue), "PlaySequence move " + _TOSTR$(index) + " col " + _TOSTR$(digitValue)
    NEXT index
END SUB

''' @brief Sets a single cell directly on Game_Board for win-detection unit tests.
''' @param columnIndex Zero-based column index.
''' @param rowIndex Zero-based row index.
''' @param player GAME_BOARD_PLAYER_O, GAME_BOARD_PLAYER_X, or GAME_BOARD_PLAYER_NONE.
SUB Test_SetCell (columnIndex AS _UNSIGNED _BYTE, rowIndex AS _UNSIGNED _BYTE, player AS _UNSIGNED _BYTE)
    SHARED Game_Board() AS _UNSIGNED _BYTE

    Game_Board(columnIndex, rowIndex) = player
END SUB

''' @brief Verifies default initialization, log clearing, and full state reset behavior.
SUB Test_InitializeAndReset ()
    SHARED Game_State AS Game

    TEST_CASE_BEGIN "Initialize defaults and reset"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 0, 0, 0
    TEST_CHECK Game_State.boardMaxX = GAME_BOARD_DEFAULT_MAX_X, "default boardMaxX"
    TEST_CHECK Game_State.boardMaxY = GAME_BOARD_DEFAULT_MAX_Y, "default boardMaxY"
    TEST_CHECK Game_GetSolverMaxDepth = GAME_SOLVER_DEFAULT_DEPTH, "default solver depth"
    TEST_CHECK Game_GetPlayer = GAME_BOARD_PLAYER_O, "starting player is O"
    TEST_CHECK Game_GetMoves = 0, "starting moves is 0"
    TEST_CHECK_FALSE Game_IsBoardFull, "empty board is not full"
    TEST_CHECK Game_GetWinner(_FALSE) = GAME_BOARD_PLAYER_NONE, "no initial winner"
    TEST_CHECK Test_CountOccupiedCells = 0, "board has no discs"

    DIM logText AS STRING
    logText = Game_GetEngineLog
    TEST_CHECK LEN(logText) > 0, "engine log populated after init"
    TEST_CHECK LEN(Game_GetEngineLog) = 0, "engine log cleared after read"

    ' Play one move so turn switches to X, then reset and ensure player returns to O.
    TEST_REQUIRE Game_PlayMove(3), "play opening move"
    TEST_CHECK Game_GetPlayer = GAME_BOARD_PLAYER_X, "player switched to X"
    Game_Reset
    TEST_CHECK Game_GetPlayer = GAME_BOARD_PLAYER_O, "reset restores starting player O"
    TEST_CHECK Game_GetMoves = 0, "reset clears move count"
    TEST_CHECK LEN(Game_State.moveHistory) = 0, "reset clears move history"
    TEST_CHECK Test_CountOccupiedCells = 0, "reset clears board"
    TEST_CHECK Game_GetEngineLog = "Game board (7 x 6) reset", "reset log message"

    TEST_CASE_END
END SUB

''' @brief Verifies custom dimensions and solver depth configuration.
SUB Test_CustomDimensionsAndDepth ()
    SHARED Game_State AS Game

    TEST_CASE_BEGIN "Initialize custom dimensions and depth"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 8, 5, 4
    TEST_CHECK Game_State.boardMaxX = 7, "custom boardMaxX"
    TEST_CHECK Game_State.boardMaxY = 4, "custom boardMaxY"
    TEST_CHECK Game_GetSolverMaxDepth = 4, "custom solver depth"
    TEST_CHECK Game_GetEngineLog = "Solver depth: 4", "depth log message"

    Game_SetSolverMaxDepth 0
    TEST_CHECK Game_GetSolverMaxDepth = GAME_SOLVER_DEFAULT_DEPTH, "zero depth selects default"
    TEST_CHECK Game_GetEngineLog = "Solver depth: " + _TOSTR$(GAME_SOLVER_DEFAULT_DEPTH), "default depth log message"

    TEST_CASE_END
END SUB

''' @brief Verifies valid-move checks for open, full, and out-of-range columns.
SUB Test_ValidMovesAndBounds ()
    DIM rowIndex AS LONG

    TEST_CASE_BEGIN "Valid moves and column bounds"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 0
    TEST_CHECK Game_IsValidMove(0), "column 0 valid on empty board"
    TEST_CHECK Game_IsValidMove(6), "column 6 valid on empty board"
    TEST_CHECK_FALSE Game_IsValidMove(7), "column 7 out of range"
    TEST_CHECK_FALSE Game_IsValidMove(255), "column 255 out of range"

    FOR rowIndex = 0 TO 5
        TEST_REQUIRE Game_PlayMove(2), "fill column 2 row " + _TOSTR$(rowIndex)
    NEXT rowIndex

    TEST_CHECK_FALSE Game_IsValidMove(2), "full column 2 invalid"
    TEST_CHECK_FALSE Game_PlayMove(2), "playing into full column fails"
    TEST_CHECK Game_GetMoves = 6, "failed play does not increment moves"
    TEST_CHECK Game_GetPlayer = GAME_BOARD_PLAYER_O, "failed play does not switch turn"
    TEST_CHECK_FALSE Game_PlayMove(7), "playing out of range fails"
    TEST_CHECK Game_GetMoves = 6, "out-of-range play does not increment moves"

    TEST_CASE_END
END SUB

''' @brief Verifies disc gravity, alternating turns, move history, and undo symmetry.
SUB Test_PlayGravityAndUndo ()
    SHARED Game_State AS Game
    SHARED Game_Board() AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Play move, gravity, turns, and undo"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 0
    TEST_REQUIRE Game_PlayMove(3), "O plays col 3"
    TEST_REQUIRE Game_PlayMove(3), "X plays col 3"
    TEST_REQUIRE Game_PlayMove(3), "O plays col 3 again"

    TEST_CHECK Game_Board(3, 0) = GAME_BOARD_PLAYER_O, "row 0 has O"
    TEST_CHECK Game_Board(3, 1) = GAME_BOARD_PLAYER_X, "row 1 has X"
    TEST_CHECK Game_Board(3, 2) = GAME_BOARD_PLAYER_O, "row 2 has O"
    TEST_CHECK Game_Board(3, 3) = GAME_BOARD_PLAYER_NONE, "row 3 empty"
    TEST_CHECK Game_GetMoves = 3, "3 moves recorded"
    TEST_CHECK Game_GetPlayer = GAME_BOARD_PLAYER_X, "turn is X"
    TEST_CHECK LEN(Game_State.moveHistory) = 3, "history length 3"

    Game_UndoMove
    TEST_CHECK Game_Board(3, 2) = GAME_BOARD_PLAYER_NONE, "undo removed top disc"
    TEST_CHECK Game_GetMoves = 2, "moves decremented to 2"
    TEST_CHECK Game_GetPlayer = GAME_BOARD_PLAYER_O, "turn reverted to O"

    Game_UndoMove
    Game_UndoMove
    TEST_CHECK Game_GetMoves = 0, "moves decremented to 0"
    TEST_CHECK Game_GetPlayer = GAME_BOARD_PLAYER_O, "turn back to O"
    TEST_CHECK Test_CountOccupiedCells = 0, "board empty after undoing all moves"

    ' Extra undo at 0 moves must be a safe no-op.
    Game_UndoMove
    TEST_CHECK Game_GetMoves = 0, "extra undo keeps moves at 0"
    TEST_CHECK Game_GetPlayer = GAME_BOARD_PLAYER_O, "extra undo keeps player O"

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
    SHARED Game_Board() AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Win detection - horizontal"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 0
    Test_SetCell 3, 5, GAME_BOARD_PLAYER_O
    Test_SetCell 4, 5, GAME_BOARD_PLAYER_O
    Test_SetCell 5, 5, GAME_BOARD_PLAYER_O
    Test_SetCell 6, 5, GAME_BOARD_PLAYER_O

    TEST_CHECK Game_GetWinner(_FALSE) = GAME_BOARD_PLAYER_O, "detects top-right horizontal O win"
    TEST_CHECK Game_Board(3, 5) = GAME_BOARD_PLAYER_O, "markSpots false leaves cell unchanged"

    TEST_CHECK Game_GetWinner(_TRUE) = GAME_BOARD_PLAYER_O, "marks winning line and returns O"
    TEST_CHECK Game_Board(3, 5) = GAME_BOARD_PLAYER_O_WIN, "col 3 marked"
    TEST_CHECK Game_Board(4, 5) = GAME_BOARD_PLAYER_O_WIN, "col 4 marked"
    TEST_CHECK Game_Board(5, 5) = GAME_BOARD_PLAYER_O_WIN, "col 5 marked"
    TEST_CHECK Game_Board(6, 5) = GAME_BOARD_PLAYER_O_WIN, "col 6 marked"

    ' Repeated calls after marking must still report O and must not double-offset cells.
    TEST_CHECK Game_GetWinner(_FALSE) = GAME_BOARD_PLAYER_O, "repeat unmarked query still returns O"
    TEST_CHECK Game_GetWinner(_TRUE) = GAME_BOARD_PLAYER_O, "repeat marked query still returns O"
    TEST_CHECK Game_Board(3, 5) = GAME_BOARD_PLAYER_O_WIN, "cell not double-offset"

    TEST_CASE_END
END SUB

''' @brief Verifies vertical win detection and spot marking.
SUB Test_WinVertical ()
    SHARED Game_Board() AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Win detection - vertical"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 0
    Test_SetCell 0, 2, GAME_BOARD_PLAYER_X
    Test_SetCell 0, 3, GAME_BOARD_PLAYER_X
    Test_SetCell 0, 4, GAME_BOARD_PLAYER_X
    Test_SetCell 0, 5, GAME_BOARD_PLAYER_X

    TEST_CHECK Game_GetWinner(_TRUE) = GAME_BOARD_PLAYER_X, "detects left-edge vertical X win"
    TEST_CHECK Game_Board(0, 2) = GAME_BOARD_PLAYER_X_WIN, "row 2 marked"
    TEST_CHECK Game_Board(0, 3) = GAME_BOARD_PLAYER_X_WIN, "row 3 marked"
    TEST_CHECK Game_Board(0, 4) = GAME_BOARD_PLAYER_X_WIN, "row 4 marked"
    TEST_CHECK Game_Board(0, 5) = GAME_BOARD_PLAYER_X_WIN, "row 5 marked"
    TEST_CHECK Game_GetWinner(_FALSE) = GAME_BOARD_PLAYER_X, "repeat query still returns X"

    TEST_CASE_END
END SUB

''' @brief Verifies ascending diagonal (/) win detection and spot marking.
SUB Test_WinDiagonalSlash ()
    SHARED Game_Board() AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Win detection - diagonal /"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 0
    Test_SetCell 3, 2, GAME_BOARD_PLAYER_O
    Test_SetCell 4, 3, GAME_BOARD_PLAYER_O
    Test_SetCell 5, 4, GAME_BOARD_PLAYER_O
    Test_SetCell 6, 5, GAME_BOARD_PLAYER_O

    TEST_CHECK Game_GetWinner(_TRUE) = GAME_BOARD_PLAYER_O, "detects / diagonal O win"
    TEST_CHECK Game_Board(3, 2) = GAME_BOARD_PLAYER_O_WIN, "(3,2) marked"
    TEST_CHECK Game_Board(4, 3) = GAME_BOARD_PLAYER_O_WIN, "(4,3) marked"
    TEST_CHECK Game_Board(5, 4) = GAME_BOARD_PLAYER_O_WIN, "(5,4) marked"
    TEST_CHECK Game_Board(6, 5) = GAME_BOARD_PLAYER_O_WIN, "(6,5) marked"

    TEST_CASE_END
END SUB

''' @brief Verifies descending diagonal (\) win detection and spot marking.
SUB Test_WinDiagonalBackslash ()
    SHARED Game_Board() AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Win detection - diagonal \"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 0
    Test_SetCell 6, 0, GAME_BOARD_PLAYER_X
    Test_SetCell 5, 1, GAME_BOARD_PLAYER_X
    Test_SetCell 4, 2, GAME_BOARD_PLAYER_X
    Test_SetCell 3, 3, GAME_BOARD_PLAYER_X

    TEST_CHECK Game_GetWinner(_TRUE) = GAME_BOARD_PLAYER_X, "detects \ diagonal X win"
    TEST_CHECK Game_Board(6, 0) = GAME_BOARD_PLAYER_X_WIN, "(6,0) marked"
    TEST_CHECK Game_Board(5, 1) = GAME_BOARD_PLAYER_X_WIN, "(5,1) marked"
    TEST_CHECK Game_Board(4, 2) = GAME_BOARD_PLAYER_X_WIN, "(4,2) marked"
    TEST_CHECK Game_Board(3, 3) = GAME_BOARD_PLAYER_X_WIN, "(3,3) marked"

    TEST_CASE_END
END SUB

''' @brief Verifies full-board draw detection on a 4x4 board with no alignment of four.
SUB Test_DrawAndFullBoard ()
    TEST_CASE_BEGIN "Draw and full board detection"
    IF TEST_ABORTED THEN EXIT SUB

    ' Construct a 4x4 drawn board via legal moves:
    ' row 3: O X O X
    ' row 2: O X O X
    ' row 1: X O X O
    ' row 0: O X O X
    Game_Initialize 4, 4, 4
    Test_PlaySequence "0123103201232103"

    TEST_CHECK Game_GetMoves = 16, "16 moves fill 4x4 board"
    TEST_CHECK Game_IsBoardFull, "board reports full"
    TEST_CHECK Game_GetWinner(_FALSE) = GAME_BOARD_PLAYER_NONE, "no winner on drawn board"
    TEST_CHECK_FALSE Game_IsValidMove(0), "col 0 full"
    TEST_CHECK_FALSE Game_IsValidMove(3), "col 3 full"

    TEST_CASE_END
END SUB

''' @brief Verifies boards smaller than 4 cells in width or height do not underflow or crash.
SUB Test_SmallBoardUnderFour ()
    DIM AS _UNSIGNED _BYTE moveCol

    TEST_CASE_BEGIN "Small board under 4x4"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 3, 3, 4
    WHILE NOT Game_IsBoardFull
        moveCol = Game_GetBestMove(Game_GetPlayer)
        TEST_REQUIRE Game_IsValidMove(moveCol), "solver move valid on 3x3"
        TEST_REQUIRE Game_PlayMove(moveCol), "play move on 3x3"
        TEST_CHECK Game_GetWinner(_FALSE) = GAME_BOARD_PLAYER_NONE, "no winner possible on 3x3"
    WEND

    TEST_CHECK Game_GetMoves = 9, "3x3 plays to 9-move draw"

    TEST_CASE_END
END SUB

''' @brief Verifies solver chooses an immediate winning move even when opponent also threatens a win.
SUB Test_SolverImmediateWinOverBlock ()
    TEST_CASE_BEGIN "Solver - immediate win priority"
    IF TEST_ABORTED THEN EXIT SUB

    ' O has 3 vertically in col 0; X has 3 vertically in col 1. O to play must win in col 0.
    Game_Initialize 7, 6, 4
    Test_PlaySequence "010101"
    TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_O) = 0, "O takes immediate win in col 0"
    TEST_CHECK Game_GetMoves = 6, "solver did not alter move count"
    TEST_CHECK Test_CountOccupiedCells = 6, "solver did not alter board"

    TEST_CASE_END
END SUB

''' @brief Verifies solver blocks immediate threats in all four directions.
SUB Test_SolverImmediateBlocks ()
    TEST_CASE_BEGIN "Solver - immediate blocks"
    IF TEST_ABORTED THEN EXIT SUB

    ' Horizontal threat: O has cols 0, 1, 2 on row 0; X must block col 3.
    Game_Initialize 7, 6, 4
    Test_PlaySequence "06162"
    TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_X) = 3, "blocks horizontal threat at col 3"

    ' Vertical threat: O has 3 stacked in col 2; X must block col 2.
    Game_Initialize 7, 6, 4
    Test_PlaySequence "20212"
    TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_X) = 2, "blocks vertical threat at col 2"

    ' Diagonal / threat built with gravity-supported discs:
    ' O at (0,0), (1,1), (2,2); col 3 has height 3 so (3,3) wins for O. X must block col 3.
    Game_Initialize 7, 6, 4
    Test_SetCell 0, 0, GAME_BOARD_PLAYER_O
    Test_SetCell 1, 0, GAME_BOARD_PLAYER_X
    Test_SetCell 1, 1, GAME_BOARD_PLAYER_O
    Test_SetCell 2, 0, GAME_BOARD_PLAYER_X
    Test_SetCell 2, 1, GAME_BOARD_PLAYER_X
    Test_SetCell 2, 2, GAME_BOARD_PLAYER_O
    Test_SetCell 3, 0, GAME_BOARD_PLAYER_O
    Test_SetCell 3, 1, GAME_BOARD_PLAYER_X
    Test_SetCell 3, 2, GAME_BOARD_PLAYER_X
    TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_X) = 3, "blocks / diagonal threat at col 3"

    ' Diagonal \ threat built with gravity-supported discs:
    ' O at (3,3), (4,2), (5,1); col 6 is empty so (6,0) wins for O. X must block col 6.
    Game_Initialize 7, 6, 4
    Test_SetCell 3, 0, GAME_BOARD_PLAYER_X
    Test_SetCell 3, 1, GAME_BOARD_PLAYER_X
    Test_SetCell 3, 2, GAME_BOARD_PLAYER_O
    Test_SetCell 3, 3, GAME_BOARD_PLAYER_O
    Test_SetCell 4, 0, GAME_BOARD_PLAYER_O
    Test_SetCell 4, 1, GAME_BOARD_PLAYER_X
    Test_SetCell 4, 2, GAME_BOARD_PLAYER_O
    Test_SetCell 5, 0, GAME_BOARD_PLAYER_X
    Test_SetCell 5, 1, GAME_BOARD_PLAYER_O
    TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_X) = 6, "blocks \ diagonal threat at col 6"

    TEST_CASE_END
END SUB

''' @brief Verifies solver creates an open-ended 3-in-a-row fork winning in 3 plies.
SUB Test_SolverForcedWinInThreePlies ()
    TEST_CASE_BEGIN "Solver - forced win in 3 plies"
    IF TEST_ABORTED THEN EXIT SUB

    ' Row 0: X _ O O _ _ X
    ' Playing col 4 yields X _ O O O _ X (wins at both col 1 and col 5 next turn).
    ' Playing col 1 yields X O O O _ _ X (X blocks col 4, no fork).
    Game_Initialize 7, 6, 4
    Test_PlaySequence "2036"
    TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_O) = 4, "O creates unblockable fork at col 4"

    TEST_CASE_END
END SUB

''' @brief Verifies solver blocks an opponent's 3-ply fork and finishes a drawn 4x4 endgame.
SUB Test_SolverForkDefenseAndDraw ()
    TEST_CASE_BEGIN "Solver - fork defense and draw endgame"
    IF TEST_ABORTED THEN EXIT SUB

    ' Row 0: X _ O O _ _ X (X to move).
    ' Any move other than col 1 or col 4 lets O play col 4 and force a win in 3 plies.
    Game_Initialize 7, 6, 5
    Test_PlaySequence "2036"
    DIM xMove AS _UNSIGNED _BYTE
    xMove = Game_GetBestMove(GAME_BOARD_PLAYER_X)
    TEST_CHECK (xMove = 1 _ORELSE xMove = 4), "X blocks O's 3-ply fork at col 1 or 4"

    ' Near-full 4x4 board (14 moves played, top cells in cols 0 and 3 remain empty).
    ' Col 3 completes O's / diagonal (0,0)-(1,1)-(2,2)-(3,3); col 0 leads to a draw.
    Game_Initialize 4, 4, 6
    Test_PlaySequence "01231032012321"
    TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_O) = 3, "O takes winning diagonal in col 3"

    ' Verify exact draw continuation when O plays col 0 first: only col 3 remains for X -> draw.
    TEST_REQUIRE Game_PlayMove(0), "O plays drawing move col 0"
    TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_X) = 3, "X plays only remaining move col 3"
    TEST_REQUIRE Game_PlayMove(3), "X finishes endgame"
    TEST_CHECK Game_IsBoardFull, "board reaches full draw"
    TEST_CHECK Game_GetWinner(_FALSE) = GAME_BOARD_PLAYER_NONE, "endgame finishes as draw"

    TEST_CASE_END
END SUB

''' @brief Verifies depth 1, empty-board opening preference, and non-mutation of state.
SUB Test_SolverDepthOneAndStateIntegrity ()
    SHARED Game_State AS Game

    TEST_CASE_BEGIN "Solver - depth 1 and state integrity"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 1
    DIM historyBefore AS STRING
    historyBefore = Game_State.moveHistory
    DIM bestMove AS _UNSIGNED _BYTE
    bestMove = Game_GetBestMove(GAME_BOARD_PLAYER_O)
    TEST_CHECK Game_IsValidMove(bestMove), "depth 1 returns valid move"
    TEST_CHECK Game_GetPlayer = GAME_BOARD_PLAYER_O, "player unchanged after solver"
    TEST_CHECK Game_GetMoves = 0, "moves unchanged after solver"
    TEST_CHECK Game_State.moveHistory = historyBefore, "history unchanged after solver"
    TEST_CHECK Test_CountOccupiedCells = 0, "board empty after solver"

    Game_Initialize 7, 6, 6
    bestMove = Game_GetBestMove(GAME_BOARD_PLAYER_O)
    TEST_CHECK bestMove = 3, "empty 7x6 opening prefers center column 3"

    TEST_CASE_END
END SUB

''' @brief Plays a deterministic self-play game and verifies full undo restores the initial state.
SUB Test_SolverSelfPlayAndFullUndo ()
    SHARED Game_State AS Game

    TEST_CASE_BEGIN "Solver self-play and full undo"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 5, 4, 4
    DIM moveCol AS _UNSIGNED _BYTE

    WHILE Game_GetWinner(_FALSE) = GAME_BOARD_PLAYER_NONE _ANDALSO NOT Game_IsBoardFull
        moveCol = Game_GetBestMove(Game_GetPlayer)
        TEST_REQUIRE Game_IsValidMove(moveCol), "self-play move valid"
        TEST_REQUIRE Game_PlayMove(moveCol), "self-play move applied"
    WEND

    DIM totalMoves AS LONG
    totalMoves = Game_GetMoves
    TEST_CHECK totalMoves = Test_CountOccupiedCells, "move count matches occupied cells"
    TEST_CHECK Game_GetWinner(_FALSE) <> GAME_BOARD_PLAYER_NONE _ORELSE Game_IsBoardFull, "game reached terminal state"

    DIM stepIndex AS LONG
    FOR stepIndex = 1 TO totalMoves
        Game_UndoMove
    NEXT stepIndex

    TEST_CHECK Game_GetMoves = 0, "all moves undone"
    TEST_CHECK Game_GetPlayer = GAME_BOARD_PLAYER_O, "starting player restored"
    TEST_CHECK LEN(Game_State.moveHistory) = 0, "move history empty"
    TEST_CHECK Test_CountOccupiedCells = 0, "board completely cleared"

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-6 search from an empty 7x6 board.
SUB Test_BenchmarkDepth6Empty ()
    TEST_CASE_BEGIN "Benchmark - depth 6 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 6
    TEST_CHECK Game_IsValidMove(Game_GetBestMove(GAME_BOARD_PLAYER_O)), "valid move returned"

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-7 search from an empty 7x6 board.
SUB Test_BenchmarkDepth7Empty ()
    TEST_CASE_BEGIN "Benchmark - depth 7 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 7
    TEST_CHECK Game_IsValidMove(Game_GetBestMove(GAME_BOARD_PLAYER_O)), "valid move returned"

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-8 search from an empty 7x6 board.
SUB Test_BenchmarkDepth8Empty ()
    TEST_CASE_BEGIN "Benchmark - depth 8 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 8
    TEST_CHECK Game_IsValidMove(Game_GetBestMove(GAME_BOARD_PLAYER_O)), "valid move returned"

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-8 search from a balanced midgame 7x6 position with no 1-ply win/block.
SUB Test_BenchmarkDepth8Midgame ()
    TEST_CASE_BEGIN "Benchmark - depth 8 midgame 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 8
    Test_PlaySequence "33245016"
    TEST_CHECK Game_IsValidMove(Game_GetBestMove(GAME_BOARD_PLAYER_O)), "valid move returned"

    TEST_CASE_END
END SUB

''' @brief Verifies solver consistently picks the forced 3-ply winning fork across depths 4 through 8.
SUB Test_SolverMultiDepthConsistency ()
    DIM depth AS _UNSIGNED _BYTE

    TEST_CASE_BEGIN "Solver - multi-depth fork consistency"
    IF TEST_ABORTED THEN EXIT SUB

    FOR depth = 4 TO 8
        Game_Initialize 7, 6, depth
        Test_PlaySequence "2036"
        TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_O) = 4, "depth " + _TOSTR$(depth) + " finds fork at col 4"
        TEST_CHECK Game_GetMoves = 4, "depth " + _TOSTR$(depth) + " preserves move count"
    NEXT depth

    TEST_CASE_END
END SUB

''' @brief Verifies solver avoids gifting the opponent an immediate winning square above its own disc.
SUB Test_SolverAvoidsImmediateLossTrap ()
    TEST_CASE_BEGIN "Solver - avoids gifting win above"
    IF TEST_ABORTED THEN EXIT SUB

    ' Board (row 2 down to row 0):
    ' row 2: X X X _
    ' row 1: X O X _
    ' row 0: O X O O
    ' Col 3 has height 1, so playing col 3 places O at (3,1) directly below X's winning square (3,2).
    Game_Initialize 7, 6, 4
    Test_SetCell 0, 0, GAME_BOARD_PLAYER_O
    Test_SetCell 0, 1, GAME_BOARD_PLAYER_X
    Test_SetCell 0, 2, GAME_BOARD_PLAYER_X
    Test_SetCell 1, 0, GAME_BOARD_PLAYER_X
    Test_SetCell 1, 1, GAME_BOARD_PLAYER_O
    Test_SetCell 1, 2, GAME_BOARD_PLAYER_X
    Test_SetCell 2, 0, GAME_BOARD_PLAYER_O
    Test_SetCell 2, 1, GAME_BOARD_PLAYER_X
    Test_SetCell 2, 2, GAME_BOARD_PLAYER_X
    Test_SetCell 3, 0, GAME_BOARD_PLAYER_O
    DIM oMove AS _UNSIGNED _BYTE
    oMove = Game_GetBestMove(GAME_BOARD_PLAYER_O)
    TEST_CHECK oMove <> 3, "O avoids playing under X's winning square at (3,2)"
    TEST_CHECK Game_IsValidMove(oMove), "chosen move is valid"

    TEST_CASE_END
END SUB

''' @brief Verifies incremental win detection catches a bridging move that creates five in a row.
SUB Test_SolverBridgeFiveInARow ()
    TEST_CASE_BEGIN "Solver - bridge five in a row"
    IF TEST_ABORTED THEN EXIT SUB

    ' O at cols 0, 1, 3, 4 on row 0; col 2 completes a 5-in-a-row win for O.
    Game_Initialize 7, 6, 4
    Test_PlaySequence "06163646"
    TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_O) = 2, "O bridges five in a row at col 2"
    TEST_REQUIRE Game_PlayMove(2), "O plays bridging move"
    TEST_CHECK Game_GetWinner(_FALSE) = GAME_BOARD_PLAYER_O, "board reports O winner"

    TEST_CASE_END
END SUB

''' @brief Verifies solver handles 1x1, even-width (6x5), and bypassed solverMaxDepth = 0 safely.
SUB Test_SolverEdgeBoardSizes ()
    SHARED Game_State AS Game

    TEST_CASE_BEGIN "Solver - edge board sizes and zero depth"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 1, 1, 4
    TEST_CHECK Game_GetBestMove(GAME_BOARD_PLAYER_O) = 0, "1x1 returns col 0"
    TEST_REQUIRE Game_PlayMove(0), "1x1 move applied"
    TEST_CHECK Game_IsBoardFull, "1x1 board is full"

    Game_Initialize 6, 5, 4
    TEST_CHECK Game_IsValidMove(Game_GetBestMove(GAME_BOARD_PLAYER_O)), "even-width 6x5 returns valid move"

    ' Bypass Game_SetSolverMaxDepth to ensure 0 does not underflow _UNSIGNED _BYTE.
    Game_State.solverMaxDepth = 0
    TEST_CHECK Game_IsValidMove(Game_GetBestMove(GAME_BOARD_PLAYER_O)), "bypassed depth 0 does not underflow"

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-9 search from an empty 7x6 board.
SUB Test_BenchmarkDepth9Empty ()
    TEST_CASE_BEGIN "Benchmark - depth 9 empty 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 9
    TEST_CHECK Game_IsValidMove(Game_GetBestMove(GAME_BOARD_PLAYER_O)), "valid move returned"

    TEST_CASE_END
END SUB

''' @brief Benchmarks depth-9 search from a balanced midgame 7x6 position with no 1-ply win/block.
SUB Test_BenchmarkDepth9Midgame ()
    TEST_CASE_BEGIN "Benchmark - depth 9 midgame 7x6"
    IF TEST_ABORTED THEN EXIT SUB

    Game_Initialize 7, 6, 9
    Test_PlaySequence "33245016"
    TEST_CHECK Game_IsValidMove(Game_GetBestMove(GAME_BOARD_PLAYER_O)), "valid move returned"

    TEST_CASE_END
END SUB
