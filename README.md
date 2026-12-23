# Undot

Undot is a top-down twin-stick survival shooter built with Godot. You're a lone dot fighting off hordes of undead dots in a grimy, muted pixel-art arena that changes color every run. Weapons never show, only their fire does. A homage to a long-lost Android game.

## Play

| Build | Link |
|---|---|
| Stable (`main`) | https://victorbrayner.github.io/undot/ |
| Testing (`develop`) | https://victorbrayner.github.io/undot/test/ |

Safari on iPhone has no full screen button for web pages. Instead, open the link in Safari and use Share > Add to Home Screen to play full screen. No app store involved.

## Running

Open the project with [Godot 4.8](https://godotengine.org/download) and press F5.

## Controls

| Action | Touch | Gamepad | Keyboard and mouse |
|---|---|---|---|
| Move | Left joystick | Left stick or D-pad | `WASD` |
| Aim and fire | Right joystick | Right stick | Hold left mouse button |
| Pause | Button in the corner | Start | `Esc` or `P` |
| Switch 60/120 Hz (in menus) | Tap the rate | Y | `H` |
| Full screen | Tap the option (in menus) | | `F` |

## Development

| Path | What it holds |
|---|---|
| `main/` | One run, from the title screen to game over |
| `player/`, `enemies/`, `weapons/`, `pickups/` | Gameplay. Zombie and weapon kinds are `.tres` files in the `types/` folders |
| `arena/`, `effects/`, `audio/`, `ui/`, `common/` | Floor, feedback, sound, interface and shared helpers |
| `tools/` | Python scripts that generate the icons, font and sounds |
| `tests/` | Headless smoke test |

```
godot --headless --import
godot --headless --fixed-fps 60 --quit-after 9000 -s res://tests/smoke.gd
```

Pushing to `main` or `develop` tests both and publishes the site.
