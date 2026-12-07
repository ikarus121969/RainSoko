# Installation and upgrade

1. Install [Rainmeter 5.0 or later](https://www.rainmeter.net/).
2. Open **RainSoko_1.4.5.rmskin** and choose **Install**. The installer uses the Animate, HotKey and ToolTip DLLs for your Rainmeter architecture.
3. If the skin does not load automatically, load **RainSoko.ini** from Rainmeter. Click the skin for keyboard focus. Open the level picker with **Choose**.

The package merges the skin on upgrade and includes no personal save files. Back up your RainSoko folder before upgrading if you have edited settings or other skin files. ActionTimer is a built-in measure in Rainmeter 5.0. Mouse and RunCommand are supplied by Rainmeter. The import dialog uses Windows PowerShell 5.1 and Windows Forms.

### Upgrade from a previous version

Keep the existing installation until you have verified your saves. With both skins unloaded, copy the `@Resources\Savegames` directory contents from your previous **RainSoko** or **RainSokoban** skin into the new **RainSoko** skin. This includes manual and automatic saves, solved history and imported collections used by those saves. For saves pointing to other external level files, keep those files at their recorded paths.

Solved status is stored per collection in `SolvedLevels.txt`. Collection identity follows puzzle order and board contents. Both old and current solved-history formats are readable. The next history write stores solved level numbers. **Clear solved history** applies to the current collection. The manual and automatic slots are independent.

### Plugins and licenses

The package includes unmodified upstream DLLs for both Rainmeter architectures. The installed skin's `ThirdParty` folder contains the corresponding sources, license texts and checksums.

- Animate 2.3.0 plays animated sprites and outcome icons. GPL-2.0 and libwebp notices are included. [Upstream release](https://github.com/jsmorley/PluginAnimate/releases/tag/v2.3.0)
- HotKey 1.0.0.12 handles arrow keys, shortcuts and Enter/Escape in confirmation dialogs. Its source grants GPL-2.0-or-later. [Upstream source](https://github.com/brianferguson/HotKey.dll/tree/d26bfb8885d606f6003998e3d29fe64708d2d76c)
- ToolTip 3.9.0.0 displays button tooltips. GPL-2.0 and PCRE notices are included. [Upstream release](https://github.com/jsmorley/PluginToolTip/releases/tag/v3.9.0.0)

Sasquatch attribution and redistribution terms are in [Credits](CREDITS.txt).
