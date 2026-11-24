# Architecture

## Runtime ownership

```mermaid
flowchart LR
  UI[Audience UI + hidden owner panel] -->|typed commands| Mock[Local mock event source]
  Mock -->|bounded queue| Sim[ClubSimulation]
  Sim --> State[ClubWorldState]
  Sim -->|typed outcomes + trace| State
  State --> Renderer[WorldRenderer]
  Renderer --> Room[Modular room art]
  Renderer --> Actors[CharacterRig scenes + shared AnimationLibrary]
```

`ClubSimulation` is the sole gameplay writer. It owns the fixed-step update,
command admission, activity lifecycle, capacity reservations, navigation,
decisions, and event records. `ClubWorldState` is the authoritative snapshot.
Renderers read that snapshot and cannot decide that an action started or ended.
The mock source only constructs typed commands; it does not mutate actors.

Each actor has a stable ID, personality, energy, location, current activity,
lifecycle state, slot reservation, cooldowns, and optional viewer identity.
Activities are loaded from JSON definitions. Decisions are staggered, bounded,
seeded, and include observable score reasons. Commands are processed with a
per-step budget and a capped queue.

## Boundaries

- `game/simulation`: world state, actor model, decisions, navigation, command
  processing, activity lifecycle, and event outcomes.
- `game/characters` and `game/presentation`: read-only presentation, editable
  appearance scenes, production rigs, and a shared external AnimationLibrary.
- `game/world`: separate floor and furnishing modules; gameplay spots are
  declared in content data, not baked into a room bitmap.
- `integrations/mock`: the only event-source adapter in this mission.
- `tests`: native headless assertions, separate from runtime gameplay.

The production gameplay scene never writes screenshots, traces, or runtime
reports. The explicitly invoked native QA scenario creates a unique directory
under `evidence/runs/` and owns its captures and logs. This prevents ordinary
play from rewriting fixed project evidence paths.

## Pinned toolchain

- Godot Engine 4.7.2 Stable Standard, Windows x86_64.
- Editor: `F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe`
- Console: `F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe`
- Project renderer: `gl_compatibility`.

The downloaded archive was 86,013,866 bytes. Its SHA-256
`731980f9608d61333e5baf54a2ef17210acc7a538446c0cb9969f002aca1e953` matched
the official release asset digest, and its SHA-512
`83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993`
matched the official `SHA512-SUMS.txt` entry. Both executables have a valid
Authenticode signature from Prehensile Tales B.V. (Certum Code Signing 2021 CA,
thumbprint `AD7729D8BED913352F2F21347D3DF5376F17E109`). The engine reports
`4.7.2.stable.official.ed1daf0bf`. No PATH change or extra dependency was made.

FFmpeg 9.0.2 is available at the path documented in `README.md`; its
`gdigrab` desktop-capture device is present.
