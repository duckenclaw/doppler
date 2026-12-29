---
type: index
category: meta
tags: [gdd/index]
aliases: [Working on this GDD, GDD guide]
updated: 2026-12-29
---

# Working on this GDD

## Open it
Open the **repo root** as an Obsidian vault (it already has `.obsidian/`). Start at [Home](home.md) (bookmarked). Code folders (`src/`, `addons/`, `art/`…) are excluded from search, graph and quick switcher.

The GDD is plain Markdown with standard `[text](path.md)` links, so it reads the same on GitHub. Keep it that way: Obsidian is set to write Markdown links with relative paths and to fix them when files move.

## Layout

| Path | What |
|---|---|
| `docs/GDD.md` | Hub: pitch, pillars, controls, scope; links everything |
| `docs/gdd/<category>/` | One page per character / enemy / obstacle / mechanic; `README.md` = category index (and folder note) |
| `docs/gdd/tech/` | How it's built in Godot |
| `docs/gdd/glossary.md`, `decisions.md` | Terms; decision log and open questions |
| `docs/gdd/_meta/` | This guide, [Home](home.md), `.base` views, `forms-map.canvas` |
| `docs/gdd/_templates/` | Page templates |
| `docs/gdd/_attachments/` | Images and sketches pasted into pages |

## Frontmatter schema

Every content page starts with YAML. Shared keys:

| Key | Type | Notes |
|---|---|---|
| `id` | text | kebab-case, same as the file name and the `.tres` id |
| `name` | text | Display name |
| `type` | text | `character`, `enemy`, `obstacle`, `mechanic`, `tech`, `reference`, `index` |
| `tags` | list | `gdd/<type>`; add free tags like `combo` if useful |
| `aliases` | list | Other names, so `[[Sanguine]]` search finds Froggy |
| `status` | text | `idea` → `prototype` → `polished` → `final` |
| `updated` | date | `YYYY-MM-DD`; bump when the numbers change |
| `data` / `script` / `code` | path | Repo-relative path of the matching `.tres` / `.gd` |

Per type, numbers are grouped: characters `movement:` + `moves:`, enemies `stats:` + `attack:` + `movement:` + `moves:`, both `disguise:`, mechanics `params:`. Keep names equal to the `FormData` / `EnemyData` property names where one exists (`max_fall`, `jump_velocity`, `poise`…) so [`tools/gdd_check.gd`](../../../tools/gdd_check.gd) can compare them. Exceptions it knows: `walk_speed` ↔ `move_speed`, `stats.max_health` ↔ `max_health`, `attack.damage` ↔ `attack_damage`, etc.

The **Bases** in `_meta/` read nested numbers with formulas (`note.movement.walk_speed`), so a number lives only in the page.

## Add a page
1. Create the file in the right folder, named `<id>.md`.
2. Templater inserts the folder's template automatically. To insert one by hand: command palette → **Templater: Open insert template modal**.
3. Fill in `id` and numbers; add a row to the category `README.md` table and, if it matters to the overview, to `docs/GDD.md`.
4. Run the drift check after changing numbers:
   ```bash
   godot --headless --path . --script tools/gdd_check.gd
   ```

## Theme
**Pixeloid** (`.obsidian/themes/Pixeloid/`): dark `#2e2e2e`, accent `#009b4c`. Needs the *Pixeloid Mono* font installed; it is not committed.

## Plugins

Core plugins in use: **Bases**, **Properties**, **Templates**, **Canvas**, **Bookmarks**, **Outline**, **Backlinks**, **Page preview**, **Graph**.

Community plugins (listed in `.obsidian/community-plugins.json`; code isn't committed). Install them once with:
```bash
tools/obsidian/install_plugins.sh
```
or through Settings → Community plugins → Browse. Then restart Obsidian and turn on community plugins.

| Plugin | Use here | Suggested settings |
|---|---|---|
| **Advanced Tables** | Tab/Enter to navigate and auto-format the many tables | defaults |
| **Linter** | Tidy YAML and tables on save | YAML: *Format tags in YAML* (array), *YAML timestamp* → modified key `updated`, format `YYYY-MM-DD`; *Insert YAML attributes* off |
| **Folder notes** | Clicking a folder opens its `README.md` | Folder note name `README`; hide folder note in explorer |
| **Iconize** | Icons on folders and pages by path | Rules are committed in `data.json`: Lucide icons in the accent colour |
| **Meta Bind** | Inline sliders for frontmatter numbers while tuning, e.g. `` `INPUT[slider(minValue(0), maxValue(1000)):movement.max_fall]` `` | defaults |
| **Excalidraw** | Level sketches, hitbox and combo diagrams in `_attachments/` | Folder `docs/gdd/_attachments` |
| **Kanban** | Optional prototype board | — |
| **Git** | Pull/commit from inside Obsidian | Auto-backup off (commit by hand); per-user settings aren't committed |

Mermaid diagrams (` ```mermaid `) and GDScript highlighting (` ```gdscript `) work without plugins.

## Godot ↔ Obsidian
- `docs/` has a `.gdignore`, so Godot never imports the GDD; the vault's `.obsidian/` is hidden from Godot because it starts with a dot.
- Link code from pages with repo-relative Markdown links, e.g. `[froggy.tres](../../../src/forms/froggy.tres)`. Obsidian opens non-Markdown files in the default app (Godot for `.tscn`/`.tres` if associated).
- Spine previews (`art/spine/<rig>/preview/*.gif`) can be embedded with `![](../../../art/spine/golem/preview/golem-idle.gif)`.
