# Icarus Minimap

A minimap mod for the Steam game **Icarus** that shows your position, teammates, tames and nearby buildings on screen while you play, built as a client-side [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) Lua mod.

- Draws a small minimap in the top left corner of the screen, using the game's own map textures (no images shipped).
- Shows your facing, teammates, your tames and nearby buildings, including the bridges, ramps and stairs you built.
- Marks nearby drills, generators, pumps and beacons with small icons (optional).
- Shows how far away your waypoint and teammates are, on the game's own compass bar (optional).
- Has a settings window with checkboxes. Your choices are remembered between games.
- Respects the game's fog of war: places you haven't explored stay dark.
- Hides itself while a game menu is open.
- Optional browser viewer for a second screen.

It only reads game state. It does not change any game file or save data. It writes four files of its own: `fog.png` and `position.json` in the mod's folder, and `IcarusVanillaPlus_Minimap_settings.txt` and `IcarusVanillaPlus_menu.txt` in `ue4ss\Mods`.

Part of the **Icarus Vanilla+** package: the [Icarus Vanilla+ Mod Manager](https://github.com/javidigani/icarus-vanilla-plus-mod-manager) installs these mods, keeps them up to date and turns each one on or off.

## Install with the mod manager (easiest)

The mod manager is the easiest way to install the Vanilla+ mods and turn them on or off. It is a small Windows app, and it can install UE4SS for you too.

1. Download [IcarusVanillaPlus-Setup.exe](https://github.com/javidigani/icarus-vanilla-plus-mod-manager/releases/latest/download/IcarusVanillaPlus-Setup.exe) and run it. Windows may warn about an unknown publisher, because the app isn't signed. To run it anyway, choose **More info**, then **Run anyway**.
2. Open **Icarus Vanilla+ Mod Manager** from the Start menu.
3. Confirm the Icarus folder it finds, or choose the folder yourself.
4. Close Icarus. If the manager offers to install UE4SS, do that first. Then turn on **Minimap** with its switch. The first time, that also installs it.

If you'd rather not install the manager, its [releases page](https://github.com/javidigani/icarus-vanilla-plus-mod-manager/releases/latest) also has a zip with the same app. Extract it into a folder of its own and open `Icarus Vanilla+ Mod Manager.exe`.

If you only want this one mod, you can install it without the manager, with an AI agent or by hand:

## Install with an AI agent

If you use an AI coding agent that can work with files on your PC (for example Claude Code), paste this prompt into it:

```text
Install the Icarus minimap mod from https://github.com/javidigani/icarus-vanilla-plus-minimap on this
Windows PC, following the "Manual install" steps in its README.

1. Find my Icarus install through Steam (check every Steam library folder listed in
   steamapps\libraryfolders.vdf). The target folder is
   <library>\steamapps\common\Icarus\Icarus\Binaries\Win64.
2. If UE4SS is not already there (no dwmapi.dll and ue4ss folder in Win64), download the
   stable UE4SS v4.0.0 zip (UE4SS_v4.0.0.zip, not the zDEV one) from
   https://github.com/UE4SS-RE/RE-UE4SS/releases and extract dwmapi.dll and the ue4ss
   folder into Win64.
3. Copy the IcarusVanillaPlus_Minimap folder from the repository into Win64\ue4ss\Mods\, keeping
   its enabled.txt file. If an older copy is there, copy over it and don't delete anything:
   it can hold my settings and map images. Keep IcarusVanillaPlus_Minimap_settings.txt in Mods too.
   If there is a folder called IcarusMinimapBridge, the mod's earlier name, rename it to
   IcarusVanillaPlus_Minimap before copying, and remove its line from Mods\mods.txt if it has one.
4. Apart from replacing an older copy of this mod, only add new files. Don't change, move or delete any existing game file, and don't
   touch my save data.
5. Before each step, tell me what you will download or copy and where, and wait for my OK.
   At the end, list every file you added so I can remove them later.
```

Then start Icarus and load into a prospect. Check the agent's steps before you approve them, as you would with any download.

## Manual install

You only copy UE4SS and this mod folder into the game's `Win64` folder by hand.

1. Download the **stable UE4SS v4.0.0** release (the `UE4SS_v4.0.0` zip, not the `zDEV` one) from
   https://github.com/UE4SS-RE/RE-UE4SS/releases
2. Extract `dwmapi.dll` and the `ue4ss` folder into
   `<Steam library>\steamapps\common\Icarus\Icarus\Binaries\Win64`.
   These are new files; no existing game file is changed.
3. Copy the `IcarusVanillaPlus_Minimap` folder from this repository into
   `...\Win64\ue4ss\Mods\`, so you end up with `...\Win64\ue4ss\Mods\IcarusVanillaPlus_Minimap\Scripts\main.lua`.
   The `enabled.txt` file inside it turns the mod on.
4. Start Icarus and load into a prospect. The minimap appears in the top left corner, under your level and experience.

### Updating

The mod manager updates the mod for you. If you installed it without the manager:

Close Icarus and replace the mod's folder with the new one. Your choices are kept beside it, in `ue4ss\Mods\IcarusVanillaPlus_Minimap_settings.txt`.

Copy the new folder over the old one instead of deleting it first if you added map images in `viewer\maps`, or if the old folder still has a `settings.txt` in it. The mod moves that file out the next time the game starts.

The folder was called `IcarusMinimapBridge` before. If you have that one, close Icarus, rename it to `IcarusVanillaPlus_Minimap`, and copy the new folder over it. If `ue4ss\Mods\mods.txt` has a line for `IcarusMinimapBridge`, delete that line. Files in `ue4ss\Mods` that start with `IcarusMinimapBridge_` are renamed by the mod. If both folders are there and turned on, only the old one runs.

### Optional: second-screen browser viewer

Run `IcarusVanillaPlus_Minimap\viewer\start-viewer.cmd` while in game. It starts a tiny localhost-only
web server and opens http://localhost:8765/. For terrain in the viewer, put full-map images in
`viewer\maps\` (see the note there). To stop the mod writing `position.json`, close
the game and set `viewerFile=false` in `ue4ss\Mods\IcarusVanillaPlus_Minimap_settings.txt`.

## Controls

| Key | Action |
| --- | --- |
| F2 | Open or close the menu: **Minimap** shows or hides the minimap, and its option **Settings** opens the settings |

Each Vanilla+ mod with something to show has one slice in the menu. Point at **Minimap**, and its options slide out as smaller slices: **Show** or **Hide**, and **Settings**. A click on the big slice shows or hides the minimap right away. The middle of the menu says what a click does. F2 or Esc closes it without a choice. If this is your only mod with something to show, **Minimap** and **Minimap settings** are the big slices. A faint line in the minimap's lower left corner reminds you of the key.

The key is the same for all Vanilla+ mods. To use another one, change `KEY` in `ue4ss\Mods\IcarusVanillaPlus_menu.txt` and restart the game. The file appears after the first start. Pick a key the game doesn't use: F3, for example, is its Take Screenshot key.

To walk around with the minimap without starting the game, download [docs/simulation.html](docs/simulation.html) and open it in a browser.

In the settings window, click a row or press its number:

| Number | Option | At first |
| --- | --- | --- |
| 1 | Minimap | on |
| 2 | Player names on the minimap | off |
| 3 | Animal names on the minimap | off |
| 4 | Show buildings | on |
| 5 | Drills, generators, pumps and beacons | on |
| 6 | Minimap width: 300 m, 600 m or 1200 m | 600 m |
| 7 | Distances on the compass | on |
| 8 | Cairns on the minimap, only if you have the Cairn Atlas mod | on |

While the minimap is off, options 2 to 6 stay visible but are disabled. They keep your choices. The compass distances work without the minimap. They are shown for your waypoint and your teammates only, not for the other markers on the compass.

The zoom is number 6. F2 closes the window. Esc closes it too, but may also open the game's own menu. Your choices are kept in `ue4ss\Mods\IcarusVanillaPlus_Minimap_settings.txt`. Delete that file to go back to the defaults.

If you used the separate `IcarusCompassDistances` mod before, remove it. This mod now does the same, and with both you get every distance twice.

### Fog of war

The minimap clears around the places you have explored, with a soft edge modelled on the game's own map, and updates as you explore.
Buildings and machines in unexplored places are hidden too. Players, your tames and waypoints always show.
If the mod can't read what you have explored, the terrain stays dark. The browser viewer has the same fog.

## Uninstall

Delete the `IcarusVanillaPlus_Minimap` folder, and `IcarusVanillaPlus_Minimap_settings.txt` beside it. If you remove all Vanilla+ mods, delete `IcarusVanillaPlus_menu.txt` there too. To remove UE4SS entirely, delete `dwmapi.dll` and the `ue4ss` folder from `Win64`.

## Troubleshooting

Look in `...\Win64\ue4ss\UE4SS.log` for lines starting with `[IcarusVanillaPlus_Minimap]`.

## Files

| Path | What it does |
| --- | --- |
| `Scripts/main.lua` | Entry point: reads game state, key binds, viewer file |
| `Scripts/renamed.lua` | Keeps the mod from running twice while a copy under its earlier name is still turned on |
| `Scripts/bar.lua` | Tells the optional Icarus Vanilla+ icon bar that this mod is running |
| `Scripts/menu.lua`, `Scripts/wheel.lua` | The menu, the same in every Vanilla+ mod that has something to show |
| `menu/` | The pictures of the menu |
| `IcarusVanillaPlus_menu.txt` | In `ue4ss\Mods`: the key that opens the menu |
| `Scripts/overlay.lua` | Builds and draws the in-game minimap widget |
| `Scripts/mapdata.lua` | Map bounds and texture paths per map |
| `Scripts/tracker.lua`, `Scripts/buildings.lua` | Building outlines |
| `Scripts/infrastructure.lua` | Drill, generator, pump and beacon icons |
| `Scripts/compass.lua`, `Scripts/compass_labels.lua` | Distances on the compass |
| `Scripts/settings.lua`, `Scripts/window.lua` | Saved options and the settings window |
| `Scripts/keep.lua` | Keeps the saved options outside the mod's folder |
| `Scripts/fonts.lua` | Finds the game's own fonts |
| `Scripts/cairns.lua` | The checkbox for the cairns of the Cairn Atlas mod |
| `Scripts/fog.lua`, `Scripts/png.lua` | Reads what you have explored and draws the fog of war as an image |
| `Scripts/identity.lua` | Player and tame names and colours |
| `viewer/` | Optional browser viewer |
| `tests/menu_test.lua` | Checks the menu against a small stand-in for the game: `pip install lupa`, then `python tests/run_menu.py` |
| `docs/` | Interactive simulation of the minimap, see [docs/README.md](docs/README.md) |
| `.github/` | Publishes a release with the mod's zip, started by hand from the Actions tab |

Tested with Icarus 3.1.1 and UE4SS v4.0.0. The menu and its options were tested in single player.

## How does this mod control performance impact and lag?

Icarus can lag on its own, so this mod is built to stay out of the way:

- **Client-side only.** It runs on your PC and sends nothing to the server or other players. It can't add server lag or network traffic, and a dedicated server needs nothing installed.
- **No full-object scans during play.** Scanning every object in the game is what usually causes hitches in UE4SS mods. This mod does one scan per map load to find existing buildings and tames. After that the game tells it when new ones appear, and it looks them up by name.
- **Building outlines are cached.** They are only recalculated when floors, ramps or stairs are placed or removed (after building pauses for 2 seconds) or when you move 200 m. Never per frame.
- **Infrastructure is read every 2 seconds.** Positions and on/off states of nearby machines are re-read on that timer, not per frame. Machines of the same kind that would overlap share one icon, and an icon fades when everything it stands for is stopped.
- **The fog is drawn in small steps.** Reading and drawing it takes a few milliseconds at a time, ten times a second. The image is redrawn only when you have explored something new, and at most every 5 seconds.
- **Light per-frame work.** Each frame it reads your position and moves a few widgets. The map uses the game's own textures, which are already loaded, so the only image read from disk is the fog, when it has changed.
- **The menu costs almost nothing while it is closed.** Each frame it only looks whether you pressed the key or chose something. Its pictures are loaded when you first open it in a world.
- **Read-only.** It never changes game state or save data.
- **Optional extras can be turned off.** Turn the minimap, the building outlines, the infrastructure icons or the compass distances off in the settings window. If you don't use the browser viewer, set `viewerFile=false` in `IcarusVanillaPlus_Minimap_settings.txt` to stop the small file it writes 5 times a second.

## License

Apache License 2.0, see [LICENSE](LICENSE).
