'-----------------------------------------------------------------------------------------------------------------------
' Four Up: Classic Connect 4 game
' Copyright (c) 2026 Samuel Gomes

' This program uses InForm-PE GUI engine for QB64-PE
' https://github.com/QB64-Phoenix-Edition/InForm-PE
'-----------------------------------------------------------------------------------------------------------------------

_DEFINE A-Z AS LONG
OPTION _EXPLICIT
$EXEICON:'./FourUp.ico'
$COLOR:32
$VERSIONINFO:CompanyName='Samuel Gomes'
$VERSIONINFO:FileDescription='Four Up executable'
$VERSIONINFO:InternalName='FourUp'
$VERSIONINFO:LegalCopyright='Copyright (c) 2026 Samuel Gomes'
$VERSIONINFO:LegalTrademarks='All product names, trademarks and registered trademarks are property of their respective owners'
$VERSIONINFO:OriginalFilename='FourUp.exe'
$VERSIONINFO:ProductName='Four Up'
$VERSIONINFO:Web='https://github.com/a740g'
$VERSIONINFO:Comments='https://github.com/a740g'
$VERSIONINFO:FILEVERSION#=8,0,2,0
$VERSIONINFO:PRODUCTVERSION#=8,0,2,0

CONST BOARD_MIN_WIDTH& = 4&
CONST BOARD_MAX_WIDTH& = 16&
CONST BOARD_MIN_HEIGHT& = 4&
CONST BOARD_MAX_HEIGHT& = 12&
CONST UI_MARGIN& = 10&
CONST UI_TOP_MENU_H& = 23&
CONST UI_SIDE_PANEL_W& = 221&
CONST UI_FRAME_PAD& = 5&
CONST UI_MIN_FORM_W& = 530&
CONST UI_MIN_FORM_H& = 336&
CONST UI_BOARD_CELL_DEFAULT& = 38&
CONST UI_BOARD_CELL_MIN& = 18&
CONST UI_BOARD_PAD& = 6&
CONST UI_BOARD_HEADER_MIN_H& = 22&
CONST UI_BOARD_HEADER_MAX_H& = 44&

': Controls' IDs: ------------------------------------------------------------------
DIM SHARED FourUp AS LONG
DIM SHARED GameMenu AS LONG
DIM SHARED HelpMenu AS LONG
DIM SHARED Frame1 AS LONG
DIM SHARED PlayerO AS LONG
DIM SHARED ComputerX AS LONG
DIM SHARED GameMenuNew AS LONG
DIM SHARED GameMenuDifficulty AS LONG
DIM SHARED GameMenuBoardSize AS LONG
DIM SHARED BoardSize5x4 AS LONG
DIM SHARED BoardSize6x5 AS LONG
DIM SHARED BoardSize7x6 AS LONG
DIM SHARED BoardSize8x7 AS LONG
DIM SHARED BoardSize9x6 AS LONG
DIM SHARED BoardSizeCustom AS LONG
DIM SHARED GameMenuUndo AS LONG
DIM SHARED GameMenuExit AS LONG
DIM SHARED HelpMenuHowTo AS LONG
DIM SHARED HelpMenuShowAIThinking AS LONG
DIM SHARED HelpMenuGiveMeAHint AS LONG
DIM SHARED HelpMenuAboutFourUp AS LONG
DIM SHARED BoardPB AS LONG
DIM SHARED ScoreLB AS LONG
DIM SHARED LastMoveLB AS LONG
DIM SHARED TimeLB AS LONG
DIM SHARED ScoreLB2 AS LONG
DIM SHARED LastMoveLB2 AS LONG
DIM SHARED TimeLB2 AS LONG
DIM SHARED LogListBox AS LONG
DIM SHARED PlayerScoreLB AS LONG
DIM SHARED PlayerLastMoveLB AS LONG
DIM SHARED PlayerTimeLB AS LONG
DIM SHARED ComputerScoreLB AS LONG
DIM SHARED ComputerLastMoveLB AS LONG
DIM SHARED ComputerTimeLB AS LONG

': Global variables: ---------------------------------------------------------------
DIM SHARED AS SINGLE PlayerTime, ComputerTime ' these keep track of the time
DIM SHARED GameBusy AS _BYTE ' all UI input and AI play will be disabled if this is true
DIM SHARED HoverColumn AS LONG ' currently hovered board column, or GAME_INVALID_MOVE

': External modules: ---------------------------------------------------------------
'$INCLUDE:'./InForm/InFormCommon.bi'
'$INCLUDE:'FourUpEngine.bi'
'$INCLUDE:'./InForm/InForm.bi'
'$INCLUDE:'FourUp.frm'
'$INCLUDE:'./InForm/InForm.ui'
'$INCLUDE:'FourUpEngine.bm'

DIM Game_State AS Game

