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
| Menus | Tap | D-pad or left stick, A to confirm, B to go back | Mouse, or arrows and `Enter` |
| Typing a name | Tap | Also X to delete, Y for a space, Start for OK | Type, `Enter` |
| Full screen | In the menus | In the menus | `F` |

## Development

| Path | What it holds |
|---|---|
| `main/` | One run, from the title screen to game over |
| `player/`, `enemies/`, `weapons/`, `pickups/` | Gameplay. Zombie and weapon kinds are `.tres` files in the `types/` folders |
| `arena/`, `effects/`, `audio/`, `ui/`, `common/` | Floor, feedback, sound, interface and shared helpers |
| `locale/` | Translations. English is the source, Portuguese is `pt_BR.po` |
| `tools/` | Python scripts that generate the icons, font and sounds |
| `tests/` | Headless tests: the game, and its side of the leaderboard |
| `server/` | Online leaderboard, see its [README](server/README.md) |

```
godot --headless --import
godot --headless --fixed-fps 60 --quit-after 16000 -s res://tests/smoke.gd
```

Pushing to `main` or `develop` tests both and publishes the site.

## Releases

The version is `config/version` in `project.godot`. The minor number goes up when gameplay changes, the patch number for fixes and polish. After a merge into `main` is published, CI tags it and creates the [release](https://github.com/victorbrayner/undot/releases), with that version's section of `CHANGELOG.md` and the web build. Nothing happens if the version is already tagged.

The menus show the version. The test site adds `-dev` and the commit.
