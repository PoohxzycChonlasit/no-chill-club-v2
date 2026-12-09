# No Chill Club V2

> **📍 Godot · Local interactive prototype**

A portrait nightclub simulation where six NPCs pick activities in a shared modular room. A local mock viewer can join, dance, or gift a host performance, while the audience view stays separate from the owner controls.

[Workflow](#workflow) · [What to know](#what-to-know) · [Start here](#start-here) · [Document index](#document-index)

---

## Workflow

Documented flow; scope and evidence limits are listed below.

```mermaid
flowchart TD
    A["Autonomous NPC pre-roll"]
    B["Local viewer joins"]
    C["Mock dance or gift event"]
    D["Avatar or host responds"]
    E["Optional local run trace"]
    A --> B --> C --> D --> E
```

**In order:** Autonomous NPC pre-roll → Local viewer joins → Mock dance or gift event → Avatar or host responds → Optional local run trace.

## What to know

- **Audience view:** The portrait room uses a 360 × 640 coordinate space and opens at 540 × 960 in the documented configuration.
- **Owner controls:** F1 toggles the owner panel; J joins, D dances, G sends a mock gift, and R resets while the panel is open. Esc saves the trace and exits.
- **Verification:** The checkpoint records bounded native and headless checks with the Compatibility renderer.
- **Still open:** Owner visual acceptance is pending. Real TikTok LIVE integration and 100-actor performance have not been assessed.

## Start here

Open project.godot in the Godot version recorded in CHECKPOINT.md. Run the room and try JOIN → DANCE → GIFT from the F1 panel. Compare the resulting trace to the included local scenario before drawing conclusions about a real stream.

## Document index

| Open | File |
| --- | --- |
| Godot project entry point | [`project.godot`](project.godot) |
| Product contract | [`docs/PRODUCT-CONTRACT.md`](docs/PRODUCT-CONTRACT.md) |
| Architecture | [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) |
| Acceptance and environment receipt | [`CHECKPOINT.md`](CHECKPOINT.md) |
| Headless checks | [`tests/run_headless.gd`](tests/run_headless.gd) |
| Native scenario | [`tests/run_native_scenario.gd`](tests/run_native_scenario.gd) |
| Previous README (immutable reference) | [View at `006d0cb`](https://github.com/PoohxzycChonlasit/no-chill-club-v2/blob/006d0cb155f65ce671074de00971633565320c19/README.md) |
