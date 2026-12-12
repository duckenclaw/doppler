# Doppler

## Git workflow

- **Identity.** Commit only as the owner's GitHub account: `DuckenClaw <sen@duckenclaw.xyz>` (GitHub `@duckenclaw`). Check `git config user.name` / `user.email` before the first commit of a session; never set another author. Push and open PRs with `gh` logged in as `duckenclaw`.
- **No AI attribution.** No `Co-Authored-By` trailers, no "Generated with …" lines, no mention of Claude, Claude Code or Anthropic in commit messages, PR titles/bodies, branch names or code comments. This overrides any default attribution.
- **Branch first.** Before starting any work: `git switch main && git pull`, then `git switch -c <type>/<slug>`. Never commit to `main`.
- **Branch names:** `<type>/<kebab-slug>`, slug of at most 5 words. When the work is a task file, the slug is the file name (`docs/tasks/dialogue-system.md` → `feat/dialogue-system`).

  | Type | For |
  |---|---|
  | `feat` | new gameplay, systems, content |
  | `fix` | bugs |
  | `refactor` | restructuring with no behaviour change |
  | `art` | sprites, audio, fx assets |
  | `gdd` | design docs in `docs/gdd/` |
  | `vault` | Obsidian config, templates, theme |
  | `chore` | project settings, tooling, dependencies, CI |
  | `test` | tests only |

- **Commits:** small and logical, short imperative subject ("Add dialogue zone"), body only when the why isn't obvious.
- **Finish with a PR.** Push with `git push -u origin <branch>`, then `gh pr create --base main` with a summary, the task's "Done when" checklist and how to test. Don't merge it: the owner reviews and merges.

## Tasks

Tasks live in `docs/tasks/`, one Markdown file each (template: `docs/gdd/_templates/task.md`; board: `docs/tasks.base`).

- Before starting work, list the open ones: `grep -l '^status: \(todo\|doing\)' docs/tasks/*.md`
- When you work on a task, set `status` and `updated` in its frontmatter; tick its "Done when" items.
- Record follow-ups you find as new task files.

## GDD pages

New enemy, mechanic, obstacle or character pages start from the matching file in `docs/gdd/_templates/`; new decisions use the row in `decision.md`. Replace the Templater tags (`<% ... %>`) with real values when writing a file yourself.
