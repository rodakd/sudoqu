# SudoQu

A Sudoku game built with [Love2D](https://love2d.org). Psychedelic color theme, procedural ambient music, auto-generated puzzles with guaranteed unique solutions.

![preview](preview.gif)

## Features

- 3 difficulty levels (Easy / Medium / Hard)
- **Multiplayer** — create a game, share a 5-char code, race to solve the same puzzle
- Unique-solution puzzle generation via backtracking
- Separate star progression for single player and multiplayer
- HSV-based psychedelic color palette with per-box hue variation
- Procedural ambient music (no audio assets needed)
- Ripple and pop animations on cell interaction
- Touch, mouse, and keyboard input
- Responsive mobile-first layout
- Retina / HiDPI support

## Multiplayer

Start the relay server:

```bash
lua server.lua         # default port 12345
lua server.lua 9000    # custom port
```

Requires luasocket (`luarocks --local install luasocket`).

Player 1 clicks **Multiplayer → Create Game**, picks a difficulty, and shares the displayed code. Player 2 clicks **Multiplayer → Join Game** and enters the code. Both solve the same puzzle — first to finish wins.

### Environment Variables

| Variable      | Purpose                                 | Default     |
| ------------- | --------------------------------------- | ----------- |
| `SUDOQU_HOST` | Server hostname for client              | `localhost` |
| `SUDOQU_PORT` | Server port for client                  | `12345`     |
| `SUDOQU_DEV`  | Set to `1` for 1-cell puzzles (testing) | disabled    |

Example: `SUDOQU_HOST=192.168.1.5 love .`

## Export

Build distributable packages (self-contained, no Love2D needed by players):

```bash
./export.sh love      # .love file (requires Love2D installed)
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
| stats.lua     | Persistent star tracking (SP/MP separate) |
| net.lua       | TCP client for multiplayer                |
| server.lua    | Standalone multiplayer relay server       |
| export.sh     | Build script for distribution             |

## License

MIT
