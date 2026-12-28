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

CONST APP_VERSION = "8.0.2"
CONST BOARD_MIN_WIDTH& = 4&
CONST BOARD_MAX_WIDTH& = 16&
CONST BOARD_MIN_HEIGHT& = 4&
CONST BOARD_MAX_HEIGHT& = 12&
CONST SETTINGS_SECTION = "Settings"
CONST SETTINGS_DEFAULT_THEME = "light"
CONST SETTINGS_MAX_DEPTH& = 64&
CONST UI_MARGIN& = 10&
CONST UI_TOP_MENU_H& = 23&
CONST UI_SIDE_PANEL_W& = 221&
CONST UI_FRAME_PAD& = 5&
CONST UI_MIN_FORM_W& = 530&
CONST UI_MIN_FORM_H& = 336&
CONST UI_BOARD_CELL_DEFAULT& = 38&
CONST UI_BOARD_CELL_MIN& = 18&
CONST UI_BOARD_PAD& = 6&

': Controls' IDs: ------------------------------------------------------------------
DIM SHARED FourUp AS LONG
DIM SHARED GameMenu AS LONG
DIM SHARED HelpMenu AS LONG
DIM SHARED Frame1 AS LONG
DIM SHARED PlayerO AS LONG
DIM SHARED ComputerX AS LONG
DIM SHARED GameMenuNew AS LONG
DIM SHARED GameMenuMode AS LONG
DIM SHARED ModeHumanVsAI AS LONG
DIM SHARED ModeTwoPlayers AS LONG
DIM SHARED GameMenuDifficulty AS LONG
DIM SHARED DiffEasy AS LONG
DIM SHARED DiffMedium AS LONG
DIM SHARED DiffHard AS LONG
DIM SHARED DiffExpert AS LONG
DIM SHARED DiffMaster AS LONG
DIM SHARED DiffCustom AS LONG
DIM SHARED GameMenuBoardSize AS LONG
DIM SHARED BoardSize5x4 AS LONG
DIM SHARED BoardSize6x5 AS LONG
DIM SHARED BoardSize7x6 AS LONG
DIM SHARED BoardSize8x7 AS LONG
DIM SHARED BoardSize9x6 AS LONG
DIM SHARED BoardSizeCustom AS LONG
DIM SHARED GameMenuFirstMove AS LONG
DIM SHARED FirstMovePlayer AS LONG
DIM SHARED FirstMoveComputer AS LONG
DIM SHARED GameMenuTheme AS LONG
DIM SHARED ThemeLight AS LONG
DIM SHARED ThemeDark AS LONG
DIM SHARED ThemeXP AS LONG
DIM SHARED GameMenuUndo AS LONG
DIM SHARED GameMenuResetScores AS LONG
DIM SHARED GameMenuExit AS LONG
DIM SHARED HelpMenuHowTo AS LONG
DIM SHARED HelpMenuShowSearchStats AS LONG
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
DIM SHARED AS _UNSIGNED _INTEGER64 PlayerTimeMs, ComputerTimeMs, LastClockTick
DIM SHARED AS LONG PlayerScore, ComputerScore
DIM SHARED AS LONG HoverColumn, HintColumn
DIM SHARED AS _UNSIGNED _BYTE HumanPlayer, ComputerPlayer
DIM SHARED AS _BYTE GameBusy, TwoPlayerMode, ComputerGoesFirst, ShowSearchStats
DIM SHARED AS _BYTE BoardDirty, PrevBusy, PrevGameOver
DIM SHARED AS LONG PrevHoverColumn, PrevHintColumn, PrevMoveCount, PrevCanvasW, PrevCanvasH
DIM SHARED AS _BYTE AnimActive
DIM SHARED AS LONG AnimCol, AnimRow, AnimPixelY
DIM SHARED AnimPlayer AS _UNSIGNED _BYTE
DIM SHARED ThemeName AS STRING

': External modules: ---------------------------------------------------------------
'$INCLUDE:'./InForm/InFormCommon.bi'
'$INCLUDE:'FourUpEngine.bi'
'$INCLUDE:'./InForm/InForm.bi'
'$INCLUDE:'FourUp.frm'
'$INCLUDE:'./InForm/InForm.ui'
'$INCLUDE:'FourUpEngine.bm'

DIM Game_State AS Game

': Custom procedures: --------------------------------------------------------------
' Draws a filled circle centered at (cx, cy) with radius r and color c.
SUB DrawFilledCircle (cx AS LONG, cy AS LONG, r AS LONG, c AS _UNSIGNED LONG)
    $CHECKING:OFF

    IF r <= 0 THEN
        PSET (cx, cy), c
        EXIT SUB
    END IF

    DIM AS LONG r2, x, dx, dy
    r2 = r * r

    LINE (cx, cy - r)-(cx, cy + r), c

    FOR x = 1 TO r
        dx = x * x
        dy = INT(SQR(r2 - dx))
        LINE (cx - x, cy - dy)-(cx - x, cy + dy), c
        LINE (cx + x, cy - dy)-(cx + x, cy + dy), c
    NEXT x

    $CHECKING:ON
END SUB

' Draws a recessed empty board slot for a tactile Connect 4 look.
SUB DrawRecessedSlot (cx AS LONG, cy AS LONG, r AS LONG, holeColor AS _UNSIGNED LONG, rimColor AS _UNSIGNED LONG, lipColor AS _UNSIGNED LONG)
    DrawFilledCircle cx, cy, r, holeColor
    IF r >= 6 THEN
        CIRCLE (cx, cy), r, rimColor
        CIRCLE (cx, cy + 1), r - 1, lipColor, , , 0.9
    END IF
END SUB

' Draws a shaded, beveled game disc with a subtle top-left specular highlight.
SUB DrawBeveledDisc (cx AS LONG, cy AS LONG, r AS LONG, bodyColor AS _UNSIGNED LONG, rimColor AS _UNSIGNED LONG, hiColor AS _UNSIGNED LONG)
    DIM AS LONG hiOff, hiR

    DrawFilledCircle cx, cy, r, rimColor
    IF r >= 4 THEN
        DrawFilledCircle cx, cy, r - 1, bodyColor
    ELSE
        DrawFilledCircle cx, cy, r, bodyColor
    END IF

    IF r >= 6 THEN
        hiOff = r \ 3
        hiR = r \ 4
        IF hiR < 1 THEN hiR = 1
        DrawFilledCircle cx - hiOff, cy - hiOff, hiR, hiColor
    END IF
END SUB

' Formats elapsed milliseconds cleanly as HH:MM:SS.
FUNCTION FormatClock$ (elapsedMs AS _UNSIGNED _INTEGER64)
    DIM totalSec AS _UNSIGNED _INTEGER64
    DIM AS LONG hours, mins, secs

    totalSec = elapsedMs \ TIME_TICKS_PER_SECOND
    hours = totalSec \ 3600
    mins = (totalSec \ 60) MOD 60
    secs = totalSec MOD 60
    FormatClock$ = RIGHT$("0" + _TOSTR$(hours), 2) + ":" + RIGHT$("0" + _TOSTR$(mins), 2) + ":" + RIGHT$("0" + _TOSTR$(secs), 2)
END FUNCTION

' Advances the active human clock using monotonic millisecond ticks.
' AI thinking time is measured directly inside PerformComputerMove so blocking searches are counted accurately.
SUB UpdateClocks
    SHARED Game_State AS Game

    DIM AS _UNSIGNED _INTEGER64 nowTick, elapsedMs

    nowTick = Time_GetTicks
    IF LastClockTick = 0 _ORELSE GameBusy _ORELSE Game_IsGameOver(Game_State) _ORELSE Game_GetMoveCount(Game_State) = 0 THEN
        LastClockTick = nowTick
        EXIT SUB
    END IF

    IF nowTick > LastClockTick THEN
        elapsedMs = nowTick - LastClockTick
        IF Game_GetPlayer(Game_State) = ComputerPlayer THEN
            IF TwoPlayerMode THEN ComputerTimeMs = ComputerTimeMs + elapsedMs
        ELSE
            PlayerTimeMs = PlayerTimeMs + elapsedMs
        END IF
    END IF

    LastClockTick = nowTick
END SUB

' Formats large node counts compactly for the narrow log pane (e.g., 16.4k, 1.2M).
FUNCTION FormatNodeCount$ (nodes AS _UNSIGNED _INTEGER64)
    IF nodes >= 1000000 THEN
        FormatNodeCount$ = _TOSTR$(INT(nodes / 100000) / 10) + "M"
    ELSEIF nodes >= 1000 THEN
        FormatNodeCount$ = _TOSTR$(INT(nodes / 100) / 10) + "k"
    ELSE
        FormatNodeCount$ = _TOSTR$(nodes)
    END IF
END FUNCTION