': Custom procedures: --------------------------------------------------------------
' Draws a filled circle
' cx, cy - circle center x, y
' r - circle radius
' c - color
SUB DrawFilledCircle (cx AS LONG, cy AS LONG, r AS LONG, c AS _UNSIGNED LONG)
    $CHECKING:OFF

    IF r <= 0 THEN
        PSET (cx, cy), c
        EXIT SUB
    END IF

    DIM AS LONG r2, x, y, dx, dy
    r2 = r * r

    ' Vertical center line
    LINE (cx, cy - r)-(cx, cy + r), c

    ' Draw symmetric vertical strips
    FOR x = 1 TO r
        dx = x * x
        dy = INT(SQR(r2 - dx))
        LINE (cx - x, cy - dy)-(cx - x, cy + dy), c
        LINE (cx + x, cy - dy)-(cx + x, cy + dy), c
    NEXT x

    $CHECKING:ON
END SUB

' Strictly parses a positive base-10 integer (rejects empty strings, signs, decimals, trailing text, or overflow).
FUNCTION ParsePositiveInt (text AS STRING, result AS LONG) AS _BYTE
    CONST ASC_ZERO& = ASC("0")
    CONST ASC_NINE& = ASC("9")

    DIM trimmed AS STRING
    DIM AS LONG byteCode, i, value

    trimmed = _TRIM$(text)
    IF LEN(trimmed) = 0 THEN EXIT FUNCTION

    FOR i = 1 TO LEN(trimmed)
        byteCode = ASC(trimmed, i)
        IF byteCode < ASC_ZERO _ORELSE byteCode > ASC_NINE THEN EXIT FUNCTION
        IF value > 100000 THEN EXIT FUNCTION
        value = value * 10 + (byteCode - ASC_ZERO)
    NEXT i

    IF value <= 0 THEN EXIT FUNCTION
    result = value
    ParsePositiveInt = _TRUE
END FUNCTION

' Recreates BoardPB's helper canvas whenever its control size changes.
SUB EnsureBoardCanvas
    DIM AS LONG canvasW, canvasH

    canvasW = Control(BoardPB).Width
    canvasH = Control(BoardPB).Height
    IF canvasW < 1 _ORELSE canvasH < 1 THEN EXIT SUB

    IF Control(BoardPB).HelperCanvas >= -1 THEN
        LoadImage Control(BoardPB), ""
    ELSEIF _WIDTH(Control(BoardPB).HelperCanvas) <> canvasW _ORELSE _HEIGHT(Control(BoardPB).HelperCanvas) <> canvasH THEN
        LoadImage Control(BoardPB), ""
    END IF
END SUB

' Computes board drawing geometry shared by rendering, hover preview, and click hit-testing.
SUB ComputeBoardLayout (boardW AS LONG, boardH AS LONG, canvasW AS LONG, canvasH AS LONG, originX AS LONG, originY AS LONG, cellSize AS LONG, headerH AS LONG)
    DIM AS LONG availW, availH, gridH, gridW, maxCellH, maxCellW

    headerH = canvasH \ 10
    IF headerH < UI_BOARD_HEADER_MIN_H THEN headerH = UI_BOARD_HEADER_MIN_H
    IF headerH > UI_BOARD_HEADER_MAX_H THEN headerH = UI_BOARD_HEADER_MAX_H

    availW = canvasW - UI_BOARD_PAD * 2
    availH = canvasH - UI_BOARD_PAD * 2 - headerH
    IF availW < boardW THEN availW = boardW
    IF availH < boardH THEN availH = boardH

    maxCellW = availW \ boardW
    maxCellH = availH \ boardH
    cellSize = maxCellW
    IF maxCellH < cellSize THEN cellSize = maxCellH
    IF cellSize < 6 THEN cellSize = 6

    gridW = cellSize * boardW
    gridH = cellSize * boardH
    originX = (canvasW - gridW) \ 2
    originY = headerH + (canvasH - headerH - gridH) \ 2
END SUB

' Maps the current mouse coordinates to a zero-based board column, or GAME_INVALID_MOVE if outside.
FUNCTION GetColumnFromMouse () AS LONG
    SHARED Game_State AS Game

    DIM AS LONG boardH, boardW, canvasH, canvasW, cellSize, colIdx, headerH, mouseX, mouseY, originX, originY

    GetColumnFromMouse = GAME_INVALID_MOVE

    boardW = Game_GetBoardWidth(Game_State)
    boardH = Game_GetBoardHeight(Game_State)
    canvasW = Control(BoardPB).Width
    canvasH = Control(BoardPB).Height
    IF boardW <= 0 _ORELSE boardH <= 0 _ORELSE canvasW <= 0 _ORELSE canvasH <= 0 THEN EXIT FUNCTION

    ComputeBoardLayout boardW, boardH, canvasW, canvasH, originX, originY, cellSize, headerH

    mouseX = __UI_MouseLeft - Control(Frame1).Left - Control(BoardPB).Left
    mouseY = __UI_MouseTop - Control(Frame1).Top - Control(BoardPB).Top

    IF mouseX < originX _ORELSE mouseX >= originX + cellSize * boardW THEN EXIT FUNCTION
    IF mouseY < 0 _ORELSE mouseY >= originY + cellSize * boardH THEN EXIT FUNCTION

    colIdx = (mouseX - originX) \ cellSize
    IF colIdx >= 0 _ANDALSO colIdx < boardW THEN GetColumnFromMouse = colIdx
