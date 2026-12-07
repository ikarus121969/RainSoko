# RainSoko — Sokoban for Rainmeter with 550 puzzles

RainSoko is a playable Sokoban skin for Rainmeter 5 on Windows. Push every box onto a goal. You can play one move at a time with the keyboard or use the mouse to send the player or a selected box along a route.

## What’s new in 1.4.5

- Switching level sets redraws the board from the new level and clears walls, boxes, goals and highlights from the previous board. Both box badges are recalculated, including boxes that start on a goal.
- The footer shows the original level-set filename and keeps it when you save and resume. Older imports without a saved filename display “Imported level set”.
- The skin window shrinks to the current level’s height. The Settings panel stays centered with its controls.

## Download and install

1. Install [Rainmeter 5.0 or later](https://www.rainmeter.net/).
2. Download [RainSoko_1.4.5.rmskin](https://github.com/ikarus121969/RainSoko/releases/download/v1.4.5/RainSoko_1.4.5.rmskin), open it and click **Install**. The package includes Animate 2.3.0, HotKey 1.0.0.12, and ToolTip 3.9.0.0 for 32-bit and 64-bit Rainmeter. For a portable Rainmeter installation, open **SkinInstaller.exe** from the Rainmeter folder and select the package.
3. If the skin does not load automatically, open Rainmeter’s **Manage** window and load **RainSoko\RainSoko.ini**.

If you are upgrading, back up **@Resources\Savegames** first. When moving from RainSokoban 1.3.23, copy that folder’s contents into the new RainSoko skin with both skins unloaded. This carries over saved attempts, solved-level history and imported collections stored there. See the [release page](https://github.com/ikarus121969/RainSoko/releases/tag/v1.4.5) for release notes.

## Controls and routing

- Click the skin to give it keyboard focus, then use the arrow keys. With the mouse, click a floor tile to walk there.
- Click a box to select it in blue, then click a destination. RainSoko finds a legal route for that box with the other boxes held in place. Click the selected box again to deselect it.
- In **Settings → Box routing**, choose **Fewest pushes** or **Fewest player moves**. The second option counts walking and pushing steps together and may use more pushes.
- Enable **Show box movement path** to display the remaining push route. Enable **Highlight reachable goals** to mark reachable free goals in yellow. The highlights clear when you choose a reachable destination, push the selected box with the keyboard or deselect it.
- **Undo** and **Redo** work on single moves and grouped automatic box routes, including interrupted routes. **Restart** starts the current level again.
- With the skin focused, **Ctrl+Z** undoes, **Ctrl+Y** redoes, **Ctrl+S** saves and **Ctrl+O** opens a level collection.

## Levels, progress and settings

- **550 original puzzles** from David W. Skinner’s Sasquatch I–XI collections. Sasquatch I is the default.
- **Choose** opens graphical level previews with filters for all, unsolved or solved levels. A green check marks a previously completed level.
- The previous and next arrows wrap within the current collection. Leaving a started, unfinished attempt, including a deadlock, asks for confirmation. **No** or **Esc** keeps the attempt and its undo/redo history.
- **Open Level-Set** imports .sok, .txt and .xsb collections using the Windows file picker. **Open Default Level-Set** returns to Sasquatch I.
- The diskette and folder buttons save and load a manual attempt. Automatic saving and resume use a separate slot. Solved-level history is stored per collection and can be cleared for the current collection in Settings.
- The badges show level number, moves, pushes, total boxes and boxes on goals. **On Goals** displays both the count and percentage, for example **3 | 75%**. Numeric counters use Windows digit grouping.
- The board is horizontally centered and scales down to fit the monitor work area. Settings let you choose a preferred tile size and toggle movement and turn animations. **Help** and **About** are available from the gear button.
- Win and deadlock panels show a countdown and close after ten seconds or on click. Header buttons have opaque English tooltips.

## Credits and source

Puzzle design by David W. Skinner. The 11 Sasquatch collections are included byte for byte with their original attribution. Thanks to jsmorley for ToolTip and Animate, and to brianferguson for HotKey. RainSoko’s code and artwork are licensed under GPL-3.0-only. The level collections and plugins retain their original terms. The package includes the corresponding plugin source and license notices.

[GitHub repository](https://github.com/ikarus121969/RainSoko) · [Report an issue](https://github.com/ikarus121969/RainSoko/issues)

## Source and verification

`RainSoko/` is the installable skin and contains the game engine (`Game.lua`), Rainmeter integration (`RainSoko.lua`), puzzle browser (`LevelSelection.lua`), solved-history reader/writer (`SolvedLevels.lua`), native file-dialog source (`LevelPicker.cs`), art and levels. `ThirdParty/` contains upstream plugin binaries, source and notices. `tests/` is the development suite and ships only in this source bundle.

See [Skin README](RainSoko/README.md), [Installation](RainSoko/INSTALLATION.md), [Credits](RainSoko/CREDITS.txt) and [verification](VERIFICATION.md). To repeat the Lua tests, copy the skin to a disposable directory and run each script in `tests/` with standard Lua from the copied skin directory. The scripts use simulated Rainmeter measures. Tests may write temporary fixtures.

## Public repository

The rights holder authorized public distribution of the RainSoko code and graphics under GPL-3.0-only. Keep the existing credits and dependency notices. Exclude real saves, imported user levels, caches and credentials.

Release archives contain the installable skin and bundled plugins. Tags identify the source used to build each release.

## License

RainSoko's own code and graphics are licensed under GPL-3.0-only. See LICENSE. The Sasquatch collections retain their original terms. The separately distributed plugin binaries and corresponding source retain their upstream licenses and notices.
