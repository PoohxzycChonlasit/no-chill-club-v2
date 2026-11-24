# CHECKPOINT — NCC-V2-001

## Mission state

Phase 1 preflight passed. Phases 2–9 produced a runnable V2 living-world
vertical slice and passed the bounded technical acceptance checks. Stop at
the Phase 10 acceptance boundary. Owner visual acceptance is pending; real
TikTok LIVE and 100-actor performance remain unassessed.

## Tool receipt

- Godot 4.7.2 Stable Standard, Windows x86_64 portable, official build
  `ed1daf0bf` (`4.7.2.stable.official.ed1daf0bf`).
- Editor: `F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe`
- Console: `F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe`
- Release ZIP: 86,013,866 bytes. SHA-256
  `731980f9608d61333e5baf54a2ef17210acc7a538446c0cb9969f002aca1e953`
  matched the official release asset digest. SHA-512
  `83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993`
  matched the official `SHA512-SUMS.txt` entry.
- Both executables have valid Authenticode signatures from Prehensile Tales
  B.V. (Certum Code Signing 2021 CA; thumbprint
  `AD7729D8BED913352F2F21347D3DF5376F17E109`).
- `--version` returned `4.7.2.stable.official.ed1daf0bf`. No PATH change.
- Windows 11 Pro x64, Intel i7-8700, 32 GB RAM, NVIDIA RTX 5060; runtime log
  reported OpenGL 3.3.0, driver 617.14, Compatibility renderer.
- Existing FFmpeg 9.0.2 is at
  `C:\Users\POOHXYZ\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.0.2-full_build\bin\ffmpeg.exe`;
  its `gdigrab` device was verified. No other software, packages, plugins,
  templates, or toolchains were installed.

## Acceptance ledger

| Gate | Verdict | Evidence |
| --- | --- | --- |
| Engine feasibility | PASS | Version/CLI, clean editor import, headless project run, Compatibility renderer and native window run all succeeded. |
| Autonomous social behavior | PASS | Seed `47472`: Aya chooses dance; Juno detects Aya at 73 px and starts cheering. Native assertions verify natural completion, overlapping NPC activity, and deterministic repeat. |
| Reusable animation | PASS | Native assertions verify idle, walk, four distinct dances and cheer on both appearances; each dance has separate limb and torso tracks, and limb rotation changes at runtime. |
| Mock viewer interaction | PASS | Native scenario check reports accepted JOIN and GIFT, completed Gift, NPC reaction, host recovery, and no errors or ownership invariant failures. Mock dance, stable identity, target validation and reset are covered by headless assertions. |
| Development workflow | PASS | Documented commands work; 83 native assertions passed across 9 test groups; actual screenshots, traces, logs, runtime summary and motion capture are saved below. |
| Owner visual acceptance | PENDING | Prototype visuals are available for owner review; temporary vector art is not final art direction. |
| Real TikTok LIVE | NOT ASSESSED | No provider connection was made. |
| 100-actor performance | NOT ASSESSED | Runtime contained 6 NPCs and 1 mock viewer only. |

## Verification run

Executed on 2026-11-24 with the pinned console executable:

```powershell
$godot = 'F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe'
$project = 'F:\Projects\no-chill-club-v2'
& $godot --version
& $godot --headless --path $project --editor --quit
& $godot --headless --path $project --script 'res://tests/run_headless.gd'
& $godot --headless --path $project --rendering-method gl_compatibility --rendering-driver opengl3 --quit-after 180
& 'F:\Tools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe' --path 'F:\Projects\no-chill-club-v2' --rendering-method gl_compatibility --rendering-driver opengl3 --script 'res://tests/run_native_scenario.gd'
```

Results: version matched the pin; editor import/parser completed without
errors; native checks printed `PASS: 83 native assertions across 9 bounded
test groups.`; the Compatibility renderer loaded and ran the local project.
The visible native scenario also printed `PASS: native autonomous -> JOIN ->
GIFT -> NPC reaction -> recovery.` Godot stderr for that run is empty.

## Runtime evidence and limits

- [Autonomous portrait capture](evidence/01-autonomous-social-sequence-540x960.png)
- [Mock Gift reaction capture](evidence/02-mock-gift-reaction-540x960.png)
- [Final room capture](evidence/99-final-540x960.png)
- [Native motion capture](evidence/ncc-v2-native-runtime-02.mp4): H.264,
  540 × 960, 15 fps, 330 frames, 22.0 seconds. FFmpeg captured the app-sized
  desktop region; no full-desktop recording was saved.
- [Autonomous decision trace](evidence/autonomous-sequence-trace.json),
  [mock interaction trace](evidence/mock-gift-trace.json),
  [native scenario result](evidence/native-scenario-check.json),
  [runtime summary](evidence/runtime-summary.json), and
  [decision log](evidence/decision-trace.txt).
- [Godot stdout](evidence/native-godot-stdout.txt), empty
  [Godot stderr](evidence/native-godot-stderr.txt), and
  [FFmpeg capture log](evidence/native-ffmpeg-stderr.txt).

The short native runtime summary reports 1,169 frames over 10.3 simulated
seconds, mean/min/max FPS of 56.86/1/60, fixed-step simulation work of
0.049 ms mean and 0.995 ms maximum, 38,061,786 bytes of Godot static memory,
zero dropped simulation seconds, and no invariant errors. The minimum FPS
includes startup; these measurements are a single short run and do not prove
smoothness or capacity beyond this seven-actor scene. No process working-set
measurement was captured.

## Deliverable inventory

- Root: `AGENTS.md`, `CHECKPOINT.md`, `README.md`, `project.godot`.
- Product/data docs: `docs/PRODUCT-CONTRACT.md`, `docs/ARCHITECTURE.md`, and
  JSON definitions in `content/` for activities, personalities and roster.
- Runtime: `game/main/`, `game/simulation/`, `game/characters/`,
  `game/presentation/`, and modular room assets in `game/world/`.
- Local-only mock event source: `integrations/mock/mock_event_source.gd`.
- Native checks: `tests/run_headless.gd` and `tests/run_native_scenario.gd`.
- Captured evidence: files listed in the previous section.

## Scope and next mission

V1 remains at recovery commit
`2fa2b29e5fdf6fcb7c1f17e3482d7f035f7f01bd`; its tracked files are clean and
were not modified. The V2 folder has no Git metadata. No stage, commit, push,
PR, merge, deployment, real provider access, or live event occurred.

**One recommended next mission:** owner review of the supplied portrait
captures, followed only by a bounded visual revision request if needed.