END FUNCTION

' Lays out Frame1, BoardPB, and the side panel controls to fit the current window size.
SUB LayoutUI
    DIM AS LONG formH, formW, frameH, frameW, logH, logTop, sideX

    IF Control(FourUp).Width < UI_MIN_FORM_W THEN Control(FourUp).Width = UI_MIN_FORM_W
    IF Control(FourUp).Height < UI_MIN_FORM_H THEN Control(FourUp).Height = UI_MIN_FORM_H

    formW = Control(FourUp).Width
    formH = Control(FourUp).Height

    frameW = formW - UI_SIDE_PANEL_W - UI_MARGIN * 3
    frameH = formH - UI_TOP_MENU_H - UI_MARGIN * 2
    sideX = UI_MARGIN + frameW + UI_MARGIN

    Control(Frame1).Left = UI_MARGIN
    Control(Frame1).Top = UI_TOP_MENU_H + UI_MARGIN
    Control(Frame1).Width = frameW
    Control(Frame1).Height = frameH

    Control(BoardPB).Left = UI_FRAME_PAD
    Control(BoardPB).Top = UI_FRAME_PAD
    Control(BoardPB).Width = frameW - UI_FRAME_PAD * 2
    Control(BoardPB).Height = frameH - UI_FRAME_PAD * 2

    Control(PlayerO).Left = sideX
    Control(PlayerO).Top = UI_TOP_MENU_H + UI_MARGIN
    Control(PlayerO).Width = UI_SIDE_PANEL_W

    Control(ComputerX).Left = sideX
    Control(ComputerX).Top = Control(PlayerO).Top + Control(PlayerO).Height + UI_MARGIN
    Control(ComputerX).Width = UI_SIDE_PANEL_W

    logTop = Control(ComputerX).Top + Control(ComputerX).Height + 5
    logH = formH - logTop - UI_MARGIN
    IF logH < 60 THEN logH = 60

    Control(LogListBox).Left = sideX
    Control(LogListBox).Top = logTop
    Control(LogListBox).Width = UI_SIDE_PANEL_W
    Control(LogListBox).Height = logH

    EnsureBoardCanvas

    Control(Frame1).Redraw = True
    Control(BoardPB).Redraw = True
    Control(PlayerO).Redraw = True
    Control(ComputerX).Redraw = True
    Control(LogListBox).Redraw = True
    __UI_ForceRedraw = True
END SUB

' Resizes the window proportionally for the active board dimensions while staying within desktop bounds.
SUB AutoSizeWindowForBoard (boardW AS LONG, boardH AS LONG)
    DIM AS LONG cellH, cellSize, cellW, formH, formW, frameH, frameW, maxCanvasH, maxCanvasW, maxFormH, maxFormW

    maxFormW = _DESKTOPWIDTH - 120
    maxFormH = _DESKTOPHEIGHT - 140
    IF maxFormW < UI_MIN_FORM_W THEN maxFormW = UI_MIN_FORM_W
    IF maxFormH < UI_MIN_FORM_H THEN maxFormH = UI_MIN_FORM_H

    maxCanvasW = maxFormW - UI_SIDE_PANEL_W - UI_MARGIN * 3 - UI_FRAME_PAD * 2 - UI_BOARD_PAD * 2
    maxCanvasH = maxFormH - UI_TOP_MENU_H - UI_MARGIN * 2 - UI_FRAME_PAD * 2 - UI_BOARD_PAD * 2 - UI_BOARD_HEADER_MAX_H

    cellW = maxCanvasW \ boardW
    cellH = maxCanvasH \ boardH
    cellSize = UI_BOARD_CELL_DEFAULT
    IF cellW < cellSize THEN cellSize = cellW
    IF cellH < cellSize THEN cellSize = cellH
    IF cellSize < UI_BOARD_CELL_MIN THEN cellSize = UI_BOARD_CELL_MIN

    frameW = boardW * cellSize + UI_BOARD_PAD * 2 + UI_FRAME_PAD * 2
    frameH = boardH * cellSize + UI_BOARD_HEADER_MAX_H + UI_BOARD_PAD * 2 + UI_FRAME_PAD * 2

    formW = UI_MARGIN + frameW + UI_MARGIN + UI_SIDE_PANEL_W + UI_MARGIN
    formH = UI_TOP_MENU_H + UI_MARGIN + frameH + UI_MARGIN
    IF formW < UI_MIN_FORM_W THEN formW = UI_MIN_FORM_W
    IF formH < UI_MIN_FORM_H THEN formH = UI_MIN_FORM_H

    Control(FourUp).Width = formW
    Control(FourUp).Height = formH
    LayoutUI
