# RainSoko verification

## Lua regression tests

Ten suites passed on Windows using a local build of Lua 5.4.8 and simulated Rainmeter measures. They exercised all 550 bundled puzzles, 4,400 work-area fit and position cases, 250 header layouts including the 4:1 wordmark-to-button font size, wider Open buttons, and the gap between button rows, all 12 turn transitions and 44 turn-frame references. Other cases included grouped and partial undo, redo, box selection, malformed level handling, import and picker callbacks, filters, solved-history migration, Prev/Next and cancellation, win and deadlock countdown calculations, number grouping, tooltip command dispatch, all eleven tooltip measure declarations and both selected-box routing preferences. A regression board distinguishes the strategies with 5 pushes and 26 total moves versus 7 pushes and 24 total moves. Settings tests cover saving and cancelling the preference. Goal highlight checks cover reachable, occupied and unreachable goals, settings commit and cancel, deselection, destination selection before movement, and the first keyboard push.

## Rainmeter 5.0 package

The 1.4.1 test run confirmed all six timers use the built-in ActionTimer measure. All ten Lua suites passed. The RMSKIN verifier checked the installer footer, ZIP CRCs, all eleven level file bytes against 1.4.0, absence of personal saves and test files, and PE architecture for all six unmodified DLLs. The package includes corresponding source archives and license notices for Animate 2.2.0, HotKey 1.0.0.12 and ToolTip 3.9.0.0. No live installation of the 1.4.1 package was performed.

## Rainmeter runtime

The host blocked launch of the isolated Rainmeter smoke-test instance. The user confirmed the button tooltips worked in their Rainmeter installation before opacity was made explicit and tooltip fade-in was disabled. The updated colors and all eleven measure declarations were verified by configuration tests. The final opacity, countdown cadence, Escape delivery, live file picker and mixed-DPI behavior were not independently checked in Rainmeter. On a Rainmeter test installation, load the skin with ToolTip, HotKey and Animate installed. Exercise mouse and keyboard navigation before and after each outcome, verify Esc preserves the attempt, hover and leave buttons around dialog changes, change monitors and check the win/deadlock bar and animated icons. Verify a grouped Windows number format and migrate a copy of legacy saves.

## Publication

The rights holder authorized publishing the RainSoko code and graphics under GPL-3.0-only. The ZIPs include the license text. Puzzle and plugin terms are documented separately. The user approved the updated skin after reviewing the badge and button changes. Automated checks cover same-size badge text, reserved width for 99 | 100%, header spacing and all five updated controls. Tooltips were confirmed by the user. Broader independent Rainmeter runtime testing remains open.

## RainSoko 1.4.2

Both Animate 2.3.0 DLLs match the upstream release and tagged archive byte for byte. Windows Defender's custom scan reported no threats in the completed RMSKIN. Archive CRCs, plugin architectures and the eleven unchanged collection files were verified. No live Rainmeter installation was performed.

## RainSoko 1.4.5

All ten Lua suites passed with simulated Rainmeter measures. Regressions covered shrinking after a taller level, centered Settings controls and panel, clearing an animated box and obsolete walls and goals on import, counting a box already on its goal, and retaining the original UTF-8 filename after save and reload. The file picker compiled in Windows PowerShell. The RMSKIN integrity and both DLL architectures were checked. No live Rainmeter installation or drag test was performed.
