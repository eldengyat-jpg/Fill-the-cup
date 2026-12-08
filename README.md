# Pour or Lose! [1v1]

Roblox 1v1 pouring game. Rojo project (`default.project.json`), tools via Rokit (`rokit.toml`).

- `src/` scripts (source of truth for code)
- `assets/models/` Blender kit (FBX/GLB, previews, README with sizes and pivots)
- `assets/ui`, `assets/marketing` art
- `docs/` plan, style guide, references, core-loop plan, prompts
- `tests/` Lune tests: `lune run tests/run.luau`

Not in this repo: the Studio place itself. `ReplicatedStorage.PoLModels` (imported kit) and the baked `workspace.PourWorld` live only in the place file. Re-import from `assets/models/` if needed; WorldBuilder rebuilds the world. After a re-import, set FenceSegment RenderFidelity = Performance and CollisionFidelity = Box on FenceSegment, PalmTree and Hedge (done in the place 2026-12-08).

Owner rules: never publish publicly; developer products stay disabled until real IDs are set; jumpscare stays off.
