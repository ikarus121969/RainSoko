# RainSoko 1.4.0 RC2 verification

## Lua regression tests

Ten suites passed on Windows using a local build of Lua 5.4.8 and simulated Rainmeter measures. They exercised all 550 bundled puzzles, 4,400 work-area fit and position cases, 250 header layouts including the 4:1 wordmark-to-button font size, wider Open buttons, and the gap between button rows, all 12 turn transitions and 44 turn-frame references. Other cases included grouped and partial undo, redo, box selection, malformed level handling, import and picker callbacks, filters, solved-history migration, Prev/Next and cancellation, win and deadlock countdown calculations, number grouping, tooltip command dispatch, all eleven tooltip measure declarations and both selected-box routing preferences. A regression board distinguishes the strategies with 5 pushes and 26 total moves versus 7 pushes and 24 total moves. Settings tests cover saving and cancelling the preference. Goal highlight checks cover reachable, occupied and unreachable goals, settings commit and cancel, deselection, destination selection before movement, and the first keyboard push.

## Archive and dependencies

The packaging verifier compared all eleven puzzle files byte for byte with the supplied 1.3.23 archive and compared the retained graphics. It checked the release archive for personal saves, development files, obvious credential patterns, duplicate entries and CRC errors. ToolTip 3.9 was taken from the official release. The package includes its x86 and x64 binaries, corresponding source, GPL-2.0 text and PCRE notice. The binaries were checked for their PE architecture.

## Rainmeter runtime

The host blocked launch of the isolated Rainmeter smoke-test instance. The user confirmed the button tooltips worked in their Rainmeter installation before opacity was made explicit and tooltip fade-in was disabled. The updated colors and all eleven measure declarations were verified by configuration tests. The final opacity, countdown cadence, Escape delivery, live file picker and mixed-DPI behavior were not independently checked in Rainmeter. On a Rainmeter test installation, load the skin with ToolTip, HotKey and Animate installed. Exercise mouse and keyboard navigation before and after each outcome, verify Esc preserves the attempt, hover and leave buttons around dialog changes, change monitors and check the win/deadlock bar and animated icons. Verify a grouped Windows number format and migrate a copy of legacy saves.

## Publication

The rights holder authorized publishing the RainSoko code and graphics under GPL-3.0-only. The ZIPs include the license text. Puzzle and plugin terms are documented separately. The user approved the updated skin after reviewing the badge and button changes. Automated checks cover same-size badge text, reserved width for 99 | 100%, header spacing and all five updated controls. Tooltips were confirmed by the user. Broader independent Rainmeter runtime testing remains open.