END SUB

' Updates the bulleted checkmark in the Game -> Board Size submenu.
SUB UpdateBoardSizeMenu
    SHARED Game_State AS Game

    DIM AS LONG boardH, boardW
    DIM matchedPreset AS _BYTE

    boardW = Game_GetBoardWidth(Game_State)
    boardH = Game_GetBoardHeight(Game_State)

    Control(BoardSize5x4).Value = False
    Control(BoardSize6x5).Value = False
    Control(BoardSize7x6).Value = False
    Control(BoardSize8x7).Value = False
    Control(BoardSize9x6).Value = False
    Control(BoardSizeCustom).Value = False

    IF boardW = 5 _ANDALSO boardH = 4 THEN
        Control(BoardSize5x4).Value = True
        matchedPreset = _TRUE
    ELSEIF boardW = 6 _ANDALSO boardH = 5 THEN
        Control(BoardSize6x5).Value = True
        matchedPreset = _TRUE
    ELSEIF boardW = 7 _ANDALSO boardH = 6 THEN
        Control(BoardSize7x6).Value = True
        matchedPreset = _TRUE
    ELSEIF boardW = 8 _ANDALSO boardH = 7 THEN
        Control(BoardSize8x7).Value = True
        matchedPreset = _TRUE
    ELSEIF boardW = 9 _ANDALSO boardH = 6 THEN
        Control(BoardSize9x6).Value = True
        matchedPreset = _TRUE
    END IF

    IF NOT matchedPreset THEN Control(BoardSizeCustom).Value = True
END SUB

' Draws the entire dynamic game board onto BoardPB.
SUB DrawGameBoard
    CONST COLOR_BG~& = _RGB32(28, 36, 52)
    CONST COLOR_BOARD~& = _RGB32(0, 68, 180)
    CONST COLOR_BOARD_BORDER~& = _RGB32(0, 40, 120)
    CONST COLOR_BOARD_HOVER~& = _RGB32(26, 98, 210)
    CONST COLOR_EMPTY_SLOT~& = _RGB32(18, 24, 38)
    CONST COLOR_PLAYER_O~& = _RGB32(224, 48, 48)
    CONST COLOR_PLAYER_X~& = _RGB32(244, 206, 40)
    CONST COLOR_WIN_RING_O~& = _RGB32(255, 255, 255)
    CONST COLOR_WIN_RING_X~& = _RGB32(0, 0, 0)
    CONST COLOR_COL_LABEL~& = _RGB32(210, 222, 240)

    SHARED Game_State AS Game

    DIM AS LONG boardH, boardW, canvasH, canvasW, cellSize, col, colX, cx, cy, gridH, gridW, headerH, labelW, originX, originY, previewR, radius, ringIdx, ringR, row, thickness
    DIM cellVal AS _UNSIGNED _BYTE
    DIM labelText AS STRING

    EnsureBoardCanvas
    IF Control(BoardPB).HelperCanvas >= -1 THEN EXIT SUB

    canvasW = Control(BoardPB).Width
    canvasH = Control(BoardPB).Height
    boardW = Game_GetBoardWidth(Game_State)
    boardH = Game_GetBoardHeight(Game_State)
    ComputeBoardLayout boardW, boardH, canvasW, canvasH, originX, originY, cellSize, headerH

    gridW = cellSize * boardW
    gridH = cellSize * boardH
    radius = (cellSize - 4) \ 2
    IF radius < 2 THEN radius = 2

    BeginDraw BoardPB
    CLS , COLOR_BG

    ' Draw board background and border
    LINE (originX - 1, originY - 1)-(originX + gridW, originY + gridH), COLOR_BOARD_BORDER, BF
    LINE (originX, originY)-(originX + gridW - 1, originY + gridH - 1), COLOR_BOARD, BF

    ' Highlight hovered valid column and draw floating preview disc in header strip
    IF HoverColumn >= 0 _ANDALSO HoverColumn < boardW _ANDALSO NOT GameBusy _ANDALSO NOT Game_IsGameOver(Game_State) _ANDALSO Game_GetPlayer(Game_State) = GAME_PLAYER_O THEN
        colX = originX + HoverColumn * cellSize
        LINE (colX, originY)-(colX + cellSize - 1, originY + gridH - 1), COLOR_BOARD_HOVER, BF
        previewR = radius
        IF previewR > (headerH - 4) \ 2 THEN previewR = (headerH - 4) \ 2
        DrawFilledCircle colX + cellSize \ 2, originY \ 2, previewR, COLOR_PLAYER_O
    END IF

    ' Draw column number hints in header strip when columns are wide enough
    IF cellSize >= 18 THEN
        _FONT Control(BoardPB).Font
        _PRINTMODE _KEEPBACKGROUND
        COLOR COLOR_COL_LABEL
        FOR col = 0 TO boardW - 1
            IF col <> HoverColumn _ORELSE GameBusy _ORELSE Game_IsGameOver(Game_State) THEN
                labelText = _TOSTR$(col + 1)
                labelW = _PRINTWIDTH(labelText)
                cx = originX + col * cellSize + (cellSize - labelW) \ 2
                cy = (originY - _FONTHEIGHT) \ 2
                _PRINTSTRING (cx, cy), labelText
            END IF
        NEXT col
    END IF

    ' Draw all board cells (row 0 is bottom)
    thickness = radius \ 3
    IF thickness < 2 THEN thickness = 2
    IF thickness > 4 THEN thickness = 4
    ringR = radius \ 2

    FOR col = 0 TO boardW - 1
        cx = originX + col * cellSize + cellSize \ 2
        FOR row = 0 TO boardH - 1
            cy = originY + (boardH - 1 - row) * cellSize + cellSize \ 2
            cellVal = Game_GetCell(Game_State, col, row)

            SELECT CASE cellVal
                CASE GAME_PLAYER_O_WIN
                    DrawFilledCircle cx, cy, radius, COLOR_PLAYER_O
                    FOR ringIdx = 0 TO thickness - 1
                        CIRCLE (cx, cy), ringR + ringIdx, COLOR_WIN_RING_O
                    NEXT ringIdx

                CASE GAME_PLAYER_X_WIN
                    DrawFilledCircle cx, cy, radius, COLOR_PLAYER_X
                    FOR ringIdx = 0 TO thickness - 1
                        CIRCLE (cx, cy), ringR + ringIdx, COLOR_WIN_RING_X
                    NEXT ringIdx

                CASE GAME_PLAYER_O
                    DrawFilledCircle cx, cy, radius, COLOR_PLAYER_O

                CASE GAME_PLAYER_X
                    DrawFilledCircle cx, cy, radius, COLOR_PLAYER_X

                CASE ELSE
                    DrawFilledCircle cx, cy, radius, COLOR_EMPTY_SLOT
            END SELECT
        NEXT row
    NEXT col

    EndDraw BoardPB
