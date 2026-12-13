# Paranormal Investigation — Godot 4 Client Foundation

Foundational Godot 4.3 (Mobile renderer) 3D client for an original cooperative paranormal investigation game targeting Android.

## Architecture Overview

The client separates simulation, input, equipment, interaction, audio, UI, graphics scaling, and game state into decoupled modules communicating via signals and autoloads:

- **Autoload Singletons (`scripts/autoload/`)**
  - `GameStateManager`: Tracks `BOOT`, `PLAYING`, `PAUSED`, `INSPECTING`, `GAME_OVER` states, room location, collected evidence, and includes `SessionMode.CLIENT_NETWORKED` hooks reserved for future authoritative server integration.
  - `GraphicsSettings`: Applies `LOW`, `MEDIUM`, and `HIGH` Android quality presets, bilinear 3D render scaling (`0.5`–`1.0`), directional shadow atlas sizing, MSAA, and environment post-processing toggles.
  - `AudioManager`: Configures `Master`, `Ambient`, and `SFX` audio buses and synthesizes procedural `AudioStreamWAV` assets at startup (ambient room drone, footsteps, flashlight click, switch snap, door creak, evidence pickup chime, locked door rattle).
  - `DebugManager`: Manages runtime diagnostics overlay (`F3` or touch `DEBUG` button), `Fullbright`, and `Noclip` toggles.
- **Input & Player (`scripts/input/`, `scripts/player/`)**
  - `InputProvider`: Unifies keyboard/mouse and mobile touch input into clean intents (`get_move_vector()`, `consume_look_delta()`, `is_sprinting()`, action signals).
  - `PlayerController`: `CharacterBody3D` movement with separated `apply_movement()` step (ready for future server reconciliation), crouch collision resizing, and distance-based footstep cadence.
  - `CameraController`: Yaw/pitch clamping, smooth crouch eye-height interpolation, and walking head-bob.
- **Equipment & Interaction (`scripts/equipment/`, `scripts/interaction/`, `scripts/interactables/`)**
  - `EquipmentItem` & `EquipmentManager`: Slot-based handheld gear architecture.
  - `FlashlightEquipment`: `SpotLight3D` beam + emissive lens + shadow preset reaction.
  - `Interactable` & `InteractionRaycast`: Layer-3 raycast detection (`2.6m` range, wall-occluded via Layer 1+3 mask) with concrete implementations for hinged doors (`DoorInteractable`), room light switches (`LightSwitchInteractable`), and clue pickups (`EvidenceInteractable`).
- **Environment (`scenes/environment/test_house.tscn`)**
  - Four connected rooms (`Entry Foyer`, `Living Room`, `Hallway Corridor`, `Basement Study`) with `RoomZone` `Area3D` triggers, ceiling lights, hinged doors, furniture collision, and three evidence items.
- **UI & Touch Controls (`scenes/ui/`, `scripts/ui/`)**
  - `VirtualJoystick` + `TouchControlsController`: Multi-touch tracked left analog stick, right-side drag look pad (button-excluded), and thumb action buttons (`Interact`, `Flashlight`, `Sprint`, `Crouch`, `Pause`, `Debug`).
  - `HUDController`: Reticle, dynamic interaction prompt, location/evidence/flashlight indicators, and evidence note inspection modal.
  - `PauseMenuController`: Resume, quality preset selector, render scale slider, touch sensitivity, invert Y, desktop touch UI toggle, and per-bus audio sliders.
  - `DebugOverlayController`: Live FPS, frame time, draw calls, rendered objects, player position/speed, room/target state, and quick dev toggles.

## Setup & Running in Godot 4

1. Install **Godot Engine 4.3+** (Standard edition, GDScript).
2. Open Godot Project Manager -> **Import** -> select `godot_client/project.godot`.
3. Press **F5** (Play Main Scene `res://scenes/main/main.tscn`).
   - **Desktop Controls**: `WASD` move, `Mouse` look (click/resume captures mouse), `Shift` sprint, `C` crouch, `E` interact, `F` toggle flashlight, `Esc` pause, `F3` debug overlay.
   - **Testing Touch UI on Desktop**: Touch controls remain visible by default (`Show Touch UI on PC` in Pause Menu) so you can drag the virtual joystick with the mouse when paused/visible or disable it for mouse-captured testing.

## Android Export Instructions

1. In Godot 4.3, install **Export Templates** (`Editor -> Manage Export Templates`).
2. Install **Android SDK** (API 34, Build-Tools 34.x, NDK r23c+ if using custom builds) and **OpenJDK 17**, then configure their paths in `Editor -> Editor Settings -> Export -> Android`.
3. Generate or configure a debug keystore in Godot's Android settings (`debug.keystore`).
4. Open `Project -> Export...` -> select the preconfigured **Android** preset (`export_presets.cfg`, `arm64-v8a`, min SDK 24, target SDK 34, landscape immersive mode).
5. Click **Export Project...** to produce `builds/android/paranormal-investigation-debug.apk` or use **One-Click Deploy** over USB (`adb`).

## Testing Checklist

1. **Movement & Collision**: Walk, sprint (`Shift` / `SPRINT`), and crouch (`C` / `CROUCH`) across all four rooms; verify solid walls and closed doors block movement and crouch lowers camera height cleanly.
2. **Touch Multi-Touch (Android)**: Simultaneously hold/drag the left `VirtualJoystick` while dragging the right screen half to rotate camera; verify button presses (`LIGHT`, `INTERACT`, `PAUSE`) do not jump camera angle.
3. **Flashlight & Room Lights**: Toggle flashlight (`F` / `LIGHT`) and toggle each wall light switch; verify shadows/brightness update and click SFX play.
4. **Interaction & Evidence**: Inspect the locked front door, open/close all 3 interior doors, and collect all 3 evidence items (`Evidence: 3 / 3`) while observing the inspection modal.
5. **Room Zones & Audio**: Cross between `Entry Foyer`, `Living Room`, `Hallway Corridor`, and `Basement Study`; confirm HUD `Location:` label and ambient drone pitch/volume profile shift.
6. **Scalability & Debug**: Open Pause Menu -> test `Low`, `Medium`, `High` presets and `3D Render Scale` (`50%`–`100%`); toggle Debug Overlay (`F3` / `DEBUG`) and test `Fullbright`, `Noclip`, and `Reset Spawn`.

## Remaining Limitations

- **No Godot Engine Binary / GitHub Repo in Sandbox**: This workspace container does not have Godot 4 installed or a `.git` remote attached, so `.tscn` scenes and `.gd` scripts were authored statically and could not be executed/exported inside Godot or pushed to a dedicated git branch automatically.
- **Placeholder CSG Geometry**: Test house walls, furniture, and items use `CSGBox3D` / primitive meshes rather than authored PBR `.glb` models and baked lightmaps.
- **Procedural Audio Only**: Audio uses synthesized `AudioStreamWAV` buffers (`AudioManager`) instead of recorded spatial `AudioStreamPlayer3D` footsteps, creaks, and voice/paranormal cues.
- **Single-Player Only**: Multiplayer networking (`ENetMultiplayerPeer` / `WebSocketMultiplayerPeer` + authoritative server state replication) is intentionally deferred; only architectural separation hooks (`SessionMode`, `apply_movement`) are in place.
- **No Persistent Save Storage**: Settings and collected evidence reset on scene restart rather than saving to `user://settings.cfg`.
