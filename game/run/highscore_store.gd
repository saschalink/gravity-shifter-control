class_name HighscoreStore
extends Node
## Where the entries of the highscore board are kept. No method returns
## entries: they arrive through entries_delivered, right away or later.

## entries: the whole list as ScoreEntry.to_dict() dictionaries, in any order.
@warning_ignore("unused_signal")
signal entries_delivered(entries: Array)


func fetch() -> void:
    pass


## Adds an entry (ScoreEntry.to_dict()) and delivers the list with it.
func add(_entry: Dictionary) -> void:
    pass


## Delivers the empty list.
func clear() -> void:
    pass