END SUB

' Updates hover state, board rendering, clocks, and log pane.
SUB UpdateUI
    SHARED Game_State AS Game

    DIM engineLog AS STRING

    IF NOT GameBusy _ANDALSO NOT Game_IsGameOver(Game_State) _ANDALSO Game_GetPlayer(Game_State) = GAME_PLAYER_O _ANDALSO __UI_HoveringID = BoardPB THEN
        HoverColumn = GetColumnFromMouse
        IF NOT Game_IsValidMove(Game_State, HoverColumn) THEN HoverColumn = GAME_INVALID_MOVE
    ELSE
        HoverColumn = GAME_INVALID_MOVE
    END IF

    ' Draw the game board
    IF Control(HelpMenuShowAIThinking).Value _ORELSE NOT GameBusy THEN DrawGameBoard

    ' Update the player and AI times
    Caption(PlayerTimeLB) = RIGHT$("0" + _TOSTR$(INT(PlayerTime / 3600)), 2) + ":" + RIGHT$("0" + _TOSTR$(INT((PlayerTime MOD 3600) / 60)), 2) + ":" + RIGHT$("0" + _TOSTR$(PlayerTime MOD 60), 2)
    Caption(ComputerTimeLB) = RIGHT$("0" + _TOSTR$(INT(ComputerTime / 3600)), 2) + ":" + RIGHT$("0" + _TOSTR$(INT((ComputerTime MOD 3600) / 60)), 2) + ":" + RIGHT$("0" + _TOSTR$(ComputerTime MOD 60), 2)

    ' Update the log pane
    engineLog = Game_GetEngineLog(Game_State)
    IF LEN(engineLog) > 0 THEN AddItem LogListBox, engineLog
END SUB

' Exits the game after checking with the user.
SUB OnExit
    SHARED Game_State AS Game

    IF NOT Game_IsGameOver(Game_State) _ANDALSO Game_GetMoveCount(Game_State) > 0 THEN
        IF MessageBox("A game is in progress.\nAre you sure you want to quit now?", Caption(FourUp), MsgBox_YesNo OR MsgBox_Question) = MsgBox_No THEN
            IF __UI_UnloadSignal THEN __UI_UnloadSignal = False
            EXIT SUB
        END IF
    END IF

    IF NOT __UI_UnloadSignal THEN SYSTEM
