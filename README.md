# Pumpkin Patch Mod Menu v1.0 — Overhaul Mod for Pumpkin Simulator

**Pumpkin Patch** is the first complete gameplay overhaul and on-screen mod menu for **Pumpkin Simulator** (PC / Steam). It adds full pumpkin rolling movement, jumping, low-gravity mode, custom time speed multipliers, pumpkin cloning, a camera follow toggle, and a clean in-game HUD menu—with **UE4SS** pre-bundled so no separate mod loader install is required.

---

## Features
* **Playable Pumpkin Movement (`W A S D` + `Space`):** Roll your pumpkin across the forest terrain and jump over obstacles.
* **Custom Time Speed (`F1` / `F9`):** Speed up or slow down the passive point counter from `1x` all the way to `1,000,000x`.
* **Custom Roll Speed (`F4` / `F7`):** Adjust your pumpkin's movement speed from `12` up to `1600`.
* **Low Gravity Mode (`F8`):** Toggle moon-style low gravity for massive jumps.
* **Pumpkin Spawner (`F5`):** Spawn physics-enabled clones of your pumpkin into the world.
* **Camera Follow Toggle (`F2`):** Switch between follow-cam and free look.
* **On-Screen Mod Menu (`F6`):** Clean HUD menu for toggling settings live in-game.

---

## Installation (1-Step Drag & Drop)
1. Download **`PumpkinPatch_v1.0.zip`** from the **[Releases](../../releases)** page on the right.
2. Open **Steam** -> Right-click **Pumpkin Simulator** -> **Manage** -> **Browse local files**.
3. Open **`PumpkinSimulator`** -> **`Binaries`** -> **`Win64`** (the full path should end in `PumpkinSimulator\Binaries\Win64\`).
4. Extract the contents of `PumpkinPatch_v1.0.zip` directly into that `Win64` folder so `dwmapi.dll` and the `ue4ss` folder sit right next to the game's `.exe` (click **Yes** to merge folders if asked).
5. Launch the game through Steam and load a save!

---

## Controls

| Key | Action |
| :--- | :--- |
| **`F6`** | Show or hide the on-screen menu |
| **`W` / `A` / `S` / `D`** | Move and roll in that direction |
| **`Space` / `F3`** | Jump |
| **`F8`** | Toggle low gravity |
| **`F1` / `F9`** | Time speed up / down (`1x` to `1,000,000x`) |
| **`F4` / `F7`** | Roll speed up / down (`12` to `1600`) |
| **`F5`** | Spawn a physics clone of your pumpkin |
| **`F2`** | Toggle camera follow |

---

## Important Notes & Troubleshooting
* **Single-player only:** Multiplayer is not supported in v1.0.
* **Reset time speed before changing levels:** Set time speed back to `1x` (`F1`/`F9`) before loading a different level to avoid engine crashes.
* **Verify install:** Open `PumpkinSimulator\Binaries\Win64\ue4ss\UE4SS.log` in Notepad—you should see `[PumpkinPatch] Ready` near the bottom.
* **Uninstall:** Delete `dwmapi.dll` and the `ue4ss` folder from `Win64`.

---

## Credits & License
* **Created by:** Fishstick101
* **License:** Creative Commons Attribution-NonCommercial 4.0 International (**CC BY-NC 4.0**) — free to share and adapt with credit, provided all distributions remain completely free (see `LICENSE`).
* **RE-UE4SS:** Unreal Engine 4/5 Scripting System by the [UE4SS-RE Team](https://github.com) (MIT License — see `LICENSE` in the zip).
