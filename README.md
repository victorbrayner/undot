# Undot

Undot is a top-down twin-stick survival shooter built with Godot. You're a lone dot fighting off hordes of undead dots in a grimy, muted pixel-art arena that changes color every run. Weapons never show, only their fire does. A homage to a long-lost Android game.

![The player holds off a crowd with a submachine gun while the boss spits a ring of shots](.github/screenshot.png)

**[Play it in the browser](https://victorbrayner.github.io/undot/)**, on a phone or a computer. Free, no account, in English and Portuguese.

## The game

Survive as long as you can and beat the record. There is no end: the crowd only grows.

- **Weapons:** the pistol never runs out. The submachine gun, shotgun, flamethrower, rifle and launcher do.
- **Zombies:** six kinds, from fast runners to giants, including some that spit and some that charge. Hordes come every 40 seconds, and a boss from minute three.
- **Pickups:** medkits, bombs, freezes, shields and, rarely, a wipeout. Kills leave them, and tougher zombies leave more.
- **Combo:** killing fast multiplies the score up to five times. Getting hit costs a level.
- **Clearing the arena:** leave no zombie standing after a crowd of 15 or more for a bonus.

What changed in each version is in the [changelog](CHANGELOG.md), in Portuguese.

## Leaderboard

Pick a nickname in the menus to join. It is optional, and there is nothing to sign up for. Each gameplay version has its own board, shared by phones and computers. Runs made offline are sent later.

It stores the nickname, a random id and the runs sent: score, time, kills, the kind of controls used and when. The player's key stays on the device, so clearing the site's data means starting over as a new player.

## Builds

The stable site is the released version. The testing one gets every change first, with its own leaderboard.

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

Browsers do not count gamepad buttons as interacting with a page. If there is no sound or full screen does not open, click or press a key once.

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

The leaderboard is off when running from source: `online/server` in `project.godot` is empty, and only the published sites get an address. To run one locally, see the [server README](server/README.md#running).

Pushing to `main` or `develop` runs the tests, including the game against a local leaderboard server, and publishes both sites. The server itself is deployed by hand.

## Releases

The version is `config/version` in `project.godot`. The minor number goes up when gameplay changes, the patch number for fixes and polish. After a merge into `main` is published, CI tags it and creates the [release](https://github.com/victorbrayner/undot/releases), with that version's section of `CHANGELOG.md` and the web build. Nothing happens if the version is already tagged.

The menus show the version. The test site adds `-dev` and the commit.

## License

The code is here to be read, not reused: all rights reserved. See [LICENSE](LICENSE).

Made with [Godot Engine](https://godotengine.org/license), which has its own license.
