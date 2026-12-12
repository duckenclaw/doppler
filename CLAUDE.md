# Doppler

## Tasks

Tasks live in `docs/tasks/`, one Markdown file each (template: `docs/gdd/_templates/task.md`; board: `docs/tasks.base`).

- Before starting work, list the open ones: `grep -l '^status: \(todo\|doing\)' docs/tasks/*.md`
- When you work on a task, set `status` and `updated` in its frontmatter; tick its "Done when" items.
- Record follow-ups you find as new task files.

## GDD pages

New enemy, mechanic, obstacle or character pages start from the matching file in `docs/gdd/_templates/`; new decisions use the row in `decision.md`. Replace the Templater tags (`<% ... %>`) with real values when writing a file yourself.
