# Progress

- Phase: 3, build
- Last finished: research gate. The orchestrator read every document and reran the main spikes: 530 of 530 frames on time with the sampler and `nettop` running, all three permissions false, one opening from a hold, none from a tap or typing
- Task 1, skeleton: done. A fresh clone builds with `scripts/build.sh`, the bundle opens, logs all three grants as false and exits 0
- Next: task 2 in [HANDOVER.md](HANDOVER.md)
- Open problems: the hold key has only been tested with posted events, never a physical press

## Added by the human after launch

Phase 4, only after the final review passes: make a promo video with https://github.com/anomalyco/bloodshot. Film the real app, using synthetic windows and test processes so nothing personal appears. The video stays local or in the private repo, since the brief forbids public uploads.

README and logo: launch a separate agent at the same moment as the implementer. It owns `README.md` and `docs/brand/` only, and the implementer does not edit them. Follow the format of https://github.com/anomalyco/blood (centred logo with light and dark versions, one-line pitch, link row, status warning, then sections). Draw an original, blood-themed logo; do not copy or adapt Blood's mark. Claim only what works at the time of writing. After the build passes review, run the agent again to update the README with real screenshots, measured numbers and limits, and keep it current after later changes.

## Working folder

`ROOT=/Volumes/predator/t3-offload/scratch/2026-12-29-venogram-self-orchestrating-build-you-415eb3a6`

- `$ROOT/BRIEF.md`: the original brief, word for word
- `$ROOT/tools/blood`: pinned compiler, 0.0.26
- `$ROOT/tools/blood-src`: matching source, tag v0.0.26, commit 5e39bf1df33b6f948a10ad29dc8060682bf0233d
- `$ROOT/venogram`: this repo

## Threads

| Role | Thread | Task | Model and effort |
|---|---|---|---|
| Orchestrator | 6ab0c6a9-e5c7-408a-b778-14b2415eb3a6 | | claude-opus-5-6, high |
| Researcher | thread:delegated-task:command%3Amcp%3A957857c0-1663-4bd9-99cb-a3d82c3dec73%3Adelegate-task%3A0b2b29c2-d9dc-466b-8600-4ff0bb11f9b7 | node:delegated-task:command%3Amcp%3A957857c0-1663-4bd9-99cb-a3d82c3dec73%3Adelegate-task%3A0b2b29c2-d9dc-466b-8600-4ff0bb11f9b7 | claude-opus-5-6, xhigh (confirmed by launch result) |
| Data scout | thread:delegated-task:command%3Amcp%3A957857c0-1663-4bd9-99cb-a3d82c3dec73%3Adelegate-task%3A4ff9f226-9a2f-47f9-b2be-17a17a131e6b | node:delegated-task:command%3Amcp%3A957857c0-1663-4bd9-99cb-a3d82c3dec73%3Adelegate-task%3A4ff9f226-9a2f-47f9-b2be-17a17a131e6b | claude-opus-5-6, medium |
| Implementer | mcp:launch:654b3b7768dc5ea68feb0cee38471487b4704de65d963b1ec38e4ec375cf47ba | | claude-opus-5-6, high (confirmed by launch result) |
| README and logo | mcp:launch:46aab201b8fc70c9cd3e7deed7b63e1cd0f679d43013c9b5b10d9cf949e14305 | | claude-opus-5-6, medium. Worktree branch `docs/readme` |

## Test machine

Apple M6, 32 GB, macOS 27.0.1 (26A434), Xcode 27.3, one 1920x1080 display at 60 Hz, scale 1.0. No second display, so unplugging one cannot be tested physically.
