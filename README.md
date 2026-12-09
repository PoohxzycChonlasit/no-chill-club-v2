# No Chill Club V2

A small portrait nightclub simulation prototype. Six autonomous NPCs make
contextual activity choices in one modular room. A local mock viewer can join,
send a dance command, and gift a host performance. There is no TikTok connection.

**Status:** The local Godot prototype passed bounded technical checks recorded in [CHECKPOINT.md](CHECKPOINT.md). Owner visual acceptance is pending; real TikTok LIVE and 100-actor performance have not been assessed.

## Run

Pinned engine: Godot 4.7.2 Stable Standard, Windows x86_64.

```powershell
& 'F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe' --path 'F:\Projects\no-chill-club-v2'
```

The project uses Godot's Compatibility renderer. Its room is laid out in a
360 × 640 portrait coordinate space and opens in a 540 × 960 window. In-game
viewport captures are saved at 540 × 960.

## Owner controls

The audience view is clean by default. Press **F1** to reveal the separate local
owner panel:

- **JOIN** admits stable mock viewer `viewer:local-001` and creates its avatar.
- **DANCE** sends the selected dance command to that viewer's avatar.
- **GIFT** sends one mock gift to host `host_nia`.
- **RESET** clears actors, queued events, viewer mappings, and event history.

The same controls are available as keyboard shortcuts while the panel is open:
`J`, `D`, `G`, and `R`. Press **F1** again to return to the audience view.
Press **Esc** to save a run trace and close.

## Verify

```powershell
$godot = 'F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path 'F:\Projects\no-chill-club-v2' --editor --quit
& $godot --headless --path 'F:\Projects\no-chill-club-v2' --script 'res://tests/run_headless.gd'
```

The bounded native evidence run (Compatibility renderer, autonomous pre-roll,
then the local mock JOIN → GIFT sequence) is:

```powershell
& 'F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe' --path 'F:\Projects\no-chill-club-v2' --rendering-method gl_compatibility --rendering-driver opengl3 --script 'res://tests/run_native_scenario.gd'
```

Native runtime screenshots, trace, and timing summary are written to
`evidence/` by the running project. The local capture utility is FFmpeg 9.0.2
at `C:\Users\POOHXYZ\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.0.2-full_build\bin\ffmpeg.exe`.

See [the product contract](docs/PRODUCT-CONTRACT.md),
[the architecture](docs/ARCHITECTURE.md), and [the current checkpoint](CHECKPOINT.md).