' Adds a log entry to LogListBox, word-wrapping to its visible pixel width (reserving vertical scrollbar space).
SUB AddLogLine (text AS STRING, contIndent AS STRING)
    DIM AS LONG captionIndent, maxTextW, prevFont, spacePos, splitPos, textLen
    DIM AS STRING effIndent, lineOut, remaining

    IF LEN(text) = 0 THEN EXIT SUB

    prevFont = _FONT
    IF Control(LogListBox).Font > 0 THEN
        _FONT Control(LogListBox).Font
    ELSEIF Control(FourUp).Font > 0 THEN
        _FONT Control(FourUp).Font
    END IF

    IF Control(LogListBox).HasBorder THEN
        captionIndent = __UI_DefaultCaptionIndent + Control(LogListBox).BorderSize
    ELSE
        captionIndent = 0
    END IF

    ' Match __UI_DrawListBox left indent (captionIndent * 2) and reserve scrollbar + right margin.
    maxTextW = Control(LogListBox).Width - captionIndent * 3 - __UI_ScrollbarWidth - 4
    IF maxTextW < 40 THEN maxTextW = 40

    effIndent = contIndent
    IF LEN(effIndent) > 0 _ANDALSO __UI_PrintWidth(effIndent) >= maxTextW \ 2 THEN effIndent = ""

    remaining = text
    DO WHILE LEN(remaining) > 0
        IF __UI_PrintWidth(remaining) <= maxTextW THEN
            AddItem LogListBox, remaining
            EXIT DO
        END IF

        textLen = LEN(remaining)
        splitPos = 0
        FOR spacePos = 1 TO textLen
            IF MID$(remaining, spacePos, 1) = " " THEN
                IF __UI_PrintWidth(LEFT$(remaining, spacePos - 1)) <= maxTextW THEN
                    splitPos = spacePos
                ELSE
                    EXIT FOR
                END IF
            END IF
        NEXT spacePos

        ' Avoid breaking on leading indentation spaces when the first word itself overflows.
        IF splitPos > 0 _ANDALSO LEN(_TRIM$(LEFT$(remaining, splitPos - 1))) = 0 THEN
            splitPos = 0
        END IF

        IF splitPos > 0 THEN
            lineOut = LEFT$(remaining, splitPos - 1)
            remaining = LTRIM$(MID$(remaining, splitPos + 1))
        ELSE
            ' No space boundary fits: slice the longest character prefix that fits.
            splitPos = 1
            FOR spacePos = 2 TO textLen
                IF __UI_PrintWidth(LEFT$(remaining, spacePos)) <= maxTextW THEN
                    splitPos = spacePos
                ELSE
                    EXIT FOR
                END IF
            NEXT spacePos
            lineOut = LEFT$(remaining, splitPos)
            remaining = MID$(remaining, splitPos + 1)
        END IF

        AddItem LogListBox, lineOut
        IF LEN(remaining) > 0 THEN remaining = effIndent + remaining
    LOOP

    IF prevFont > 0 THEN _FONT prevFont
END SUB

' Logs formatted AI search stats (score, nodes, and principal variation) wrapped to fit LogListBox.
SUB LogSearchStats ()
    SHARED Game_State AS Game

    DIM pvText AS STRING

    AddLogLine "  score=" + _TOSTR$(Game_GetLastScore(Game_State)) + " nodes=" + FormatNodeCount$(Game_GetLastNodes(Game_State)), "    "
    pvText = Game_GetLastPV(Game_State)
    IF LEN(pvText) > 0 THEN AddLogLine "  pv=[" + pvText + "]", "    "
END SUB

' Strictly parses a non-negative base-10 integer (rejects empty strings, signs, decimals, trailing text, or overflow).
FUNCTION ParseNonNegativeInt (text AS STRING, result AS LONG) AS _BYTE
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

    result = value
    ParseNonNegativeInt = _TRUE
END FUNCTION

' Strictly parses a positive base-10 integer (rejects empty strings, zero, signs, decimals, trailing text, or overflow).
FUNCTION ParsePositiveInt (text AS STRING, result AS LONG) AS _BYTE
    DIM value AS LONG

    IF NOT ParseNonNegativeInt(text, value) THEN EXIT FUNCTION
    IF value <= 0 THEN EXIT FUNCTION
    result = value
    ParsePositiveInt = _TRUE
END FUNCTION

' Returns the path to FourUp.ini beside the executable.
FUNCTION GetSettingsPath$ ()
    DIM baseDir AS STRING

    baseDir = _STARTDIR$
    IF LEN(baseDir) > 0 _ANDALSO RIGHT$(baseDir, 1) <> "/" _ANDALSO RIGHT$(baseDir, 1) <> "\" THEN
        baseDir = baseDir + "/"
    END IF

    GetSettingsPath$ = baseDir + "FourUp.ini"
END FUNCTION

' Reads and strictly validates an integer setting from FourUp.ini, falling back to defaultVal on error.
FUNCTION ReadValidatedSetting (filePath AS STRING, keyName AS STRING, minVal AS LONG, maxVal AS LONG, defaultVal AS LONG) AS LONG
    DIM rawVal AS STRING
    DIM parsed AS LONG

    rawVal = Ini_ReadSetting$(filePath, SETTINGS_SECTION, keyName)
    IF Ini_GetCode& <> INI_INFO_SUCCESS THEN
        ReadValidatedSetting = defaultVal
        EXIT FUNCTION
    END IF

    IF NOT ParseNonNegativeInt(rawVal, parsed) _ORELSE parsed < minVal _ORELSE parsed > maxVal THEN
        ReadValidatedSetting = defaultVal
        EXIT FUNCTION
    END IF

    ReadValidatedSetting = parsed
END FUNCTION

' Reads and validates the theme setting from FourUp.ini, falling back to light.
FUNCTION ReadValidatedTheme$ (filePath AS STRING)
    DIM rawVal AS STRING

    rawVal = LCASE$(_TRIM$(Ini_ReadSetting$(filePath, SETTINGS_SECTION, "Theme")))
    IF Ini_GetCode& <> INI_INFO_SUCCESS THEN
        ReadValidatedTheme$ = SETTINGS_DEFAULT_THEME
        EXIT FUNCTION
    END IF

    SELECT CASE rawVal
        CASE "light", "dark", "xp"
            ReadValidatedTheme$ = rawVal
        CASE ELSE
            ReadValidatedTheme$ = SETTINGS_DEFAULT_THEME
    END SELECT
END FUNCTION

' Loads and validates persisted game settings from FourUp.ini.
SUB LoadSettings (initWidth AS LONG, initHeight AS LONG, initDepth AS LONG)
    DIM iniPath AS STRING

    iniPath = GetSettingsPath$
    initWidth = ReadValidatedSetting(iniPath, "BoardWidth", BOARD_MIN_WIDTH, BOARD_MAX_WIDTH, GAME_DEFAULT_WIDTH)
    initHeight = ReadValidatedSetting(iniPath, "BoardHeight", BOARD_MIN_HEIGHT, BOARD_MAX_HEIGHT, GAME_DEFAULT_HEIGHT)
    initDepth = ReadValidatedSetting(iniPath, "Difficulty", 1, SETTINGS_MAX_DEPTH, GAME_DEFAULT_DEPTH)
    TwoPlayerMode = (ReadValidatedSetting(iniPath, "TwoPlayer", 0, 1, 0) = 1)
    ComputerGoesFirst = (ReadValidatedSetting(iniPath, "ComputerFirst", 0, 1, 0) = 1)
    ShowSearchStats = (ReadValidatedSetting(iniPath, "ShowSearchStats", 0, 1, 0) = 1)
    ThemeName = ReadValidatedTheme$(iniPath)
    ' Use Ini_Release instead of Ini_Close: Ini_Close unconditionally commits __ini.newFile,
    ' which is empty after reads and would truncate an existing FourUp.ini to zero bytes.
    Ini_Release iniPath
END SUB

' Saves current game settings to FourUp.ini (auto-committed per change) and releases the handle.
SUB SaveSettings ()
    SHARED Game_State AS Game

    DIM iniPath AS STRING

    iniPath = GetSettingsPath$
    Ini_WriteSetting iniPath, SETTINGS_SECTION, "BoardWidth", _TOSTR$(Game_GetBoardWidth(Game_State))
    Ini_WriteSetting iniPath, SETTINGS_SECTION, "BoardHeight", _TOSTR$(Game_GetBoardHeight(Game_State))
    Ini_WriteSetting iniPath, SETTINGS_SECTION, "Difficulty", _TOSTR$(Game_GetSolverMaxDepth(Game_State))
    Ini_WriteSetting iniPath, SETTINGS_SECTION, "TwoPlayer", _IIF(TwoPlayerMode, "1", "0")
    Ini_WriteSetting iniPath, SETTINGS_SECTION, "ComputerFirst", _IIF(ComputerGoesFirst, "1", "0")
    Ini_WriteSetting iniPath, SETTINGS_SECTION, "ShowSearchStats", _IIF(ShowSearchStats, "1", "0")
    Ini_WriteSetting iniPath, SETTINGS_SECTION, "Theme", ThemeName
    ' Use Ini_Release instead of Ini_Close to avoid truncating FourUp.ini if all values matched.
    Ini_Release iniPath
END SUB

' Recreates BoardPB's helper canvas whenever its control size changes.
SUB EnsureBoardCanvas
    DIM AS LONG canvasW, canvasH

    canvasW = Control(BoardPB).Width
    canvasH = Control(BoardPB).Height
    IF canvasW < 1 _ORELSE canvasH < 1 THEN EXIT SUB

    IF Control(BoardPB).HelperCanvas >= -1 THEN
        LoadImage Control(BoardPB), ""
        BoardDirty = _TRUE
    ELSEIF _WIDTH(Control(BoardPB).HelperCanvas) <> canvasW _ORELSE _HEIGHT(Control(BoardPB).HelperCanvas) <> canvasH THEN
        LoadImage Control(BoardPB), ""
        BoardDirty = _TRUE
    END IF
END SUB

