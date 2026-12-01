class_name ShuffleBag
extends RefCounted
## Picks at random, but nothing twice until every candidate has come once.

var _taken: Array = []


## Null when there are no candidates.
func pick(candidates: Array) -> Variant:
    var fresh := candidates.filter(func(item: Variant) -> bool: return not _taken.has(item))
    if fresh.is_empty():
        _taken.clear()
        fresh = candidates
    if fresh.is_empty():
        return null
    var chosen: Variant = fresh[randi_range(0, fresh.size() - 1)]
    _taken.append(chosen)
    return chosen


func clear() -> void:
    _taken.clear()