END SUB

' Starts a new game. If a game is active then it checks with the user before resetting everything.
SUB OnNewGame
    SHARED Game_State AS Game

    IF NOT Game_IsGameOver(Game_State) _ANDALSO Game_GetMoveCount(Game_State) > 0 THEN
        IF MessageBox("A game is in progress.\nAre you sure you want to end this game?", Caption(FourUp), MsgBox_YesNo OR MsgBox_Question) = MsgBox_No THEN
            EXIT SUB
        END IF
    END IF

    Game_Reset Game_State
    PlayerTime = 0!
    ComputerTime = 0!
    HoverColumn = GAME_INVALID_MOVE
    Caption(PlayerLastMoveLB) = "0"
    Caption(ComputerLastMoveLB) = "0"
    ResetList LogListBox
    UpdateUI
END SUB

' Changes the board dimensions after confirming any active game and warning on large/deep combos.
SUB OnBoardSizeChange (newWidth AS LONG, newHeight AS LONG)
    SHARED Game_State AS Game

    DIM currentDepth AS LONG

    IF Game_GetBoardWidth(Game_State) = newWidth _ANDALSO Game_GetBoardHeight(Game_State) = newHeight THEN
        EXIT SUB
    END IF

    currentDepth = Game_GetSolverMaxDepth(Game_State)
    IF newWidth * newHeight >= 80 _ANDALSO currentDepth > 6 THEN
        IF MessageBox("A " + _TOSTR$(newWidth) + " x " + _TOSTR$(newHeight) + " board at difficulty " + _TOSTR$(currentDepth) + " may slow down the AI.\n\nContinue?", Caption(FourUp) + " - Board Size", MsgBox_YesNo OR MsgBox_Question) = MsgBox_No THEN
            EXIT SUB
        END IF
    END IF

    IF NOT Game_IsGameOver(Game_State) _ANDALSO Game_GetMoveCount(Game_State) > 0 THEN
        IF MessageBox("A game is in progress.\nAre you sure you want to resize and start a new game?", Caption(FourUp) + " - Board Size", MsgBox_YesNo OR MsgBox_Question) = MsgBox_No THEN
            EXIT SUB
        END IF
    END IF

    Game_Initialize Game_State, newWidth, newHeight, currentDepth
    PlayerTime = 0!
    ComputerTime = 0!
    HoverColumn = GAME_INVALID_MOVE
    Caption(PlayerLastMoveLB) = "0"
    Caption(ComputerLastMoveLB) = "0"
    ResetList LogListBox
    UpdateBoardSizeMenu
    AutoSizeWindowForBoard newWidth, newHeight
    UpdateUI
END SUB

' Handles a player move in the given zero-based column followed by the AI response.
SUB OnColumnClick (columnIndex AS LONG)
    SHARED Game_State AS Game

    DIM aiMove AS LONG
    DIM marked AS _BYTE
    DIM winner AS _UNSIGNED _BYTE

    ' Don't allow reentry or moves outside the player's turn
    IF GameBusy _ORELSE Game_IsGameOver(Game_State) _ORELSE Game_GetPlayer(Game_State) = GAME_PLAYER_X THEN EXIT SUB
    IF NOT Game_IsValidMove(Game_State, columnIndex) THEN EXIT SUB

    GameBusy = True

    ' Player's move
    IF Game_PlayMove(Game_State, columnIndex) THEN
        Caption(PlayerLastMoveLB) = _TOSTR$(columnIndex + 1)

        winner = Game_GetWinner(Game_State)
        IF winner <> GAME_PLAYER_NONE THEN marked = Game_MarkWinningLine(Game_State)

        DrawGameBoard

        IF winner = GAME_PLAYER_O THEN
            AddItem LogListBox, "You win!"
            Caption(PlayerScoreLB) = _TOSTR$(VAL(Caption(PlayerScoreLB)) + 1)
            MessageBox "You win!", Caption(FourUp), MsgBox_Information
            GameBusy = False
            OnNewGame
            EXIT SUB
        ELSEIF Game_IsBoardFull(Game_State) THEN
            AddItem LogListBox, "It's a draw!"
            MessageBox "It's a draw!", Caption(FourUp), MsgBox_Information
            GameBusy = False
            OnNewGame
            EXIT SUB
        END IF

        ' Computer's move
        AddItem LogListBox, "Thinking..."
        aiMove = Game_GetBestMove(Game_State)
        IF aiMove <> GAME_INVALID_MOVE _ANDALSO Game_PlayMove(Game_State, aiMove) THEN
            Caption(ComputerLastMoveLB) = _TOSTR$(aiMove + 1)

            winner = Game_GetWinner(Game_State)
            IF winner <> GAME_PLAYER_NONE THEN marked = Game_MarkWinningLine(Game_State)

            DrawGameBoard

            IF winner = GAME_PLAYER_X THEN
                AddItem LogListBox, "I win!"
                Caption(ComputerScoreLB) = _TOSTR$(VAL(Caption(ComputerScoreLB)) + 1)
                MessageBox "I win!", Caption(FourUp), MsgBox_Information
                GameBusy = False
                OnNewGame
                EXIT SUB
            ELSEIF Game_IsBoardFull(Game_State) THEN
                AddItem LogListBox, "It's a draw!"
                MessageBox "It's a draw!", Caption(FourUp), MsgBox_Information
                GameBusy = False
                OnNewGame
                EXIT SUB
            END IF
        ELSE
            ERROR _ERR_INTERNAL_ERROR
        END IF
    END IF

    GameBusy = False