' Computes board drawing geometry shared by rendering, animation, hover preview, and click hit-testing.
SUB ComputeBoardLayout (boardW AS LONG, boardH AS LONG, canvasW AS LONG, canvasH AS LONG, originX AS LONG, originY AS LONG, cellSize AS LONG, headerH AS LONG)
    DIM AS LONG availW, availH, gridH, gridW, maxCellH, maxCellW, totalH

    ' Reserve one full cell row above the grid so the preview and falling discs always match board disc size.
    availW = canvasW - UI_BOARD_PAD * 2
    availH = canvasH - UI_BOARD_PAD * 2
    IF availW < boardW THEN availW = boardW
    IF availH < boardH + 1 THEN availH = boardH + 1

    maxCellW = availW \ boardW
    maxCellH = availH \ (boardH + 1)
    cellSize = maxCellW
    IF maxCellH < cellSize THEN cellSize = maxCellH
    IF cellSize < 6 THEN cellSize = 6

    headerH = cellSize
    gridW = cellSize * boardW
    gridH = cellSize * boardH
    totalH = gridH + headerH
    originX = (canvasW - gridW) \ 2
    originY = (canvasH - totalH) \ 2 + headerH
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

' Finds the column and row of the most recently dropped disc, or -1 if no moves exist.
SUB GetLastMovePosition (lastCol AS LONG, lastRow AS LONG)
    SHARED Game_State AS Game

    DIM AS LONG moveCount, row

    lastCol = GAME_INVALID_MOVE
    lastRow = -1

    moveCount = Game_GetMoveCount(Game_State)
    IF moveCount <= 0 THEN EXIT SUB

    lastCol = Game_GetMoveAt(Game_State, moveCount - 1)
    IF lastCol = GAME_INVALID_MOVE THEN EXIT SUB

    FOR row = Game_GetBoardHeight(Game_State) - 1 TO 0 STEP -1
        IF Game_GetCell(Game_State, lastCol, row) <> GAME_PLAYER_NONE THEN
            lastRow = row
            EXIT SUB
        END IF
    NEXT row
END SUB

' Refreshes the player and computer Last Move labels from move history (useful after Undo/Reset).
SUB UpdateLastMoveLabels
    SHARED Game_State AS Game

    DIM AS LONG aiLast, humanLast, i, moveCol, moveCount
    DIM movePlayer AS _UNSIGNED _BYTE

    humanLast = 0
    aiLast = 0
    moveCount = Game_GetMoveCount(Game_State)

    FOR i = 0 TO moveCount - 1
        moveCol = Game_GetMoveAt(Game_State, i)
        IF (i AND 1) = 0 THEN
            movePlayer = GAME_PLAYER_O
        ELSE
            movePlayer = GAME_PLAYER_X
        END IF

        IF movePlayer = HumanPlayer THEN
            humanLast = moveCol + 1
        ELSE
            aiLast = moveCol + 1
        END IF
    NEXT i

    Caption(PlayerLastMoveLB) = _TOSTR$(humanLast)
    Caption(ComputerLastMoveLB) = _TOSTR$(aiLast)
END SUB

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
    BoardDirty = _TRUE

    Control(Frame1).Redraw = True
    Control(BoardPB).Redraw = True
    Control(PlayerO).Redraw = True
    Control(ComputerX).Redraw = True
    Control(LogListBox).Redraw = True
    __UI_ForceRedraw = True
END SUB

' Computes the ideal window size for the given board dimensions while staying within desktop bounds.
SUB ComputeFormSizeForBoard (boardW AS LONG, boardH AS LONG, formW AS LONG, formH AS LONG)
    DIM AS LONG cellH, cellSize, cellW, frameH, frameW, maxCanvasH, maxCanvasW, maxFormH, maxFormW

    maxFormW = _DESKTOPWIDTH - 120
    maxFormH = _DESKTOPHEIGHT - 140
    IF maxFormW < UI_MIN_FORM_W THEN maxFormW = UI_MIN_FORM_W
    IF maxFormH < UI_MIN_FORM_H THEN maxFormH = UI_MIN_FORM_H

    maxCanvasW = maxFormW - UI_SIDE_PANEL_W - UI_MARGIN * 3 - UI_FRAME_PAD * 2 - UI_BOARD_PAD * 2
    maxCanvasH = maxFormH - UI_TOP_MENU_H - UI_MARGIN * 2 - UI_FRAME_PAD * 2 - UI_BOARD_PAD * 2

    cellW = maxCanvasW \ boardW
    cellH = maxCanvasH \ (boardH + 1)
    cellSize = UI_BOARD_CELL_DEFAULT
    IF cellW < cellSize THEN cellSize = cellW
    IF cellH < cellSize THEN cellSize = cellH
    IF cellSize < UI_BOARD_CELL_MIN THEN cellSize = UI_BOARD_CELL_MIN

    frameW = boardW * cellSize + UI_BOARD_PAD * 2 + UI_FRAME_PAD * 2
    frameH = (boardH + 1) * cellSize + UI_BOARD_PAD * 2 + UI_FRAME_PAD * 2

    formW = UI_MARGIN + frameW + UI_MARGIN + UI_SIDE_PANEL_W + UI_MARGIN
    formH = UI_TOP_MENU_H + UI_MARGIN + frameH + UI_MARGIN
    IF formW < UI_MIN_FORM_W THEN formW = UI_MIN_FORM_W
    IF formH < UI_MIN_FORM_H THEN formH = UI_MIN_FORM_H
END SUB

' Resizes the window proportionally for the active board dimensions while staying within desktop bounds.
SUB AutoSizeWindowForBoard (boardW AS LONG, boardH AS LONG)
    DIM AS LONG formH, formW

    ComputeFormSizeForBoard boardW, boardH, formW, formH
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

' Updates the bulleted checkmark in the Game -> Difficulty submenu.
SUB UpdateDifficultyMenu
    SHARED Game_State AS Game

    DIM depth AS LONG
    DIM matchedPreset AS _BYTE

    depth = Game_GetSolverMaxDepth(Game_State)

    Control(DiffEasy).Value = False
    Control(DiffMedium).Value = False
    Control(DiffHard).Value = False
    Control(DiffExpert).Value = False
    Control(DiffMaster).Value = False
    Control(DiffCustom).Value = False

    SELECT CASE depth
        CASE 2
            Control(DiffEasy).Value = True
            matchedPreset = _TRUE
        CASE 4
            Control(DiffMedium).Value = True
            matchedPreset = _TRUE
        CASE 6
            Control(DiffHard).Value = True
            matchedPreset = _TRUE
        CASE 8
            Control(DiffExpert).Value = True
            matchedPreset = _TRUE
        CASE 10
            Control(DiffMaster).Value = True
            matchedPreset = _TRUE
    END SELECT

    IF NOT matchedPreset THEN Control(DiffCustom).Value = True
END SUB

' Updates the bulleted checkmark in the Game -> Mode submenu.
SUB UpdateModeMenu
    Control(ModeHumanVsAI).Value = NOT TwoPlayerMode
    Control(ModeTwoPlayers).Value = TwoPlayerMode
END SUB

' Updates the bulleted checkmark in the Game -> First Move submenu.
SUB UpdateFirstMoveMenu
    Control(FirstMovePlayer).Value = NOT ComputerGoesFirst
    Control(FirstMoveComputer).Value = ComputerGoesFirst
END SUB

' Configures radio-bullet styling on mutually exclusive menu items at runtime so the InForm-PE designer can safely re-save FourUp.frm.
SUB InitMenuBullets
    Control(ModeHumanVsAI).BulletStyle = __UI_Bullet%%
    Control(ModeTwoPlayers).BulletStyle = __UI_Bullet%%

    Control(DiffEasy).BulletStyle = __UI_Bullet%%
    Control(DiffMedium).BulletStyle = __UI_Bullet%%
    Control(DiffHard).BulletStyle = __UI_Bullet%%
    Control(DiffExpert).BulletStyle = __UI_Bullet%%
    Control(DiffMaster).BulletStyle = __UI_Bullet%%

    Control(BoardSize5x4).BulletStyle = __UI_Bullet%%
    Control(BoardSize6x5).BulletStyle = __UI_Bullet%%
    Control(BoardSize7x6).BulletStyle = __UI_Bullet%%
    Control(BoardSize8x7).BulletStyle = __UI_Bullet%%
    Control(BoardSize9x6).BulletStyle = __UI_Bullet%%

    Control(FirstMovePlayer).BulletStyle = __UI_Bullet%%
    Control(FirstMoveComputer).BulletStyle = __UI_Bullet%%

    Control(ThemeLight).BulletStyle = __UI_Bullet%%
    Control(ThemeDark).BulletStyle = __UI_Bullet%%
    Control(ThemeXP).BulletStyle = __UI_Bullet%%
END SUB

' Updates the bulleted checkmark in the Game -> Theme submenu.
SUB UpdateThemeMenu
    Control(ThemeLight).Value = (ThemeName = "light")
    Control(ThemeDark).Value = (ThemeName = "dark")
    Control(ThemeXP).Value = (ThemeName = "xp")
END SUB

' Switches the UI theme immediately and persists the selection.
SUB OnThemeChange (newTheme AS STRING)
    IF GameBusy THEN
        UpdateThemeMenu
        EXIT SUB
    END IF
    IF ThemeName = newTheme THEN EXIT SUB

    ThemeName = newTheme
    SetTheme ThemeName
    UpdateThemeMenu
    SaveSettings
END SUB

