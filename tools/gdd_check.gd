extends SceneTree
## GDD drift check: compares the numbers in docs/gdd/**/*.md frontmatter with the
## FormData / EnemyData resources they name in `data:`.
##
## Run:  godot --headless --path . --script tools/gdd_check.gd
## Exit code 1 if anything differs. Only keys that map to a resource property are
## checked; prose-only keys (moves, essence, notes...) are ignored.
##
## Like tests/test_doppler.gd, this file avoids project class names so it compiles
## before autoloads exist; resources are loaded at runtime.

const DOCS := "res://docs/gdd"
const EPS := 0.001

## frontmatter key path -> resource property, where the names differ.
const ALIASES := {
	"movement.walk_speed": "move_speed",
	"movement.wall_grab": "can_wall_grab",
	"attack.damage": "attack_damage",
	"attack.range": "attack_range",
	"attack.windup": "attack_windup",
	"attack.recovery": "attack_recovery",
	"attack.cooldown": "attack_cooldown",
	"attack.knockback": "attack_knockback",
	"attack.super_armor": "super_armor_windup",
	"disguise.group": "disguise_group",
	"disguise.duration": "disguise_duration",
	"disguise.cooldown": "disguise_cooldown",
}
## Sections whose keys are compared against same-named resource properties.
const SECTIONS := ["", "movement", "stats", "attack", "disguise"]
## Top-level keys that share a name with a property but aren't tuning numbers.
const SKIP := ["id", "color", "type", "data", "status", "updated", "name"]

var _checked := 0
var _problems: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for path in _md_files(DOCS):
		_check_page(path)
	for p in _problems:
		printerr("DRIFT: " + p)
	print("gdd_check: %d values compared, %d mismatches" % [_checked, _problems.size()])
	quit(1 if _problems.size() > 0 else 0)


func _check_page(md_path: String) -> void:
	var fm := _frontmatter(FileAccess.get_file_as_string(md_path))
	var data_path: Variant = fm.get("data")
	if not (data_path is String) or not (data_path as String).ends_with(".tres"):
		return
	var res_path := "res://" + (data_path as String)
	if not ResourceLoader.exists(res_path):
		_problems.append("%s: data file %s not found" % [md_path, res_path])
		return
	var res: Resource = load(res_path)
	var props := {}
	for p in res.get_property_list():
		props[p.name] = true
	var page := md_path.trim_prefix("res://")

	for section in SECTIONS:
		var found: Variant = fm if section == "" else fm.get(section)
		if not (found is Dictionary):
			continue
		var block: Dictionary = found
		for key in block:
			if section == "" and (key in SKIP or block[key] is Dictionary):
				continue
			var full: String = key if section == "" else "%s.%s" % [section, key]
			var prop: String = ALIASES.get(full, key)
			if not props.has(prop):
				continue
			var doc_v: Variant = block[key]
			if doc_v == null:
				continue
			_checked += 1
			var res_v: Variant = res.get(prop)
			if not _same(doc_v, res_v):
				_problems.append("%s `%s` = %s, but %s `%s` = %s" % [page, full, str(doc_v), res_path.trim_prefix("res://"), prop, str(res_v)])


func _same(doc_v: Variant, res_v: Variant) -> bool:
	if res_v is Vector2 and doc_v is Array and doc_v.size() == 2:
		return absf(res_v.x - float(doc_v[0])) < EPS and absf(res_v.y - float(doc_v[1])) < EPS
	if res_v is bool:
		return doc_v is bool and doc_v == res_v
	if (res_v is float or res_v is int) and (doc_v is float or doc_v is int):
		return absf(float(res_v) - float(doc_v)) < EPS
	return str(doc_v) == str(res_v)


# --- tiny YAML-subset reader: maps (indent-nested), scalars, [a, b] lists ---

func _frontmatter(text: String) -> Dictionary:
	if not text.begins_with("---"):
		return {}
	var end := text.find("\n---", 3)
	if end < 0:
		return {}
	var root := {}
	var stack: Array = [[-1, root]]  # [indent, dict]
	for raw in text.substr(4, end - 4).split("\n"):
		var line := _strip_comment(raw)
		if line.strip_edges() == "" or line.strip_edges().begins_with("- "):
			continue
		var indent := line.length() - line.lstrip(" ").length()
		var colon := line.find(":")
		if colon < 0:
			continue
		var key := line.substr(0, colon).strip_edges()
		var rest := line.substr(colon + 1).strip_edges()
		while stack.size() > 1 and indent <= stack[-1][0]:
			stack.pop_back()
		var parent: Dictionary = stack[-1][1]
		if rest == "":
			var child := {}
			parent[key] = child
			stack.append([indent, child])
		else:
			parent[key] = _scalar(rest)
	return root


func _strip_comment(line: String) -> String:
	var in_q := false
	for i in line.length():
		var c := line[i]
		if c == "\"":
			in_q = not in_q
		elif c == "#" and not in_q and (i == 0 or line[i - 1] == " "):
			return line.substr(0, i).rstrip(" ")
	return line


func _scalar(s: String) -> Variant:
	if s.begins_with("[") and s.ends_with("]"):
		var out: Array = []
		for part in s.substr(1, s.length() - 2).split(",", false):
			out.append(_scalar(part.strip_edges()))
		return out
	if s.begins_with("\"") and s.ends_with("\"") and s.length() >= 2:
		return s.substr(1, s.length() - 2)
	match s:
		"true": return true
		"false": return false
		"null", "~": return null
	if s.is_valid_int():
		return s.to_int()
	if s.is_valid_float():
		return s.to_float()
	return s


func _md_files(dir: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var da := DirAccess.open(dir)
	if da == null:
		return out
	for f in da.get_files():
		if f.ends_with(".md"):
			out.append(dir.path_join(f))
	for d in da.get_directories():
		if not d.begins_with("_"):
			out.append_array(_md_files(dir.path_join(d)))
	return out