END SUB

': Event procedures: ---------------------------------------------------------------
SUB __UI_BeforeInit
    SHARED Game_State AS Game

    HoverColumn = GAME_INVALID_MOVE
    ' This will create a 7 x 6 grid game with the default solver search depth
    Game_Initialize Game_State, 7, 6, 0
END SUB

SUB __UI_OnLoad
    SHARED Game_State AS Game

    UpdateBoardSizeMenu
    AutoSizeWindowForBoard Game_GetBoardWidth(Game_State), Game_GetBoardHeight(Game_State)
    OnNewGame
    Caption(ComputerScoreLB) = "0"
    Caption(PlayerScoreLB) = "0"
END SUB

SUB __UI_BeforeUpdateDisplay
    SHARED Game_State AS Game

    'This event occurs at approximately 60 frames per second.
    'You can change the update frequency by calling SetFrameRate DesiredRate%

    UpdateUI

    IF NOT Game_IsGameOver(Game_State) THEN
        IF Game_GetPlayer(Game_State) = GAME_PLAYER_X THEN
            IF Game_GetMoveCount(Game_State) > 0 _ANDALSO GameBusy THEN ComputerTime = ComputerTime + __UI_FrameRate
        ELSE
            IF Game_GetMoveCount(Game_State) > 0 _ANDALSO NOT GameBusy THEN PlayerTime = PlayerTime + __UI_FrameRate
        END IF
    END IF
END SUB

SUB __UI_BeforeUnload
    OnExit
END SUB