' Returns _TRUE if the current turn belongs to a human player.
FUNCTION IsHumanTurn () AS _BYTE
    SHARED Game_State AS Game

    IF TwoPlayerMode THEN
        IsHumanTurn = _TRUE
    ELSE
        IsHumanTurn = (Game_GetPlayer(Game_State) = HumanPlayer)
    END IF
END FUNCTION

' Enables or disables menu actions based on current game state.
SUB UpdateMenuStates
    SHARED Game_State AS Game

    DIM minUndoMoves AS LONG

    IF TwoPlayerMode THEN
        minUndoMoves = 1
    ELSEIF HumanPlayer = GAME_PLAYER_O THEN
        minUndoMoves = 2
    ELSE
        minUndoMoves = 3
    END IF

    Control(GameMenuNew).Disabled = GameBusy
    Control(GameMenuMode).Disabled = GameBusy
    Control(GameMenuDifficulty).Disabled = GameBusy
    Control(GameMenuBoardSize).Disabled = GameBusy
    Control(GameMenuFirstMove).Disabled = GameBusy _ORELSE TwoPlayerMode
    Control(GameMenuTheme).Disabled = GameBusy
    Control(GameMenuUndo).Disabled = GameBusy _ORELSE (NOT IsHumanTurn) _ORELSE Game_GetMoveCount(Game_State) < minUndoMoves _ORELSE (TwoPlayerMode _ANDALSO Game_IsGameOver(Game_State))
    Control(GameMenuResetScores).Disabled = GameBusy _ORELSE (PlayerScore = 0 _ANDALSO ComputerScore = 0)
    Control(HelpMenuGiveMeAHint).Disabled = GameBusy _ORELSE Game_IsGameOver(Game_State) _ORELSE (NOT IsHumanTurn)
END SUB

' Updates the window title and Player/Computer card headers to reflect current setup and turn state.
SUB UpdateStatusCaptions
    SHARED Game_State AS Game

    DIM winner AS _UNSIGNED _BYTE
    DIM AS STRING titleText, humanCap, aiCap

    IF TwoPlayerMode THEN
        titleText = "Four Up - " + _TOSTR$(Game_GetBoardWidth(Game_State)) + "x" + _TOSTR$(Game_GetBoardHeight(Game_State)) + " | 2 Players"
        humanCap = "Player 1 (Red)"
        aiCap = "Player 2 (Yellow)"
    ELSE
        titleText = "Four Up - " + _TOSTR$(Game_GetBoardWidth(Game_State)) + "x" + _TOSTR$(Game_GetBoardHeight(Game_State)) + " | Depth " + _TOSTR$(Game_GetSolverMaxDepth(Game_State))
        humanCap = "Player (Red)"
        aiCap = "Computer (Yellow)"
    END IF

    IF Caption(FourUp) <> titleText THEN SetCaption FourUp, titleText

    winner = Game_GetWinner(Game_State)
    IF winner = HumanPlayer THEN
        humanCap = humanCap + " [Winner!]"
    ELSEIF winner = ComputerPlayer THEN
        aiCap = aiCap + " [Winner!]"
    ELSEIF Game_IsBoardFull(Game_State) THEN
        humanCap = humanCap + " [Draw]"
        aiCap = aiCap + " [Draw]"
    ELSEIF TwoPlayerMode THEN
        IF Game_GetPlayer(Game_State) = HumanPlayer THEN
            humanCap = humanCap + " [Your Turn]"
        ELSE
            aiCap = aiCap + " [Your Turn]"
        END IF
    ELSEIF GameBusy _ORELSE Game_GetPlayer(Game_State) = ComputerPlayer THEN
        aiCap = aiCap + " [Thinking...]"
    ELSE
        humanCap = humanCap + " [Your Turn]"
    END IF

    IF Caption(PlayerO) <> humanCap THEN SetCaption PlayerO, humanCap
    IF Caption(ComputerX) <> aiCap THEN SetCaption ComputerX, aiCap
END SUB

' Draws the entire dynamic game board onto BoardPB.
SUB DrawGameBoard
    CONST COLOR_BG~& = _RGB32(28, 36, 52)
    CONST COLOR_BOARD~& = _RGB32(0, 68, 180)
    CONST COLOR_BOARD_BORDER~& = _RGB32(0, 40, 120)
    CONST COLOR_BOARD_HOVER~& = _RGB32(24, 98, 212)
    CONST COLOR_BOARD_HINT~& = _RGB32(16, 118, 122)
    CONST COLOR_HINT_ACCENT~& = _RGB32(64, 232, 200)
    CONST COLOR_EMPTY_SLOT~& = _RGB32(18, 24, 38)
    CONST COLOR_EMPTY_RIM~& = _RGB32(0, 46, 130)
    CONST COLOR_EMPTY_LIP~& = _RGB32(30, 88, 190)
    CONST COLOR_HUMAN_BODY~& = _RGB32(224, 48, 48)
    CONST COLOR_HUMAN_RIM~& = _RGB32(150, 22, 22)
    CONST COLOR_HUMAN_HI~& = _RGB32(255, 148, 148)
    CONST COLOR_AI_BODY~& = _RGB32(242, 200, 32)
    CONST COLOR_AI_RIM~& = _RGB32(174, 132, 12)
    CONST COLOR_AI_HI~& = _RGB32(255, 242, 168)
    CONST COLOR_WIN_RING_HUMAN~& = _RGB32(255, 255, 255)
    CONST COLOR_WIN_RING_AI~& = _RGB32(32, 24, 8)
    CONST COLOR_LAST_DOT_HUMAN~& = _RGB32(255, 255, 255)
    CONST COLOR_LAST_DOT_AI~& = _RGB32(48, 36, 8)
    CONST COLOR_COL_LABEL~& = _RGB32(210, 222, 240)

    SHARED Game_State AS Game

    DIM AS LONG boardH, boardW, canvasH, canvasW, cellSize, col, colX, cx, cy, gridH, gridW, headerH, labelW, lastCol, lastRow, originX, originY, radius, ringIdx, ringR, row, thickness, dotR
    DIM AS _UNSIGNED _BYTE basePlayer, cellVal
    DIM AS _BYTE isWinCell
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

    GetLastMovePosition lastCol, lastRow

    BeginDraw BoardPB
    CLS , COLOR_BG

    ' Draw board background and border
    LINE (originX - 1, originY - 1)-(originX + gridW, originY + gridH), COLOR_BOARD_BORDER, BF
    LINE (originX, originY)-(originX + gridW - 1, originY + gridH - 1), COLOR_BOARD, BF

    ' Highlight hinted column (persists until player moves, undoes, or resets)
    IF HintColumn >= 0 _ANDALSO HintColumn < boardW _ANDALSO NOT GameBusy _ANDALSO NOT Game_IsGameOver(Game_State) _ANDALSO IsHumanTurn THEN
        colX = originX + HintColumn * cellSize
        LINE (colX, originY)-(colX + cellSize - 1, originY + gridH - 1), COLOR_BOARD_HINT, BF
        LINE (colX, originY)-(colX + cellSize - 1, originY + gridH - 1), COLOR_HINT_ACCENT, B
        cx = colX + cellSize \ 2
        cy = originY - 5
        LINE (cx - 5, cy - 5)-(cx + 5, cy - 5), COLOR_HINT_ACCENT
        LINE (cx - 5, cy - 5)-(cx, cy), COLOR_HINT_ACCENT
        LINE (cx + 5, cy - 5)-(cx, cy), COLOR_HINT_ACCENT
    END IF

    ' Highlight hovered valid column and draw floating preview disc in header strip
    IF NOT AnimActive _ANDALSO HoverColumn >= 0 _ANDALSO HoverColumn < boardW _ANDALSO NOT GameBusy _ANDALSO NOT Game_IsGameOver(Game_State) _ANDALSO IsHumanTurn THEN
        colX = originX + HoverColumn * cellSize
        IF HoverColumn <> HintColumn THEN
            LINE (colX, originY)-(colX + cellSize - 1, originY + gridH - 1), COLOR_BOARD_HOVER, BF
        END IF
        IF Game_GetPlayer(Game_State) = HumanPlayer THEN
            DrawBeveledDisc colX + cellSize \ 2, originY - headerH \ 2, radius, COLOR_HUMAN_BODY, COLOR_HUMAN_RIM, COLOR_HUMAN_HI
        ELSE
            DrawBeveledDisc colX + cellSize \ 2, originY - headerH \ 2, radius, COLOR_AI_BODY, COLOR_AI_RIM, COLOR_AI_HI
        END IF
    END IF

    ' Draw column number hints in header strip when columns are wide enough
    IF cellSize >= 18 THEN
        _FONT Control(BoardPB).Font
        _PRINTMODE _KEEPBACKGROUND
        FOR col = 0 TO boardW - 1
            IF AnimActive _ORELSE col <> HoverColumn _ORELSE GameBusy _ORELSE Game_IsGameOver(Game_State) THEN
                IF col = HintColumn _ANDALSO NOT GameBusy _ANDALSO NOT Game_IsGameOver(Game_State) THEN
                    COLOR COLOR_HINT_ACCENT
                    cy = originY - headerH \ 2 - _FONTHEIGHT \ 2 - 4
                ELSE
                    COLOR COLOR_COL_LABEL
                    cy = originY - headerH \ 2 - _FONTHEIGHT \ 2
                END IF
                labelText = _TOSTR$(col + 1)
                labelW = _PRINTWIDTH(labelText)
                cx = originX + col * cellSize + (cellSize - labelW) \ 2
                _PRINTSTRING (cx, cy), labelText
            END IF
        NEXT col
    END IF

    ' Draw falling animated disc in the header strip behind/above the top edge
    IF AnimActive _ANDALSO AnimPixelY < originY + cellSize \ 2 THEN
        cx = originX + AnimCol * cellSize + cellSize \ 2
        IF AnimPlayer = HumanPlayer THEN
            DrawBeveledDisc cx, AnimPixelY, radius, COLOR_HUMAN_BODY, COLOR_HUMAN_RIM, COLOR_HUMAN_HI
        ELSE
            DrawBeveledDisc cx, AnimPixelY, radius, COLOR_AI_BODY, COLOR_AI_RIM, COLOR_AI_HI
        END IF
    END IF

    ' Draw all board cells (row 0 is bottom)
    thickness = radius \ 3
    IF thickness < 2 THEN thickness = 2
    IF thickness > 4 THEN thickness = 4
    ringR = radius \ 2
    dotR = radius \ 5
    IF dotR < 2 THEN dotR = 2

    FOR col = 0 TO boardW - 1
        cx = originX + col * cellSize + cellSize \ 2
        FOR row = 0 TO boardH - 1
            cy = originY + (boardH - 1 - row) * cellSize + cellSize \ 2
            cellVal = Game_GetCell(Game_State, col, row)

            IF AnimActive _ANDALSO col = AnimCol _ANDALSO row = AnimRow THEN
                cellVal = GAME_PLAYER_NONE
            END IF

            IF cellVal = GAME_PLAYER_NONE THEN
                DrawRecessedSlot cx, cy, radius, COLOR_EMPTY_SLOT, COLOR_EMPTY_RIM, COLOR_EMPTY_LIP
            ELSE
                isWinCell = ((cellVal AND GAME_PLAYER_WIN_FLAG) <> 0)
                basePlayer = cellVal AND (NOT GAME_PLAYER_WIN_FLAG)

                IF basePlayer = HumanPlayer THEN
                    DrawBeveledDisc cx, cy, radius, COLOR_HUMAN_BODY, COLOR_HUMAN_RIM, COLOR_HUMAN_HI
                    IF isWinCell THEN
                        FOR ringIdx = 0 TO thickness - 1
                            CIRCLE (cx, cy), ringR + ringIdx, COLOR_WIN_RING_HUMAN
                        NEXT ringIdx
                    ELSEIF col = lastCol _ANDALSO row = lastRow _ANDALSO NOT AnimActive THEN
                        DrawFilledCircle cx, cy, dotR, COLOR_LAST_DOT_HUMAN
                    END IF
                ELSE
                    DrawBeveledDisc cx, cy, radius, COLOR_AI_BODY, COLOR_AI_RIM, COLOR_AI_HI
                    IF isWinCell THEN
                        FOR ringIdx = 0 TO thickness - 1
                            CIRCLE (cx, cy), ringR + ringIdx, COLOR_WIN_RING_AI
                        NEXT ringIdx
                    ELSEIF col = lastCol _ANDALSO row = lastRow _ANDALSO NOT AnimActive THEN
                        DrawFilledCircle cx, cy, dotR, COLOR_LAST_DOT_AI
                    END IF
                END IF
            END IF
        NEXT row
    NEXT col

    ' Draw falling animated disc inside the board area
    IF AnimActive _ANDALSO AnimPixelY >= originY + cellSize \ 2 THEN
        cx = originX + AnimCol * cellSize + cellSize \ 2
        IF AnimPlayer = HumanPlayer THEN
            DrawBeveledDisc cx, AnimPixelY, radius, COLOR_HUMAN_BODY, COLOR_HUMAN_RIM, COLOR_HUMAN_HI
        ELSE
            DrawBeveledDisc cx, AnimPixelY, radius, COLOR_AI_BODY, COLOR_AI_RIM, COLOR_AI_HI
        END IF
    END IF

    EndDraw BoardPB
    BoardDirty = _FALSE
