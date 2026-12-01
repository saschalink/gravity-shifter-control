# Gravity Shifter Control

> Can you rescue an astronaut stranded in space with nothing but boring equipment? *(pun intended)*

My submission for the [GitHub Game Off 2026](https://itch.io/jam/game-off-2026). Theme: **SHIFT**.

▶ Play it on [itch.io](https://saschalink.itch.io/gravity-shifter-control). Enjoy!

---

## About This Game

An astronaut is stranded at the edge of our solar system, and your only weapons are... well, not weapons exactly: heavy drilling equipment and a radio.

*Gravity Shifter Control* is built around **indirect control**: you never move the astronaut directly. Instead, you guide them from above. You steer the Gravity Shifter that orbits their dome and fire gravity pulses to clear the path, and you send radio orders at junctions to point the way home.

![A gravity pulse pulls a mine into the corridor, where it goes off next to the astronaut](screenshots/gameplay.png)

| ![The title screen](screenshots/title.png) | ![The journey map, warping from Saturn to Jupiter](screenshots/warp.png) |
|---|---|

It is a roguelite that is easy to pick up. Levels are procedurally generated, which adds some exploration to the game. It takes focus, a little skill and some luck to make it onto the leaderboard. You probably won't make it on your first run, but reaching it is absolutely possible.

## Controls

| Action | Keyboard | Controller |
|---|---|---|
| Pulse (hold) | `SPACE` / `ENTER` | A |
| Shield | `C` | B |
| Fire weapon | `X` | X |
| Next weapon | `V` | Y |
| Steer the Shifter | `L SHIFT` / `R SHIFT` or `Q` / `E` | LB / RB |
| Send an order | `↑ ← ↓ →` or `W A S D` | D-pad |
| Pause menu | `ESC` / `BACKSPACE` | START |

For the most authentic feel, steer the Gravity Shifter with the **SHIFT** keys.

If it is all too easy, you can even play it one-handed, WASD style.

## How to Run

**In the browser (no install):** head over to [itch.io](https://saschalink.itch.io/gravity-shifter-control).

**From source:**

```bash
git clone https://github.com/saschalink/gravity-shifter-control.git
```

Import the project into **Godot 4.7.2** and run it (`Cmd + B` on macOS, `F5` on Linux and Windows).

## Further Notes

The artwork is mediocre at best. But it's a lo-fi space opera if you just let it be.

### Playing the Game

- The game supports a controller; the button icons follow the Xbox layout.
- In the browser on itch.io:
  - In fullscreen, use `BACKSPACE` instead of `ESC` for the pause menu. The browser takes `ESC` to leave fullscreen.
  - Make sure the game has focus (click into it once) so it receives your input.
- The leaderboard is local only: your scores stay on your device (in the browser, in that browser's storage). It is not hosted as a service, so you won't see other players' scores.

### How I Tested the Game

- I spent most of November on development, including 25+ hours of playtesting: Safari and Chrome on macOS, and smoke tests in Firefox on Linux.
- I am a solo developer, so the difficulty may not be balanced perfectly. I tried my best, and I hope you enjoy playing the game as much as I enjoyed making it.

## Credits

- **Game design, code, pixel art, sounds and music:** Sascha Link
- **Engine:** [Godot Engine](https://godotengine.org) (MIT License)
- **Font:** [Press Start 2P](https://fonts.google.com/specimen/Press+Start+2P) by CodeMan38 (SIL Open Font License 1.1)
- **Godot Engine logo** by Andrea Calabró, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The logo stands for the engine only; the Godot developers do not endorse this game.

## License

This repository is public so that the source of the game can be read. It is **not open source**.

- **Code:** [PolyForm Strict License 1.0.0](LICENSE-CODE.md). You may read it and run it for noncommercial purposes; you may not distribute or change it.
- **Graphics, sounds, music and texts:** [all rights reserved](LICENSE-ASSETS.md). You may not copy, reuse or sell them.
- **Third-party material** (Godot Engine, Press Start 2P, Godot Engine logo): under its own licences, see [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

[LICENSE.md](LICENSE.md) says which terms cover which files. The linked terms decide, not this summary.

Copyright © 2026 Sascha Link. All rights reserved.
