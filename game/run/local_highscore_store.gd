class_name LocalHighscoreStore
extends HighscoreStore
## The board on this machine, in a file of its own.

const DEFAULT_PATH := "user://highscores.cfg"

var path := DEFAULT_PATH


func _init(file_path: String = DEFAULT_PATH) -> void:
    path = file_path


func fetch() -> void:
    entries_delivered.emit(_read())


func add(entry: Dictionary) -> void:
    var entries := _read()
    entries.append(entry)
    entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("score", 0)) > int(b.get("score", 0)))
    entries.resize(mini(entries.size(), Highscores.LIMIT))
    var config := ConfigFile.new()
    config.set_value("board", "entries", entries)
    config.save(path)
    entries_delivered.emit(entries)


func clear() -> void:
    if FileAccess.file_exists(path):
        DirAccess.remove_absolute(path)
    entries_delivered.emit([])


func _read() -> Array:
    var config := ConfigFile.new()
    if config.load(path) != OK:
        return []
    var entries: Variant = config.get_value("board", "entries", [])
    return entries if entries is Array else []