END SUB

' Smoothly animates a newly dropped disc falling from the header strip to (columnIndex, targetRow).
SUB AnimateDrop (columnIndex AS LONG, targetRow AS LONG, player AS _UNSIGNED _BYTE)
    SHARED Game_State AS Game

    DIM AS LONG boardH, boardW, canvasH, canvasW, cellSize, dropRows, durationMs, headerH, originX, originY, startY, targetY
    DIM AS _INTEGER64 startTick, elapsedMs
    DIM AS DOUBLE progress, eased

    boardW = Game_GetBoardWidth(Game_State)
    boardH = Game_GetBoardHeight(Game_State)
    canvasW = Control(BoardPB).Width
    canvasH = Control(BoardPB).Height
    IF canvasW < 1 _ORELSE canvasH < 1 THEN EXIT SUB

    ComputeBoardLayout boardW, boardH, canvasW, canvasH, originX, originY, cellSize, headerH

    startY = originY - headerH \ 2
    targetY = originY + (boardH - 1 - targetRow) * cellSize + cellSize \ 2
    dropRows = boardH - targetRow
    durationMs = 70 + dropRows * 18
    IF durationMs < 90 THEN durationMs = 90
    IF durationMs > 190 THEN durationMs = 190

    AnimActive = _TRUE
    AnimCol = columnIndex
    AnimRow = targetRow
    AnimPlayer = player
    startTick = Time_GetTicks

    DO
        elapsedMs = Time_GetTicks - startTick
        IF elapsedMs >= durationMs THEN EXIT DO
        progress = elapsedMs / durationMs
        eased = progress * progress
        AnimPixelY = startY + INT((targetY - startY) * eased)
        DrawGameBoard
        __UI_DoEvents
        IF __UI_UnloadSignal THEN EXIT DO
        _LIMIT 60
    LOOP

    AnimActive = _FALSE
    BoardDirty = _TRUE
    DrawGameBoard
END SUB

' Finds the row index of the top disc in columnIndex (called right after Game_PlayMove).
FUNCTION GetTopRow (columnIndex AS LONG) AS LONG
    SHARED Game_State AS Game

    DIM row AS LONG

    FOR row = Game_GetBoardHeight(Game_State) - 1 TO 0 STEP -1
        IF Game_GetCell(Game_State, columnIndex, row) <> GAME_PLAYER_NONE THEN
            GetTopRow = row
            EXIT FUNCTION
        END IF
    NEXT row
END FUNCTION

' Updates hover state, dirty-checked board rendering, menus, captions, clocks, and log pane.
SUB UpdateUI
    SHARED Game_State AS Game

    DIM AS LONG moveCount, canvasW, canvasH
    DIM AS _BYTE isOver
    DIM engineLog AS STRING

    IF NOT GameBusy _ANDALSO NOT Game_IsGameOver(Game_State) _ANDALSO IsHumanTurn _ANDALSO __UI_HoveringID = BoardPB THEN
        HoverColumn = GetColumnFromMouse
        IF NOT Game_IsValidMove(Game_State, HoverColumn) THEN HoverColumn = GAME_INVALID_MOVE
    ELSE
        HoverColumn = GAME_INVALID_MOVE
    END IF

    moveCount = Game_GetMoveCount(Game_State)
    isOver = Game_IsGameOver(Game_State)
    canvasW = Control(BoardPB).Width
    canvasH = Control(BoardPB).Height

    IF BoardDirty _ORELSE HoverColumn <> PrevHoverColumn _ORELSE HintColumn <> PrevHintColumn _ORELSE moveCount <> PrevMoveCount _ORELSE isOver <> PrevGameOver _ORELSE GameBusy <> PrevBusy _ORELSE canvasW <> PrevCanvasW _ORELSE canvasH <> PrevCanvasH THEN
        PrevHoverColumn = HoverColumn
        PrevHintColumn = HintColumn
        PrevMoveCount = moveCount
        PrevGameOver = isOver
        PrevBusy = GameBusy
        PrevCanvasW = canvasW
        PrevCanvasH = canvasH
        DrawGameBoard
    END IF

    UpdateMenuStates
    UpdateStatusCaptions

    Caption(PlayerTimeLB) = FormatClock$(PlayerTimeMs)
    Caption(ComputerTimeLB) = FormatClock$(ComputerTimeMs)

    engineLog = Game_GetEngineLog(Game_State)
    IF LEN(engineLog) > 0 _ANDALSO ShowSearchStats THEN AddLogLine engineLog, "  "
END SUB

' Exits the game after checking with the user.
SUB OnExit
    SHARED Game_State AS Game

    IF NOT Game_IsGameOver(Game_State) _ANDALSO Game_GetMoveCount(Game_State) > 0 THEN
        IF MessageBox("A game is in progress.\nAre you sure you want to quit now?", Caption(FourUp), MsgBox_YesNo OR MsgBox_Question) = MsgBox_No THEN
            IF __UI_UnloadSignal THEN __UI_UnloadSignal = False
            LastClockTick = Time_GetTicks
            EXIT SUB
        END IF
    END IF

    IF NOT __UI_UnloadSignal THEN SYSTEM
END SUB

