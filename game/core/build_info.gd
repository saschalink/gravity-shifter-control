class_name BuildInfo
## Version and build of the game, for the title screen. Both are stamped
## into res://build.cfg by a build script: the version is the newest
## git tag the build's commit carries (the release tag on main), the build
## the count of commits.

const HASH_LENGTH := 7

static var stamp_path := "res://build.cfg"


static func stamp() -> Dictionary:
    var config := ConfigFile.new()
    if config.load(stamp_path) != OK:
        return {}
    return {
        "tag": str(config.get_value("build", "tag", "")),
        "number": int(config.get_value("build", "number", 0)),
        "commit": str(config.get_value("build", "commit", "")),
        "date": str(config.get_value("build", "date", "")),
        "dirty": bool(config.get_value("build", "dirty", false)),
    }


## "v0.2 b43-3f3c4bb" from a stamp (+ at the end: uncommitted changes),
## "dev-3f3c4bb" without one.
static func label() -> String:
    var info := stamp()
    if info.is_empty():
        var commit := git_commit()
        return "dev" + ("-" + commit.to_lower() if commit != "" else "")
    var text := "b%d" % info["number"]
    if info["tag"] != "":
        text = "v%s %s" % [str(info["tag"]).trim_prefix("v"), text]
    if info["commit"] != "":
        text += "-" + str(info["commit"]).left(HASH_LENGTH).to_lower()
    return text + ("+" if info["dirty"] else "")


## Short hash read from .git; empty without a checkout.
static func git_commit() -> String:
    var git_dir := _git_dir(ProjectSettings.globalize_path("res://"))
    if git_dir == "":
        return ""
    var head := _read(git_dir.path_join("HEAD"))
    if head.begins_with("ref: "):
        head = _ref(git_dir, head.trim_prefix("ref: "))
    return head.substr(0, 7) if head.length() >= 7 else ""


## A worktree keeps a file that names its .git folder.
static func _git_dir(root: String) -> String:
    var git := root.path_join(".git")
    if DirAccess.dir_exists_absolute(git):
        return git
    var pointer := _read(git)
    if not pointer.begins_with("gitdir: "):
        return ""
    var dir := pointer.trim_prefix("gitdir: ")
    return dir if dir.is_absolute_path() else root.path_join(dir)


static func _ref(git_dir: String, ref: String) -> String:
    var common := git_dir
    var pointer := _read(git_dir.path_join("commondir"))
    if pointer != "":
        common = pointer if pointer.is_absolute_path() else git_dir.path_join(pointer)
    var loose := _read(common.path_join(ref))
    if loose != "":
        return loose
    for line in _read(common.path_join("packed-refs")).split("\n"):
        if line.ends_with(" " + ref):
            return line.get_slice(" ", 0)
    return ""


static func _read(path: String) -> String:
    if not FileAccess.file_exists(path):
        return ""
    return FileAccess.get_file_as_string(path).strip_edges()
