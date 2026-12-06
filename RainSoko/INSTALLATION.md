# Installation and upgrade

1. Use [Rainmeter 5.0 or later](https://www.rainmeter.net/). Extract the release ZIP and copy the **RainSoko** directory into the Rainmeter skins directory, typically `Documents\Rainmeter\Skins`.
2. Install [jsmorley's ToolTip 3.9](https://github.com/jsmorley/PluginToolTip/releases/tag/v3.9.0.0) with the upstream `.rmskin`, or with Rainmeter stopped copy the matching `ToolTip.dll` from the ZIP's `ThirdParty\PluginToolTip\Plugins` folder into Rainmeter's user plugin directory, normally `%APPDATA%\Rainmeter\Plugins`. Choose x86 for 32-bit Rainmeter or x64 for 64-bit Rainmeter. A portable Rainmeter installation uses its own `Plugins` directory.
3. Install [HotKey by brianferguson](https://github.com/brianferguson/HotKey.dll) for arrow keys, shortcuts and Enter/Escape in confirmation dialogs. The mouse works independently. Install [Animate by jsmorley](https://github.com/jsmorley/PluginAnimate) to play the animated sprites and outcome icons. Static sprite images are included. ActionTimer, Mouse and RunCommand are supplied by Rainmeter. The import dialog uses Windows PowerShell 5.1 and Windows Forms.
4. Refresh Rainmeter and load **RainSoko.ini**. A click on the skin gives it keyboard focus. The level picker is opened from **Choose**.

### Upgrade from RainSokoban 1.3.23

Keep the existing installation until you have verified your saves. With both skins unloaded, copy the `@Resources\Savegames` directory contents from **RainSokoban** into the new **RainSoko** skin. This includes manual and automatic saves, solved history and imported collections used by those saves. For saves pointing to other external level files, keep those files at their recorded paths.

Solved status is stored per collection in `SolvedLevels.txt`. Collection identity follows puzzle order and board contents. Both old and current solved-history formats are readable. The next history write stores solved level numbers. **Clear solved history** applies to the current collection. The manual and automatic slots are independent.

### ToolTip license and source

The x86 and x64 ToolTip 3.9 binaries are unmodified files from the upstream 3.9 Rainmeter package. The corresponding tagged source archive, GPL-2.0 text and bundled PCRE notice are in `ThirdParty\PluginToolTip`. See the [tagged source](https://github.com/jsmorley/PluginToolTip/tree/v3.9.0.0) and the [plugin documentation](https://github.com/jsmorley/PluginToolTip/blob/main/Readme.md). The distribution includes the sources and build project for those DLLs.

Animate and HotKey are installed from their upstream projects. See [Animate's GPL-2.0 text](https://github.com/jsmorley/PluginAnimate/blob/main/LICENSE) and [libwebp notices](https://github.com/jsmorley/PluginAnimate/blob/main/Releases/WEBP-NOTICES.txt), and see the [HotKey project](https://github.com/brianferguson/HotKey.dll) for its source and installation instructions. Sasquatch attribution and redistribution terms are in [Credits](CREDITS.txt).
