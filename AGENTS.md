# No Chill Club V2

This repository is the independent V2 prototype. V1 is preserved reference
material at `F:\Projects\tiktoklivepohpohx`; do not import its code or edit it.

- Keep `ClubSimulation` as the only gameplay mutation boundary.
- Renderers and UI read simulation state and submit typed commands; they do not
  complete activities or assign actor ownership.
- Keep mock provider code under `integrations/mock`. Do not add a real provider.
- Use the pinned Godot path in `README.md`; do not change PATH or engine version
  without a separate owner decision.
- Run the native headless checks with the command in `README.md` after gameplay
  changes. Preserve unrelated owner work. The default is never to stage or
  commit files unless an active owner-submitted mission grants a specific Git
  scope.
- Treat temporary art as prototype art, not an accepted final style.

The active mission and current acceptance boundary are tracked in
`CHECKPOINT.md`.

## NCC-V2-003 mission-scoped Git authorization record

The owner submitted NCC-V2-003 with explicit authorization to create
`codex/ncc-v2-003-character-animation`, selectively stage reviewed V2 files,
commit them, and push that branch. This exception excludes `main`, force pushes,
PRs, merges, deployments, and all V1 files. It applies only while NCC-V2-003 is
active and expires when its acceptance gate is closed. It grants no standing
Git authority for any later mission.
