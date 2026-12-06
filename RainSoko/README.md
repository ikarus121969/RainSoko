# RainSoko 1.4.0 RC2

RainSoko is a Sokoban skin for Rainmeter 5 on Windows. The default collection is Sasquatch I. All eleven original Sasquatch collections are included, for a total of 550 puzzles by David W. Skinner.

See [Installation](INSTALLATION.md) for setup, upgrading from RainSokoban, plugin dependencies and notices. See [Credits](CREDITS.txt) for level and plugin attribution.

## Play

Push every box onto a goal. Click the skin to use the arrow keys, or click a floor tile to walk there. Click a box, then a reachable destination, to route that box automatically. Click the selected box again to deselect it.

- **Prev / Next** wrap within the current collection. Confirm before leaving a started, unfinished attempt, including a deadlock. **No** or **Esc** returns to the attempt with undo and redo intact.
- **Undo / Redo** operate on one manual move or one grouped automatic box route, including an interrupted route. **Restart** starts the current level again.
- **Choose** shows previews. Cycle the filter through all, unsolved and solved levels. The green check marks a previously completed level.
- **Open** imports a `.sok`, `.txt` or `.xsb` collection. **Default** returns to Sasquatch I.
- **Save / Load** manage the current attempt separately from the automatic save and solved-level history.
- **Settings** includes tile size, animation, turn animation, box movement path, routing preference, solved history, Help and About.

For a selected box, **Settings → Box routing** chooses **Fewest pushes** (default) or **Fewest player moves**. Fewest player moves counts walking and pushing steps together and may choose a route with more pushes. Select **OK** to save the preference. In Settings, **Highlight reachable goals** marks the free goals the selected box can reach without moving other boxes. The yellow markers clear when you click a reachable destination, push the box with the keyboard, or deselect it. The option starts off.

With the skin focused, use **Ctrl+Z** for Undo, **Ctrl+Y** for Redo, **Ctrl+S** for Save and **Ctrl+O** for Open.

The RainSoko wordmark uses blue shades sampled from the Rainmeter icon, a soft diagonal shadow, and a font size four times that of the header buttons. The board is horizontally centered and scales down to fit the monitor work area. The skin uses the preferred tile size whenever it fits. The Level, Moves, Pushes and Boxes counters use Windows digit grouping. The On Goals badge shows the number of boxes on goals and their share of all boxes, rounded down to a whole percent. The win and deadlock panels dismiss after ten seconds or on click.

## License

RainSoko's own code and graphics are licensed under GPL-3.0-only. See LICENSE. The Sasquatch collections retain their original terms. The separately distributed ToolTip binaries and corresponding source retain the upstream license and notices.