SUB __UI_Click (id AS LONG)
    SHARED Game_State AS Game

    DIM AS LONG colIdx, customH, customW, depth
    DIM AS STRING depthStr, heightStr, widthStr

    SELECT CASE id
        CASE BoardPB
            colIdx = GetColumnFromMouse
            IF colIdx <> GAME_INVALID_MOVE THEN OnColumnClick colIdx

        CASE GameMenuExit
            OnExit

        CASE HelpMenuAboutFourUp
            MessageBox "Four Up: Classic Connect 4 game\n\nCopyright (c) 2024 Samuel Gomes\n\nhttps://github.com/a740g/", Caption(FourUp) + " - About", MsgBox_Information

        CASE GameMenuUndo
            IF NOT GameBusy _ANDALSO Game_GetPlayer(Game_State) = GAME_PLAYER_O _ANDALSO Game_GetMoveCount(Game_State) > 1 THEN
                GameBusy = True
                Game_UndoMove Game_State ' undo AI move
                Game_UndoMove Game_State ' undo player move
                GameBusy = False
            END IF

        CASE GameMenuNew
            OnNewGame

        CASE GameMenuDifficulty
            __UI_DoEvents ' let the interface redraw before the inputbox kicks in
            depthStr = _INPUTBOX$(Caption(FourUp) + " - Difficulty", "Enter search depth (>= 1):", _TOSTR$(Game_GetSolverMaxDepth(Game_State)))
            IF LEN(depthStr) > 0 THEN
                IF ParsePositiveInt(depthStr, depth) THEN
                    IF depth > 10 THEN
                        IF MessageBox("Difficulty level " + _TOSTR$(depth) + " may slow down the game.\n\nAre you sure?", Caption(FourUp) + " - Difficulty", MsgBox_YesNo OR MsgBox_Question) = MsgBox_Yes THEN
                            Game_SetSolverMaxDepth Game_State, depth
                        END IF
                    ELSE
                        Game_SetSolverMaxDepth Game_State, depth
                    END IF
                ELSE
                    MessageBox "Invalid value: " + depthStr + "\nEnter a positive whole number.", Caption(FourUp) + " - Difficulty", MsgBox_Exclamation
                END IF
            END IF

        CASE BoardSize5x4
            OnBoardSizeChange 5, 4

        CASE BoardSize6x5
            OnBoardSizeChange 6, 5

        CASE BoardSize7x6
            OnBoardSizeChange 7, 6

        CASE BoardSize8x7
            OnBoardSizeChange 8, 7

        CASE BoardSize9x6
            OnBoardSizeChange 9, 6

        CASE BoardSizeCustom
            __UI_DoEvents
            widthStr = _INPUTBOX$(Caption(FourUp) + " - Custom Board Size", "Enter board width (" + _TOSTR$(BOARD_MIN_WIDTH) + " to " + _TOSTR$(BOARD_MAX_WIDTH) + "):", _TOSTR$(Game_GetBoardWidth(Game_State)))
            IF LEN(widthStr) > 0 THEN
                IF NOT ParsePositiveInt(widthStr, customW) _ORELSE customW < BOARD_MIN_WIDTH _ORELSE customW > BOARD_MAX_WIDTH THEN
                    MessageBox "Width must be a whole number between " + _TOSTR$(BOARD_MIN_WIDTH) + " and " + _TOSTR$(BOARD_MAX_WIDTH) + ".", Caption(FourUp) + " - Custom Board Size", MsgBox_Exclamation
                ELSE
                    heightStr = _INPUTBOX$(Caption(FourUp) + " - Custom Board Size", "Enter board height (" + _TOSTR$(BOARD_MIN_HEIGHT) + " to " + _TOSTR$(BOARD_MAX_HEIGHT) + "):", _TOSTR$(Game_GetBoardHeight(Game_State)))
                    IF LEN(heightStr) > 0 THEN
                        IF NOT ParsePositiveInt(heightStr, customH) _ORELSE customH < BOARD_MIN_HEIGHT _ORELSE customH > BOARD_MAX_HEIGHT THEN
                            MessageBox "Height must be a whole number between " + _TOSTR$(BOARD_MIN_HEIGHT) + " and " + _TOSTR$(BOARD_MAX_HEIGHT) + ".", Caption(FourUp) + " - Custom Board Size", MsgBox_Exclamation
                        ELSE
                            OnBoardSizeChange customW, customH
                        END IF
                    END IF
                END IF
            END IF

        CASE HelpMenuHowTo
            MessageBox "Four Up (also known as Connect Four, Plot Four, Find Four, Captain's Mistress, Four in a Row, Drop Four, and Gravitrips in the Soviet Union) is a two-player connection board game, in which the players choose a color and then take turns dropping colored discs into a vertically suspended grid. The pieces fall straight down, occupying the lowest available space within the column. The objective of the game is to be the first to form a horizontal, vertical, or diagonal line of four of one's own discs.", Caption(FourUp) + " - How To", MsgBox_Information

        CASE HelpMenuShowAIThinking
            Control(HelpMenuShowAIThinking).Value = NOT Control(HelpMenuShowAIThinking).Value

        CASE HelpMenuGiveMeAHint
            IF NOT GameBusy _ANDALSO NOT Game_IsGameOver(Game_State) THEN
                GameBusy = True
                colIdx = Game_GetBestMove(Game_State)
                IF colIdx <> GAME_INVALID_MOVE THEN
                    MessageBox "Try column " + _TOSTR$(colIdx + 1) + ".", Caption(FourUp) + " - Hint", MsgBox_Information
                END IF
                GameBusy = False
            END IF
    END SELECT
END SUB

SUB __UI_MouseEnter (id AS LONG)
    SELECT CASE id
        CASE BoardPB
    END SELECT
END SUB

SUB __UI_MouseLeave (id AS LONG)
    SELECT CASE id
        CASE BoardPB
            HoverColumn = GAME_INVALID_MOVE
    END SELECT
END SUB

SUB __UI_FocusIn (id AS LONG)
    SELECT CASE id
        CASE BoardPB
    END SELECT
END SUB

SUB __UI_FocusOut (id AS LONG)
    SELECT CASE id
        CASE BoardPB
    END SELECT
END SUB

SUB __UI_MouseDown (id AS LONG)
    SELECT CASE id
        CASE BoardPB
    END SELECT
END SUB

SUB __UI_MouseUp (id AS LONG)
    SELECT CASE id
        CASE BoardPB
    END SELECT
END SUB

SUB __UI_KeyPress (id AS LONG)
    SHARED Game_State AS Game

    DIM colIdx AS LONG

    IF __UI_KeyHit >= 49 _ANDALSO __UI_KeyHit <= 57 THEN
        colIdx = __UI_KeyHit - 49
        IF colIdx < Game_GetBoardWidth(Game_State) THEN
            OnColumnClick colIdx
        END IF
    END IF

    SELECT CASE id
        CASE BoardPB
    END SELECT
END SUB

SUB __UI_TextChanged (id AS LONG)
    SELECT CASE id
        CASE LogListBox
    END SELECT
END SUB

SUB __UI_ValueChanged (id AS LONG)
    SELECT CASE id
        CASE LogListBox
    END SELECT
END SUB

SUB __UI_FormResized
    LayoutUI
    DrawGameBoard
END SUB
