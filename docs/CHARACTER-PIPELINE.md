# Character animation and art pipeline

## Production choice

The prototype uses editable Godot `Polygon2D` scenes for character art and one
external `AnimationLibrary` resource for shared motion. This keeps source
shapes, silhouettes, directional views, animation curves, and rig structure
inside the project, with no required art package or runtime plugin. The native
scene format is easy to diff and works with the pinned Godot 4.7.2 toolchain.

The character assets are original placeholder designs. They use broad visual
principles from compact, readable isometric character games and neon club
lighting. They do not reuse game sprites, proprietary models, code, or
animation. The motion clips below are original prototype choreography.

## Reference notes

- [The Sims 3 (mobile)](https://sims.fandom.com/wiki/The_Sims_3_(mobile)) was
  used as a high-level reference for isometric presentation and appearance
  customization. The page text was accessible; its gallery images were not.
  The practical design takeaways are readable silhouettes at small size,
  strong palette separation, and enough customization to distinguish people.
- The owner supplied three TikTok movement references:
  [reference 1](https://www.tiktok.com/@saitcore/video/7708499539325488415),
  [reference 2](https://www.tiktok.com/@saitcore/video/7708299101426715934), and
  [reference 3](https://www.tiktok.com/@saitcore/video/7707323196101479711).
  The pages were inaccessible during this pass, so no specific choreography is
  attributed to or claimed from those videos. No current virality claim was
  checked or made.

## Asset register

| Appearance key | Source resource | Character design | Directional groups |
| --- | --- | --- | --- |
| `look_satin` | `game/characters/appearances/look_satin.tres` → `look_satin_art.tscn` | Adult, compact build, halo curls, raspberry cropped jacket, mint lapels, wide trousers, hoop earrings, mint high-tops | Front, side, back |
| `look_cobalt` | `game/characters/appearances/look_cobalt.tres` → `look_cobalt_art.tscn` | Adult, taller narrow build, swept undercut, glasses, teal longline vest and harness, tapered trousers, boots | Front, side, back |

The silhouettes, proportions, clothes, face details, and accessories differ. The
side profile has its own authored shapes; left-facing uses the same side view
mirrored around the character origin. No character is a recolor of the other.

## Rig contract

`game/characters/character_rig.tscn` is the production rig used by both the
world renderer and preview. Its root origin is the shared foot anchor at floor
level. Each appearance scene must provide these direct child nodes under its
root `Art` node:

- `LegL`, `LegR`, `Torso`, `ArmL`, `ArmR`, and `Head` as transformable `Node2D`
  pivots.
- `Front`, `Side`, and `Back` groups beneath each pivot, with exactly one group
  visible for a selected facing.
- Foot geometry aligned to the shared `(0, 0)` world anchor so switching looks
  does not shift the actor across the floor. Current pivots are legs near
  `(±4.5, -21)`, shoulders near `(±9–10, -46)`, torso at `(0, -38)`, and head
  attachment at `(0, -62)`. Appearance-specific scale varies around these
  shared points; silhouettes stay within the same room-readability envelope.

`CharacterView` selects front/right/back/left from movement direction and
assigns foreground/background `z_index` values per view. Left mirrors the side
profile. `FootOrigin`, `AnchorGuide`, and `LayerOrderDebug` are development
helpers in the shared rig; the ordinary room hides them.

## Shared motion library

`game/characters/animations/club_motions.tres` contains `RESET`, `idle`,
`walk`, `dance_side_step`, `dance_shoulder_pop`, `dance_arm_wave`,
`dance_micro_turn`, and `cheer`. The names already used by simulation and
activity data remain unchanged. Each character has an `AnimationPlayer` that
references the same library resource while keeping independent playback state.
Tracks target the six named pivots, so a clip works across both appearances.
Transitions apply `RESET` before the next clip to clear old limb poses.

The dances each have a distinct read: lateral step with counter-swing, compact
shoulder accents, an overhead traveling arm wave with leg balance, and a small
torso turn with alternating feet. Cheer lifts both arms into a separate
celebratory pose. Clips are built to read in the 360 × 640 portrait
viewport with simple pivot motion and no external animation runtime.

## Preview and authoring workflow

Open `game/characters/preview/character_preview.tscn` in Godot and run the
current scene (F6). The preview loads the production rig and supports:

1. Both appearances or either individual appearance.
2. Every supported production animation key.
3. Front, right, back, and left facing.
4. Playback speed from 0.5× to 1.6×.
5. Foot-anchor and layer-order guides.

To add an appearance, create an editable art scene that follows the rig
contract, create a `CharacterAppearance` resource that points to it, register
the resource in `CharacterView`, and compare both silhouettes and all facings
in the preview. Keep the floor anchor fixed.

To add a motion, add a key to `club_motions.tres`, animate pivots present in
both appearances, define a neutral `RESET` pose for every affected property,
and preserve simulation-facing keys unless the product contract is separately
revised. Review the clip on both looks, in all applicable facings, at normal
speed and at portrait scale.

To add a supported facing, add a direction group to each of the six pivots in
the appearance scenes and align it to the same foot origin. Extend the
facing-to-art mapping and layer-order map in `CharacterView`, then add the view
to the preview and directional regression sample. If mirroring, inspect
asymmetric hair, face marks, and clothing fasteners. Do not label a facing
supported until both appearances render it and the test verifies every
required part group.

The visual QA runner owns all captures. Every run creates a unique directory
under `evidence/runs/`; the production gameplay scene performs no screenshot,
trace, or report writes. The runner records a side-by-side appearance sheet,
direction samples, anchor/layer previews, autonomous and mock-interaction
portraits, and motion frames for FFmpeg compaction.

## Verification commands

Run the full native assertions:

```powershell
$godot = 'F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path 'F:\Projects\no-chill-club-v2' --script 'res://tests/run_headless.gd'
```

Run the visible scenario and preview captures:

```powershell
& 'F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe' --path 'F:\Projects\no-chill-club-v2' --rendering-method gl_compatibility --rendering-driver opengl3 --script 'res://tests/run_native_scenario.gd'
```

The native scenario checks autonomous activity before viewer input, performs a
reset and mock JOIN/GIFT sequence, records reaction and recovery, samples
runtime/memory information, and verifies that existing root evidence hashes
remain unchanged. FFmpeg encodes the temporary preview frame sequence into a
compact motion video in the same unique run directory.