' Performs the computer's move, animation, logging, and win/draw handling.
SUB PerformComputerMove
    SHARED Game_State AS Game

    DIM AS LONG aiMove, targetRow
    DIM AS _BYTE marked, playAgain
    DIM winner AS _UNSIGNED _BYTE
    DIM AS _UNSIGNED _INTEGER64 thinkStart, thinkEnd
    DIM statLine AS STRING

    IF Game_IsGameOver(Game_State) _ORELSE Game_GetPlayer(Game_State) <> ComputerPlayer THEN EXIT SUB

    GameBusy = True
    UpdateMenuStates
    UpdateStatusCaptions
    AddItem LogListBox, "Thinking..."
    BoardDirty = _TRUE
    DrawGameBoard
    __UI_DoEvents

    thinkStart = Time_GetTicks
    aiMove = Game_GetBestMove(Game_State)
    thinkEnd = Time_GetTicks
    IF thinkEnd > thinkStart THEN
        ComputerTimeMs = ComputerTimeMs + (thinkEnd - thinkStart)
    END IF
    LastClockTick = thinkEnd
    Caption(ComputerTimeLB) = FormatClock$(ComputerTimeMs)
    IF aiMove = GAME_INVALID_MOVE _ORELSE NOT Game_PlayMove(Game_State, aiMove) THEN
        GameBusy = False
        ERROR _ERR_INTERNAL_ERROR
    END IF

    targetRow = GetTopRow(aiMove)
    Caption(ComputerLastMoveLB) = _TOSTR$(aiMove + 1)
    AddLogLine "AI: col " + _TOSTR$(aiMove + 1), "  "
    IF ShowSearchStats THEN LogSearchStats
    ' Clear raw engine log so it does not duplicate the formatted move line.
    statLine = Game_GetEngineLog(Game_State)

    AnimateDrop aiMove, targetRow, ComputerPlayer

    winner = Game_GetWinner(Game_State)
    IF winner <> GAME_PLAYER_NONE THEN marked = Game_MarkWinningLine(Game_State)

    BoardDirty = _TRUE
    DrawGameBoard
    UpdateStatusCaptions

    IF winner = ComputerPlayer THEN
        AddItem LogListBox, "Computer wins!"
        ComputerScore = ComputerScore + 1
        Caption(ComputerScoreLB) = _TOSTR$(ComputerScore)
        playAgain = (MessageBox("I win!\n\nPlay again?", Caption(FourUp), MsgBox_YesNo OR MsgBox_Information) = MsgBox_Yes)
        GameBusy = False
        IF playAgain THEN StartFreshGame
    ELSEIF Game_IsBoardFull(Game_State) THEN
        AddItem LogListBox, "Draw!"
        playAgain = (MessageBox("It's a draw!\n\nPlay again?", Caption(FourUp), MsgBox_YesNo OR MsgBox_Information) = MsgBox_Yes)
        GameBusy = False
        IF playAgain THEN StartFreshGame
    ELSE
        GameBusy = False
    END IF

    UpdateMenuStates
    UpdateStatusCaptions
    LastClockTick = Time_GetTicks
END SUB

' Resets game state cleanly without prompting, and runs AI opening if Computer goes first in 1P mode.
SUB StartFreshGame
    SHARED Game_State AS Game

    DIM discardLog AS STRING
    DIM startMsg AS STRING

    IF TwoPlayerMode THEN
        HumanPlayer = GAME_PLAYER_O
        ComputerPlayer = GAME_PLAYER_X
    ELSEIF ComputerGoesFirst THEN
        HumanPlayer = GAME_PLAYER_X
        ComputerPlayer = GAME_PLAYER_O
    ELSE
        HumanPlayer = GAME_PLAYER_O
        ComputerPlayer = GAME_PLAYER_X
    END IF

    Game_Reset Game_State
    discardLog = Game_GetEngineLog(Game_State)

    PlayerTimeMs = 0
    ComputerTimeMs = 0
    LastClockTick = Time_GetTicks
    HoverColumn = GAME_INVALID_MOVE
    HintColumn = GAME_INVALID_MOVE
    BoardDirty = _TRUE
    Caption(PlayerLastMoveLB) = "0"
    Caption(ComputerLastMoveLB) = "0"
    ResetList LogListBox

    IF TwoPlayerMode THEN
        startMsg = "New game (" + _TOSTR$(Game_GetBoardWidth(Game_State)) + "x" + _TOSTR$(Game_GetBoardHeight(Game_State)) + ", 2 players)"
    ELSE
        startMsg = "New game (" + _TOSTR$(Game_GetBoardWidth(Game_State)) + "x" + _TOSTR$(Game_GetBoardHeight(Game_State)) + ", depth " + _TOSTR$(Game_GetSolverMaxDepth(Game_State)) + ")"
    END IF
    AddLogLine startMsg, "  "
    UpdateUI

    IF NOT TwoPlayerMode _ANDALSO ComputerGoesFirst THEN PerformComputerMove
END SUB

' Starts a new game after confirming if an active game is in progress.
SUB OnNewGame
    SHARED Game_State AS Game

    IF GameBusy THEN EXIT SUB

    IF NOT Game_IsGameOver(Game_State) _ANDALSO Game_GetMoveCount(Game_State) > 0 THEN
        IF MessageBox("A game is in progress.\nAre you sure you want to end this game?", Caption(FourUp), MsgBox_YesNo OR MsgBox_Question) = MsgBox_No THEN
            EXIT SUB
        END IF
    END IF

    StartFreshGame
END SUB

' Changes solver difficulty after warning on slow depths.
SUB OnDifficultyChange (newDepth AS LONG)
    SHARED Game_State AS Game

    DIM discardLog AS STRING

    IF GameBusy THEN EXIT SUB
    IF newDepth = Game_GetSolverMaxDepth(Game_State) THEN EXIT SUB

    IF newDepth > 10 THEN
        IF MessageBox("Difficulty level " + _TOSTR$(newDepth) + " may slow down the AI.\n\nAre you sure?", Caption(FourUp) + " - Difficulty", MsgBox_YesNo OR MsgBox_Question) = MsgBox_No THEN
            EXIT SUB
        END IF
    ELSEIF newDepth > 6 _ANDALSO Game_GetBoardWidth(Game_State) * Game_GetBoardHeight(Game_State) >= 80 THEN
        IF MessageBox("Difficulty level " + _TOSTR$(newDepth) + " on a large board may slow down the AI.\n\nAre you sure?", Caption(FourUp) + " - Difficulty", MsgBox_YesNo OR MsgBox_Question) = MsgBox_No THEN
            EXIT SUB
        END IF
    END IF

    Game_SetSolverMaxDepth Game_State, newDepth
    discardLog = Game_GetEngineLog(Game_State)
    AddLogLine "Difficulty set to depth " + _TOSTR$(Game_GetSolverMaxDepth(Game_State)), "  "
    UpdateDifficultyMenu
    UpdateStatusCaptions
    SaveSettings
END SUB

' Switches between Human vs Computer and Two-Player mode.
SUB OnModeChange (isTwoPlayer AS _BYTE)
    SHARED Game_State AS Game

    IF GameBusy THEN EXIT SUB
    IF TwoPlayerMode = isTwoPlayer THEN EXIT SUB

    IF NOT Game_IsGameOver(Game_State) _ANDALSO Game_GetMoveCount(Game_State) > 0 THEN
        __UI_DoEvents
        IF MessageBox("A game is in progress.\nSwitch game mode and start a new game?", Caption(FourUp) + " - Mode", MsgBox_YesNo OR MsgBox_Question) = MsgBox_No THEN
            UpdateModeMenu
            EXIT SUB
        END IF
    END IF

    TwoPlayerMode = isTwoPlayer
    PlayerScore = 0
    ComputerScore = 0
    Caption(PlayerScoreLB) = "0"
    Caption(ComputerScoreLB) = "0"
    UpdateModeMenu
    SaveSettings
    StartFreshGame
END SUB

' Changes the board dimensions after confirming any active game and warning on large/deep combos.
SUB OnBoardSizeChange (newWidth AS LONG, newHeight AS LONG)
    SHARED Game_State AS Game

    DIM currentDepth AS LONG
    DIM discardLog AS STRING

    IF GameBusy THEN EXIT SUB
    IF Game_GetBoardWidth(Game_State) = newWidth _ANDALSO Game_GetBoardHeight(Game_State) = newHeight THEN EXIT SUB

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
    discardLog = Game_GetEngineLog(Game_State)
    UpdateBoardSizeMenu
    AutoSizeWindowForBoard newWidth, newHeight
    SaveSettings
    StartFreshGame
END SUB

' Switches who plays first and starts a new game after confirming if one is in progress.
SUB OnFirstMoveChange (computerFirst AS _BYTE)
    SHARED Game_State AS Game

    IF GameBusy THEN EXIT SUB
    IF TwoPlayerMode THEN EXIT SUB
    IF ComputerGoesFirst = computerFirst THEN EXIT SUB

    IF NOT Game_IsGameOver(Game_State) _ANDALSO Game_GetMoveCount(Game_State) > 0 THEN
        IF MessageBox("A game is in progress.\nChange who moves first and start a new game?", Caption(FourUp) + " - First Move", MsgBox_YesNo OR MsgBox_Question) = MsgBox_No THEN
            EXIT SUB
        END IF
    END IF

    ComputerGoesFirst = computerFirst
    UpdateFirstMoveMenu
    SaveSettings
    StartFreshGame
END SUB

