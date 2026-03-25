# SudoQu

A Sudoku game built with [Love2D](https://love2d.org). Psychedelic color theme, procedural ambient music, auto-generated puzzles with guaranteed unique solutions.

## Features

- 3 difficulty levels (Easy / Medium / Hard)
- Unique-solution puzzle generation via backtracking
- HSV-based psychedelic color palette with per-box hue variation
- Procedural ambient music (no audio assets needed)
- Ripple and pop animations on cell interaction
- Star progression system (persisted across sessions)
- Touch, mouse, and keyboard input
- Responsive mobile-first layout
- Retina / HiDPI support

## Export

Build distributable packages:

```bash
./export.sh love      # .love file (cross-platform)
./export.sh macos     # macOS .app bundle
./export.sh dmg       # macOS .dmg installer
./export.sh windows   # Windows .exe
./export.sh all       # all of the above
```

Output goes to `build/`.

**Windows:** Download [love-11.5-win64.zip](https://love2d.org) and extract as `love-win64/` in the project root.

## Project Structure

| File          | Role                                      |
| ------------- | ----------------------------------------- |
| conf.lua      | Love2D window config                      |
| main.lua      | Entry point, font scaling, input dispatch |
| game.lua      | Game state machine, menu and numpad UI    |
| grid.lua      | Board state, rendering, cell selection    |
| generator.lua | Backtracking solver, puzzle generation    |
| theme.lua     | HSV color system, palette, background     |
| anim.lua      | Tween engine, particle effects            |
| music.lua     | Procedural ambient music synthesis        |
| stats.lua     | Persistent star tracking                  |
| export.sh     | Build script for distribution             |

## License

MIT
