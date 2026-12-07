# RainSoko source and verification

Sokoban skin for Rainmeter 5 on Windows with 550 Sasquatch puzzles by David W. Skinner, mouse and keyboard controls, automatic box routing, undo/redo, and custom level imports.

`RainSoko/` is the installable skin and contains the game engine (`Game.lua`), Rainmeter integration (`RainSoko.lua`), puzzle browser (`LevelSelection.lua`), solved-history reader/writer (`SolvedLevels.lua`), native file-dialog source (`LevelPicker.cs`), art and levels. `ThirdParty/` contains ToolTip upstream binaries, source and notices. `tests/` is the development suite and ships only in this source bundle.

See [Skin README](RainSoko/README.md), [Installation](RainSoko/INSTALLATION.md), [Credits](RainSoko/CREDITS.txt) and [verification](VERIFICATION.md). To repeat the Lua tests, copy the skin to a disposable directory and run each script in `tests/` with standard Lua from the copied skin directory. The scripts use simulated Rainmeter measures. Tests may write temporary fixtures.

## Public repository

The rights holder authorized public distribution of the RainSoko code and graphics under GPL-3.0-only. Keep the existing credits and dependency notices. Exclude real saves, imported user levels, caches and credentials.

Release archives contain the installable skin and the ToolTip distribution. Tags identify the source used to build each release.

## License

RainSoko's own code and graphics are licensed under GPL-3.0-only. See LICENSE. The Sasquatch collections retain their original terms. The separately distributed ToolTip binaries and corresponding source retain the upstream license and notices.
