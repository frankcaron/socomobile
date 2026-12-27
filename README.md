# Socomobile

A third-person tactical shooter for iPhone. Hold an arena against waves of enemies, earn cash, and spend it between waves to survive the next one.

Built with [Godot 4.8](https://godotengine.org) and GDScript. The current build is a playable greybox: the core loop works, and all art is placeholder.

- [Design and roadmap](docs/DESIGN.md)
- [Working conventions](CLAUDE.md)

## Play it on your Mac

1. Install the standard (not .NET) build of **Godot 4.8**.
2. In Godot's project list choose **Import** and pick `project.godot`.
3. Press **Cmd+B** to play. Click the window to capture the mouse.

| Action | Mac | iPhone | Controller (either) |
| --- | --- | --- | --- |
| Move | WASD | Drag on the left | Left stick |
| Look | Mouse | Drag on the right | Right stick |
| Fire | Left click | FIRE (drag it to steer) | RT |
| Aim | Hold right click | AIM (toggle) | Hold LT |
| Reload | R | RLD | X |
| Swap gun | Q | SWAP | Y |
| Menus | Click | Tap | D-pad or left stick, A to choose |
| Close or reopen the armory | | | B, ☰ |
| Release mouse | Esc | | |

Controllers can be connected at any time. The touch buttons hide while you use one and return when you touch the screen.

To see the touch layout on a Mac, run `/Applications/Godot.app/Contents/MacOS/Godot --path . -- --touch`.

## Run it on your iPhone

You need Xcode, signed in with your Apple ID.

1. In Godot, choose **Editor > Manage Export Templates** and install the 4.8 templates.
2. Run `cp export_presets.example.cfg export_presets.cfg`. Git ignores the copy.
3. In **Project > Export > iOS**, fill in your 10-character **App Store Team ID**. Change the bundle identifier if you like.
4. Click **Export Project** and save to `build/ios/socomobile.xcodeproj`.
5. Open that project in Xcode, choose your iPhone and press Run.

## Test

```sh
scripts/test.sh
```

This runs the rule tests, checks the touch and controller controls, then runs a bot that plays the real game: it clears two waves, buys and upgrades a FAMAS, extracts, then dies on a second run. GitHub Actions runs the same script on every push.
