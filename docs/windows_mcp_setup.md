# Windows-MCP setup (desktop/GUI control)

[Windows-MCP](https://github.com/CursorTouch/Windows-MCP) ([PyPI](https://pypi.org/project/windows-mcp/))
is an MCP server that lets an agent see and drive the Windows desktop (screenshots,
clicks, typing, window control). Useful here for **visually** comparing the Plant
Simulation models side by side and nudging layout/dialog settings the COM API doesn't
expose well.

## What was installed

- `uv`/`uvx` (via `py -m pip install uv`) — the runner Windows-MCP needs.
- Registered in Claude Code **user** config (`~/.claude.json`):
  ```
  claude mcp add windows-mcp -s user -- <…>\Scripts\uvx.exe windows-mcp serve
  ```
- Verified: `claude mcp list` → `windows-mcp: ✔ Connected`.

## IMPORTANT: restart required

MCP tools are loaded at **session start**. Windows-MCP's tools (`mcp__windows-mcp__*`)
are **not callable in the session where it was installed** — **restart Claude Code**
(or reconnect via `/mcp`) to expose them. Verify with `/mcp` after restart.

## Using it for the model comparison (after restart)

1. Launch Plant Simulation (it's installed; the same one COM drives).
2. Open `models\Small Parts Production.psfm` and `models\NewAssembly.psfm`.
3. Ask the agent to screenshot each frame and compare the layouts / station dialogs,
   then adjust `NewAssembly` YAML and re-validate over COM
   (`plant-sim-skill/python/psim.py`).

> For *quantitative* comparison (throughput, utilization, parameters) the COM/Python
> harness is more precise than screen-reading — see `docs/assembly_comparison.md` and
> `scripts/compare_models.py`. Use Windows-MCP for the visual/layout aspects COM can't
> show (drawn conveyor curves, dialog appearance, 3D).