' Handles a human move in the given zero-based column followed by the AI response in 1P mode.
SUB OnColumnClick (columnIndex AS LONG)
    SHARED Game_State AS Game

    DIM targetRow AS LONG
    DIM AS _BYTE marked, playAgain
    DIM AS _UNSIGNED _BYTE actingPlayer, winner
    DIM AS STRING actorLabel, winMsg

    IF GameBusy _ORELSE Game_IsGameOver(Game_State) _ORELSE (NOT IsHumanTurn) THEN EXIT SUB
    IF NOT Game_IsValidMove(Game_State, columnIndex) THEN EXIT SUB

    UpdateClocks
    GameBusy = True
    HintColumn = GAME_INVALID_MOVE
    actingPlayer = Game_GetPlayer(Game_State)

    IF Game_PlayMove(Game_State, columnIndex) THEN
        targetRow = GetTopRow(columnIndex)

        IF actingPlayer = HumanPlayer THEN
            Caption(PlayerLastMoveLB) = _TOSTR$(columnIndex + 1)
            IF TwoPlayerMode THEN actorLabel = "Player 1" ELSE actorLabel = "You"
        ELSE
            Caption(ComputerLastMoveLB) = _TOSTR$(columnIndex + 1)
            actorLabel = "Player 2"
        END IF
        AddItem LogListBox, actorLabel + ": col " + _TOSTR$(columnIndex + 1)

        AnimateDrop columnIndex, targetRow, actingPlayer

        winner = Game_GetWinner(Game_State)
        IF winner <> GAME_PLAYER_NONE THEN marked = Game_MarkWinningLine(Game_State)

        BoardDirty = _TRUE
        DrawGameBoard
        UpdateStatusCaptions

        IF winner <> GAME_PLAYER_NONE THEN
            IF winner = HumanPlayer THEN
                PlayerScore = PlayerScore + 1
                Caption(PlayerScoreLB) = _TOSTR$(PlayerScore)
                IF TwoPlayerMode THEN winMsg = "Player 1 wins!" ELSE winMsg = "You win!"
            ELSE
                ComputerScore = ComputerScore + 1
                Caption(ComputerScoreLB) = _TOSTR$(ComputerScore)
                winMsg = "Player 2 wins!"
            END IF

            AddItem LogListBox, winMsg
            playAgain = (MessageBox(winMsg + "\n\nPlay again?", Caption(FourUp), MsgBox_YesNo OR MsgBox_Information) = MsgBox_Yes)
            GameBusy = False
            IF playAgain THEN StartFreshGame
            UpdateMenuStates
            UpdateStatusCaptions
            EXIT SUB
        ELSEIF Game_IsBoardFull(Game_State) THEN
            AddItem LogListBox, "Draw!"
            playAgain = (MessageBox("It's a draw!\n\nPlay again?", Caption(FourUp), MsgBox_YesNo OR MsgBox_Information) = MsgBox_Yes)
            GameBusy = False
            IF playAgain THEN StartFreshGame
            UpdateMenuStates
            UpdateStatusCaptions
            EXIT SUB
        END IF

        GameBusy = False
        LastClockTick = Time_GetTicks
        IF NOT TwoPlayerMode THEN PerformComputerMove
        EXIT SUB
    END IF

    GameBusy = False
    LastClockTick = Time_GetTicks
END SUB

': Event procedures: ---------------------------------------------------------------
SUB __UI_BeforeInit
    SHARED Game_State AS Game

    DIM AS LONG formH, formW, initDepth, initHeight, initWidth

    HoverColumn = GAME_INVALID_MOVE
    HintColumn = GAME_INVALID_MOVE
    PrevHoverColumn = GAME_INVALID_MOVE
    PrevHintColumn = GAME_INVALID_MOVE
    PrevMoveCount = -1
    BoardDirty = _TRUE

    LoadSettings initWidth, initHeight, initDepth
    IF ThemeName <> GetTheme$ THEN SetTheme ThemeName

    IF TwoPlayerMode THEN
        HumanPlayer = GAME_PLAYER_O
        ComputerPlayer = GAME_PLAYER_X
    ELSEIF ComputerGoesFirst THEN
        HumanPlayer = GAME_PLAYER_X
        ComputerPlayer = GAME_PLAYER_O
    ELSE
        HumanPlayer = GAME_PLAYER_O
        ComputerPlayer = GAME_PLAYER_X
    END IF

    Game_Initialize Game_State, initWidth, initHeight, initDepth

    ' Size the form before InForm creates the initial SCREEN surface so the startup _RESIZE event matches it.
    ComputeFormSizeForBoard initWidth, initHeight, formW, formH
    IF __UI_FormID > 0 THEN
        Control(__UI_FormID).Width = formW
        Control(__UI_FormID).Height = formH
    END IF
END SUB

SUB __UI_OnLoad
    InitMenuBullets
    Control(HelpMenuShowSearchStats).Value = ShowSearchStats
    UpdateModeMenu
    UpdateBoardSizeMenu
    UpdateDifficultyMenu
    UpdateFirstMoveMenu
    UpdateThemeMenu
    LayoutUI
    Caption(ComputerScoreLB) = "0"
    Caption(PlayerScoreLB) = "0"
    StartFreshGame
END SUB

SUB __UI_BeforeUpdateDisplay
    UpdateClocks
    UpdateUI
END SUB

SUB __UI_BeforeUnload
    OnExit
END SUB

SUB __UI_Click (id AS LONG)
    SHARED Game_State AS Game

    DIM AS LONG colIdx, customH, customW, depth, minUndoMoves
    DIM AS STRING depthStr, heightStr, widthStr

    SELECT CASE id
        CASE FourUp

        CASE GameMenu

        CASE HelpMenu

        CASE Frame1

        CASE PlayerO

        CASE ComputerX

        CASE GameMenuMode

        CASE GameMenuDifficulty

        CASE GameMenuBoardSize

        CASE GameMenuFirstMove

        CASE GameMenuTheme

        CASE ScoreLB

        CASE LastMoveLB

        CASE TimeLB

        CASE ScoreLB2

        CASE LastMoveLB2

        CASE TimeLB2

        CASE LogListBox

        CASE PlayerScoreLB

        CASE PlayerLastMoveLB

        CASE PlayerTimeLB

        CASE ComputerScoreLB

        CASE ComputerLastMoveLB

        CASE ComputerTimeLB

        CASE BoardPB
            colIdx = GetColumnFromMouse
            IF colIdx <> GAME_INVALID_MOVE THEN OnColumnClick colIdx

        CASE GameMenuNew
            OnNewGame

        CASE ModeHumanVsAI
            OnModeChange _FALSE

        CASE ModeTwoPlayers
            OnModeChange _TRUE

        CASE DiffEasy
            OnDifficultyChange 2

        CASE DiffMedium
            OnDifficultyChange 4

        CASE DiffHard
            OnDifficultyChange 6

        CASE DiffExpert
            OnDifficultyChange 8

        CASE DiffMaster
            OnDifficultyChange 10

        CASE DiffCustom
            IF GameBusy THEN EXIT SUB
            __UI_DoEvents
            depthStr = _INPUTBOX$(Caption(FourUp) + " - Custom Difficulty", "Enter search depth (1 to " + _TOSTR$(SETTINGS_MAX_DEPTH) + "):", _TOSTR$(Game_GetSolverMaxDepth(Game_State)))
            IF LEN(depthStr) > 0 THEN
                IF ParsePositiveInt(depthStr, depth) _ANDALSO depth <= SETTINGS_MAX_DEPTH THEN
                    OnDifficultyChange depth
                ELSE
                    MessageBox "Invalid value: " + depthStr + "\nEnter a whole number between 1 and " + _TOSTR$(SETTINGS_MAX_DEPTH) + ".", Caption(FourUp) + " - Difficulty", MsgBox_Exclamation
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
            IF GameBusy THEN EXIT SUB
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

        CASE FirstMovePlayer
            OnFirstMoveChange _FALSE

        CASE FirstMoveComputer
            OnFirstMoveChange _TRUE

        CASE ThemeLight
            OnThemeChange "light"

        CASE ThemeDark
            OnThemeChange "dark"

        CASE ThemeXP
            OnThemeChange "xp"

        CASE GameMenuUndo
            IF TwoPlayerMode THEN
                IF NOT GameBusy _ANDALSO NOT Game_IsGameOver(Game_State) _ANDALSO Game_GetMoveCount(Game_State) >= 1 THEN
                    GameBusy = True
                    Game_UndoMove Game_State
                    HintColumn = GAME_INVALID_MOVE
                    BoardDirty = _TRUE
                    UpdateLastMoveLabels
                    AddItem LogListBox, "Undo last move"
                    GameBusy = False
                    UpdateUI
                END IF
            ELSE
                IF HumanPlayer = GAME_PLAYER_O THEN minUndoMoves = 2 ELSE minUndoMoves = 3
                IF NOT GameBusy _ANDALSO Game_GetPlayer(Game_State) = HumanPlayer _ANDALSO Game_GetMoveCount(Game_State) >= minUndoMoves THEN
                    GameBusy = True
                    Game_UndoMove Game_State ' undo AI move
                    Game_UndoMove Game_State ' undo player move
                    HintColumn = GAME_INVALID_MOVE
                    BoardDirty = _TRUE
                    UpdateLastMoveLabels
                    AddItem LogListBox, "Undo last turn"
                    GameBusy = False
                    UpdateUI
                END IF
            END IF

        CASE GameMenuResetScores
            IF NOT GameBusy _ANDALSO (PlayerScore > 0 _ORELSE ComputerScore > 0) THEN
                IF MessageBox("Reset player and computer scores to 0?", Caption(FourUp) + " - Reset Scores", MsgBox_YesNo OR MsgBox_Question) = MsgBox_Yes THEN
                    PlayerScore = 0
                    ComputerScore = 0
                    Caption(PlayerScoreLB) = "0"
                    Caption(ComputerScoreLB) = "0"
                    AddItem LogListBox, "Scores reset"
                    UpdateMenuStates
                END IF
            END IF

        CASE GameMenuExit
            OnExit

        CASE HelpMenuHowTo
            MessageBox "Four Up (also known as Connect Four, Plot Four, Find Four, Captain's Mistress, Four in a Row, Drop Four, and Gravitrips in the Soviet Union) is a two-player connection board game, in which the players choose a color and then take turns dropping colored discs into a vertically suspended grid. The pieces fall straight down, occupying the lowest available space within the column. The objective of the game is to be the first to form a horizontal, vertical, or diagonal line of four of one's own discs.", Caption(FourUp) + " - How To", MsgBox_Information

        CASE HelpMenuShowSearchStats
            ShowSearchStats = NOT ShowSearchStats
            Control(HelpMenuShowSearchStats).Value = ShowSearchStats
            SaveSettings

        CASE HelpMenuGiveMeAHint
            IF NOT GameBusy _ANDALSO NOT Game_IsGameOver(Game_State) _ANDALSO IsHumanTurn THEN
                GameBusy = True
                UpdateMenuStates
                colIdx = Game_GetBestMove(Game_State)
                depthStr = Game_GetEngineLog(Game_State)
                GameBusy = False
                IF colIdx <> GAME_INVALID_MOVE THEN
                    HintColumn = colIdx
                    BoardDirty = _TRUE
                    AddLogLine "Hint: col " + _TOSTR$(colIdx + 1), "  "
                    IF ShowSearchStats THEN LogSearchStats
                END IF
                UpdateUI
            END IF

        CASE HelpMenuAboutFourUp
            MessageBox "Four Up v" + APP_VERSION + "\nClassic Connect 4 game\n\nCopyright (c) 2026 Samuel Gomes\n\nhttps://github.com/a740g/", Caption(FourUp) + " - About", MsgBox_Information
    END SELECT

    LastClockTick = Time_GetTicks
