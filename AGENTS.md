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
  changes. Preserve unrelated owner work and never stage or commit files.
- Treat temporary art as prototype art, not an accepted final style.

The current mission stops at the acceptance gate documented in `CHECKPOINT.md`.
