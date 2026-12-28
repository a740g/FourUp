# FOUR UP

[Four Up](https://en.wikipedia.org/wiki/Connect_Four) (also known as Connect 4, Connect Four, Plot Four, Find Four, Captain's Mistress, Four in a Row, Drop Four, and Gravitrips in the Soviet Union) is a strategy game played on a vertical grid (default 7 columns by 6 rows). Players take turns dropping colored discs into a column; each disc falls to the lowest empty slot, and the first player to align four discs horizontally, vertically, or diagonally wins. If the board fills with no alignment, the game ends in a draw.

![Screenshot](screenshot.png)

The source code has hopped several developer tools and operating systems—from 16-bit MS-DOS to 64-bit Windows, Linux, and macOS:

- [QB64-PE](https://www.qb64phoenix.com/) + [Negamax](https://en.wikipedia.org/wiki/Negamax) solver
- [Visual Basic .NET](https://visualstudio.microsoft.com/free-developer-offers/) + [Minimax](https://en.wikipedia.org/wiki/Minimax) solver
- [Visual Basic .NET](https://visualstudio.microsoft.com/free-developer-offers/) + Crude solver
- [Visual Basic 6.0](https://winworldpc.com/product/microsoft-visual-bas/60) + Crude solver
- [Microsoft Visual Basic 1.0 for DOS](https://winworldpc.com/product/microsoft-visual-bas/10-for-dos) + Random play
- [Microsoft BASIC PDS 7.1](https://winworldpc.com/product/microsoft-basic/pds-71) + Random play
- [QuickBASIC 4.5](https://winworldpc.com/product/quickbasic/45) + Random play

## FEATURES

- Works natively on Windows, Linux, and macOS
- Uses the [InForm-PE](https://github.com/QB64-Phoenix-Edition/InForm-PE) GUI engine for [QB64-PE](https://github.com/QB64-Phoenix-Edition/QB64pe)
- **Human vs Computer** (default) and **Two Players** modes (`Game → Mode`)
- Configurable board sizes (`Game → Board Size`): presets (`5×4`, `6×5`, `7×6`, `8×7`, `9×6`) or custom dimensions from `4×4` up to `16×12`
- Configurable AI difficulty (`Game → Difficulty`): `Easy` (depth 2) through `Master` (depth 10), or custom depth (`1`–`64`)
- First-move selection (`Game → First Move`) in Human vs Computer mode
- Undo (`Ctrl+Z`), hints (`Shift+F1`), optional search statistics (`F4`), move log, score tracking, and per-player clocks
- Validated settings persisted to `FourUp.ini` beside the executable
- Multi-instance game engine API documented in [docs/ENGINE_API.md](docs/ENGINE_API.md)

## CONTROLS

| Key | Action |
| --- | --- |
| `1`–`9`, `0` | Drop a disc in columns 1–10 (or click a column) |
| `Ctrl+Z` | Undo last turn (1P) or last move (2P) |
| `F1` | How To |
| `Shift+F1` | Give Me A Hint |
| `F2` | New Game |
| `F3` | Custom Difficulty |
| `F4` | Toggle Search Stats |

## BUILD & RUN

- **IDE:** Open `FourUp.bas` in the QB64-PE IDE and press `F5` to compile and run.
- **Makefile:** Run `make` to build `FourUp` / `FourUp.exe`, `make run` to build and launch it, and `make test` to build and run the engine test suite (`tests/test_main.bas`). On Windows, use `mingw32-make` if `make` is not installed. Set `QB64PE_PATH` if QB64-PE is not located in `../QB64pe`, `../qb64pe`, or on your `PATH`.

## NOTES

This requires the latest version of [QB64-PE](https://github.com/QB64-Phoenix-Edition/QB64pe/releases/latest). QB64 and other forks of QB64 are not supported.

## LICENSE

Released under the [MIT License](LICENSE.md).