END SUB

SUB __UI_MouseEnter (id AS LONG)
    SELECT CASE id
        CASE FourUp

        CASE GameMenu

        CASE HelpMenu

        CASE Frame1

        CASE PlayerO

        CASE ComputerX

        CASE GameMenuNew

        CASE GameMenuMode

        CASE ModeHumanVsAI

        CASE ModeTwoPlayers

        CASE GameMenuDifficulty

        CASE DiffEasy

        CASE DiffMedium

        CASE DiffHard

        CASE DiffExpert

        CASE DiffMaster

        CASE DiffCustom

        CASE GameMenuBoardSize

        CASE BoardSize5x4

        CASE BoardSize6x5

        CASE BoardSize7x6

        CASE BoardSize8x7

        CASE BoardSize9x6

        CASE BoardSizeCustom

        CASE GameMenuFirstMove

        CASE FirstMovePlayer

        CASE FirstMoveComputer

        CASE GameMenuTheme

        CASE ThemeLight

        CASE ThemeDark

        CASE ThemeXP

        CASE GameMenuUndo

        CASE GameMenuResetScores

        CASE GameMenuExit

        CASE HelpMenuHowTo

        CASE HelpMenuShowSearchStats

        CASE HelpMenuGiveMeAHint

        CASE HelpMenuAboutFourUp

        CASE ScoreLB

        CASE LastMoveLB

        CASE TimeLB

        CASE ScoreLB2

        CASE LastMoveLB2

        CASE TimeLB2

        CASE LogListBox

        CASE PlayerScoreLB

        CASE PlayerLastMoveLB

        CASE PlayerTimeLB

        CASE ComputerScoreLB

        CASE ComputerLastMoveLB

        CASE ComputerTimeLB

        CASE BoardPB
    END SELECT
END SUB

SUB __UI_MouseLeave (id AS LONG)
    SELECT CASE id
        CASE FourUp

        CASE GameMenu

        CASE HelpMenu

        CASE Frame1

        CASE PlayerO

        CASE ComputerX

        CASE GameMenuNew

        CASE GameMenuMode

        CASE ModeHumanVsAI

        CASE ModeTwoPlayers

        CASE GameMenuDifficulty

        CASE DiffEasy

        CASE DiffMedium

        CASE DiffHard

        CASE DiffExpert

        CASE DiffMaster

        CASE DiffCustom

        CASE GameMenuBoardSize

        CASE BoardSize5x4

        CASE BoardSize6x5

        CASE BoardSize7x6

        CASE BoardSize8x7

        CASE BoardSize9x6

        CASE BoardSizeCustom

        CASE GameMenuFirstMove

        CASE FirstMovePlayer

        CASE FirstMoveComputer

        CASE GameMenuTheme

        CASE ThemeLight

        CASE ThemeDark

        CASE ThemeXP

        CASE GameMenuUndo

        CASE GameMenuResetScores

        CASE GameMenuExit

        CASE HelpMenuHowTo

        CASE HelpMenuShowSearchStats

        CASE HelpMenuGiveMeAHint

        CASE HelpMenuAboutFourUp

        CASE ScoreLB

        CASE LastMoveLB

        CASE TimeLB

        CASE ScoreLB2

        CASE LastMoveLB2

        CASE TimeLB2

        CASE LogListBox

        CASE PlayerScoreLB

        CASE PlayerLastMoveLB

        CASE PlayerTimeLB

        CASE ComputerScoreLB

        CASE ComputerLastMoveLB

        CASE ComputerTimeLB

        CASE BoardPB
            HoverColumn = GAME_INVALID_MOVE
    END SELECT
END SUB

SUB __UI_FocusIn (id AS LONG)
    SELECT CASE id
        CASE LogListBox

        CASE BoardPB
    END SELECT
END SUB

SUB __UI_FocusOut (id AS LONG)
    SELECT CASE id
        CASE LogListBox

        CASE BoardPB
    END SELECT
END SUB

SUB __UI_MouseDown (id AS LONG)
    SELECT CASE id
        CASE FourUp

        CASE GameMenu

        CASE HelpMenu

        CASE Frame1

        CASE PlayerO

        CASE ComputerX

        CASE GameMenuNew

        CASE GameMenuMode

        CASE ModeHumanVsAI

        CASE ModeTwoPlayers

        CASE GameMenuDifficulty

        CASE DiffEasy

        CASE DiffMedium

        CASE DiffHard

        CASE DiffExpert

        CASE DiffMaster

        CASE DiffCustom

        CASE GameMenuBoardSize

        CASE BoardSize5x4

        CASE BoardSize6x5

        CASE BoardSize7x6

        CASE BoardSize8x7

        CASE BoardSize9x6

        CASE BoardSizeCustom

        CASE GameMenuFirstMove

        CASE FirstMovePlayer

        CASE FirstMoveComputer

        CASE GameMenuTheme

        CASE ThemeLight

        CASE ThemeDark

        CASE ThemeXP

        CASE GameMenuUndo

        CASE GameMenuResetScores

        CASE GameMenuExit

        CASE HelpMenuHowTo

        CASE HelpMenuShowSearchStats

        CASE HelpMenuGiveMeAHint

        CASE HelpMenuAboutFourUp

        CASE ScoreLB

        CASE LastMoveLB

        CASE TimeLB

        CASE ScoreLB2

        CASE LastMoveLB2

        CASE TimeLB2

        CASE LogListBox

        CASE PlayerScoreLB

        CASE PlayerLastMoveLB

        CASE PlayerTimeLB

        CASE ComputerScoreLB

        CASE ComputerLastMoveLB

        CASE ComputerTimeLB

        CASE BoardPB
    END SELECT
END SUB

SUB __UI_MouseUp (id AS LONG)
    SELECT CASE id
        CASE FourUp

        CASE GameMenu

        CASE HelpMenu

        CASE Frame1

        CASE PlayerO

        CASE ComputerX

        CASE GameMenuNew

        CASE GameMenuMode

        CASE ModeHumanVsAI

        CASE ModeTwoPlayers

        CASE GameMenuDifficulty

        CASE DiffEasy

        CASE DiffMedium

        CASE DiffHard

        CASE DiffExpert

        CASE DiffMaster

        CASE DiffCustom

        CASE GameMenuBoardSize

        CASE BoardSize5x4

        CASE BoardSize6x5

        CASE BoardSize7x6

        CASE BoardSize8x7

        CASE BoardSize9x6

        CASE BoardSizeCustom

        CASE GameMenuFirstMove

        CASE FirstMovePlayer

        CASE FirstMoveComputer

        CASE GameMenuTheme

        CASE ThemeLight

        CASE ThemeDark

        CASE ThemeXP

        CASE GameMenuUndo

        CASE GameMenuResetScores

        CASE GameMenuExit

        CASE HelpMenuHowTo

        CASE HelpMenuShowSearchStats

        CASE HelpMenuGiveMeAHint

        CASE HelpMenuAboutFourUp

        CASE ScoreLB

        CASE LastMoveLB

        CASE TimeLB

        CASE ScoreLB2

        CASE LastMoveLB2

        CASE TimeLB2

        CASE LogListBox

        CASE PlayerScoreLB

        CASE PlayerLastMoveLB

        CASE PlayerTimeLB

        CASE ComputerScoreLB

        CASE ComputerLastMoveLB

        CASE ComputerTimeLB

        CASE BoardPB
    END SELECT
END SUB

SUB __UI_KeyPress (id AS LONG)
    SELECT CASE id
        CASE LogListBox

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
