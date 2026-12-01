extends Node
## The highscore board: the runs that reached Earth, best first.

signal changed

const LIMIT := 100

## Best first.
var entries: Array[ScoreEntry] = []
var store: HighscoreStore


func _ready() -> void:
    use_store(LocalHighscoreStore.new())


func use_store(new_store: HighscoreStore) -> void:
    if store != null:
        remove_child(store)
        store.queue_free()
    store = new_store
    add_child(store)
    store.entries_delivered.connect(_on_entries_delivered)
    refresh()


func refresh() -> void:
    store.fetch()


func submit(entry: ScoreEntry) -> void:
    entries.insert(place_for(entry), entry)
    changed.emit()
    store.add(entry.to_dict())


## Counted from 0; -1 when it is not on the board.
func index_of(entry: ScoreEntry) -> int:
    for i in entries.size():
        if entries[i].id == entry.id:
            return i
    return -1


func place_for(entry: ScoreEntry) -> int:
    var place := 0
    while place < entries.size() and ScoreEntry.ranks_before(entries[place], entry):
        place += 1
    return place


func clear() -> void:
    store.clear()


func _on_entries_delivered(delivered: Array) -> void:
    entries.clear()
    for data: Variant in delivered:
        if data is Dictionary:
            entries.append(ScoreEntry.from_dict(data))
    entries.sort_custom(ScoreEntry.ranks_before)
    entries.resize(mini(entries.size(), LIMIT))
    changed.emit()
