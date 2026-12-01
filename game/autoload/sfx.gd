extends Node
## Plays the sounds of the game.

const DIR := "res://assets/audio/"
const BREATH_BUS := &"Breath"
## The pulse is one recording in two files, so both have one loudness.
const PULSE_DB := -5.0
## name -> file, volume in dB, random pitch spread (0.05 = up to 5 % up or
## down), bus if not the main one. "variants": so many files, name_1.wav and
## so on. "intro": seconds played only once; "fade": seconds to fall silent.
const SOUNDS := {

    # UI
    &"ambient": {"file": "ambient.wav", "db": -14.0},
    # It repeats (set in its import). "rise": seconds to come up.
    &"ambient_intro": {"file": "ambient_intro.ogg", "db": 1.0, "rise": 4.0, "fade": 1.5},
    &"type": {"file": "type_%d.wav", "variants": 2, "db": -16.0, "spread": 0.06},
    &"cursor": {"file": "cursor.wav", "db": -15.0},
    &"menu_move": {"file": "menu_move.wav", "db": -14.0},
    &"menu_okay": {"file": "menu_okay.wav", "db": -10.0},
    &"menu_back": {"file": "menu_back.wav", "db": -11.0},
    # reused for in-game success
    &"buy": {"file": "buy.wav", "db": -9.0},

    # ASTRONAUT
    &"step": {"file": "step_%d.wav", "variants": 6, "db": -5.0, "spread": 0.05},
    &"breath": {"file": "breath_%d.wav", "variants": 2, "db": -17.0, "bus": BREATH_BUS},
    &"breath_low": {"file": "breath_low.wav", "db": -15.0, "bus": BREATH_BUS},
    &"breath_hurt": {"file": "breath_hurt.wav", "db": -2.0},
    &"drill": {"file": "drill.wav", "db": -16.0},
    &"hurt": {"file": "hurt_%d.wav", "variants": 3, "db": -5.0},
    &"death": {"file": "death.wav", "db": -4.0},
    &"arrow": {"file": "type_%d.wav", "variants": 2, "db": -16.0},

    # IN-GAME ENVIRONMENT
    &"pulse": {"file": "pulse.wav", "db": PULSE_DB, "intro": 0.35, "fade": 0.05},
    &"pulse_end": {"file": "pulse_end.wav", "db": PULSE_DB},
    &"deny": {"file": "deny.wav", "db": -10.0},
    &"miss": {"file": "miss.wav", "db": -10.0},
    &"warp": {"file": "warp.wav", "db": -5.0},
    &"break": {"file": "break.wav", "db": -8.0, "spread": 0.15},
    &"transmit": {"file": "transmit_%d.wav", "variants": 5, "db": -9.0, "spread": 0.1},

    # MONSTER
    &"jam_reverse": {"file": "jam_reverse.wav", "db": -16.0, "fade": 0.2},
    &"jam_invert": {"file": "jam_invert.wav", "db": -16.0, "fade": 0.2},
    &"kill": {"file": "kill.wav", "db": -7.0, "spread": 0.1},
    &"hit": {"file": "hit.wav", "db": -9.0, "spread": 0.15},

    # WEAPON & ITEMS
    &"shield": {"file": "shield.wav", "db": -6.0, "spread": 0.05},
    &"laser": {"file": "laser.wav", "db": -5.0, "spread": 0.04},
    &"orbit": {"file": "orbit.wav", "db": -8.0, "fade": 0.2, "pitch": 0.974},
    &"stasis": {"file": "stasis.wav", "db": -6.0, "fade": 0.5},
    &"launch": {"file": "launch.wav", "db": -7.0, "spread": 0.06},
    &"singularity": {"file": "singularity.wav", "db": -8.0, "fade": 0.15},
    &"collapse": {"file": "collapse.wav", "db": -3.0},
    &"arm": {"file": "arm.wav", "db": -10.0},
    &"explosion": {"file": "explosion_%d.wav", "variants": 3, "db": 1.0, "spread": 0.08},

}
const VOICES := 12
## An upgrade sounds when its item is found (Events.item_found).
const SOUNDING_PICKUPS := [Pickup.Kind.OXYGEN, Pickup.Kind.MEDKIT, Pickup.Kind.MEDKIT_LARGE, Pickup.Kind.ARTIFACT, Pickup.Kind.WEAPON]
## The other weapons sound as long as they last.
const WEAPON_SOUNDS := {
    "laser": &"laser",
    "seeker": &"launch",
}

## {file: AudioStream}
var _streams := {}
## {name: int}
var _last_variant := {}
## {name: AudioStreamWAV}
var _loop_streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
## Sounds that go on: {name: AudioStreamPlayer}. The breathing is one of them.
var _loops := {}
## How often a sound was started with loop_for(): {name: int}.
var _runs := {}
## &"" for none.
var _breath := &""
var _breath_wanted := &""
var _ambient: AudioStreamPlayer
var _music: AudioStreamPlayer
## 0..1
var _music_gain := 0.0
var _music_rise: Tween


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    if AudioServer.get_bus_index(BREATH_BUS) < 0:
        AudioServer.add_bus()
        AudioServer.set_bus_name(AudioServer.bus_count - 1, BREATH_BUS)
    for i in VOICES:
        var voice := AudioStreamPlayer.new()
        add_child(voice)
        _voices.append(voice)
    _ambient = _looping_player(&"ambient")
    _ambient.play()

    Events.gs_activated.connect(loop.bind(&"pulse", true))
    Events.gs_deactivated.connect(func() -> void:
        loop(&"pulse", false)
        play(&"pulse_end"))
    Events.astronaut_hurt.connect(func(_amount: float, cause: String) -> void: play(&"breath_hurt" if cause == "oxygen" else &"hurt"))
    Events.astronaut_died.connect(func(_cause: String) -> void: play(&"death"))
    Events.pickup_collected.connect(func(kind: int) -> void:
        if SOUNDING_PICKUPS.has(kind):
            play(&"buy"))
    Events.item_found.connect(func(_id: String, _slot: int) -> void: play(&"buy"))
    Events.weapon_fired.connect(func(id: String) -> void:
        if WEAPON_SOUNDS.has(id):
            play(WEAPON_SOUNDS[id]))
    Events.enemy_killed.connect(func(kind: String) -> void: play(&"explosion" if kind == "mine" else &"kill"))
    Events.radio_message.connect(func(_text: String) -> void: play(&"transmit"))
    Events.exit_reached.connect(play.bind(&"warp"))


## Godot reports a player still playing at exit and its stream as leaked.
func _exit_tree() -> void:
    for child in get_children():
        var player := child as AudioStreamPlayer
        if player != null:
            player.stop()
            player.stream = null
    _loops.clear()
    _loop_streams.clear()
    _streams.clear()


func stream(sound: StringName, variant: int = 0) -> AudioStream:
    var file: String = SOUNDS[sound]["file"]
    if SOUNDS[sound].has("variants"):
        file = file % (variant + 1)
    if not _streams.has(file):
        _streams[file] = load(DIR + file)
    return _streams[file]


## Takes a voice that is silent if there is one, so a long sound is not cut short.
func play(sound: StringName) -> void:
    var spec: Dictionary = SOUNDS[sound]
    for i in VOICES:
        if not _voices[(_next_voice + i) % VOICES].playing:
            _next_voice = (_next_voice + i) % VOICES
            break
    var voice := _voices[_next_voice]
    _next_voice = (_next_voice + 1) % VOICES
    voice.stream = _next(sound)
    voice.volume_db = float(spec.get("db", 0.0)) + _volume_db(RunState.world_stats.sfx_volume)
    var spread: float = spec.get("spread", 0.0)
    voice.pitch_scale = 1.0 + randf_range(-spread, spread)
    voice.play()


## Of a sound with variants any but the last one.
func _next(sound: StringName) -> AudioStream:
    var count: int = SOUNDS[sound].get("variants", 1)
    if count == 1:
        return stream(sound)
    var variant := (int(_last_variant.get(sound, -1)) + randi_range(1, count - 1)) % count
    _last_variant[sound] = variant
    return stream(sound, variant)


## &"breath", &"breath_low", or &"" for none. A breath that is being taken is
## finished first; silence comes at once. Played breath by breath, not as a
## loop: in a browser a change to a sound that is playing does not arrive.
func breathe(sound: StringName) -> void:
    _breath_wanted = sound
    if _breath == &"" or sound == &"":
        _take_breath()


func _take_breath() -> void:
    if _breath != &"" and _breath == _breath_wanted:
        var player := _loops[_breath] as AudioStreamPlayer
        player.stream = _next(_breath)
        player.play()
        return
    if _breath != &"":
        loop(_breath, false)
    _breath = _breath_wanted
    if _breath != &"":
        var player := _own_player(_breath, _next(_breath))
        player.finished.connect(_take_breath)
        player.play()
        _loops[_breath] = player


func loop(sound: StringName, on: bool) -> void:
    if on == _loops.has(sound):
        return
    if on:
        var player := _looping_player(sound)
        player.play()
        _loops[sound] = player
    else:
        var player := _loops[sound] as AudioStreamPlayer
        _loops.erase(sound)
        var fade: float = SOUNDS[sound].get("fade", 0.0)
        if fade > 0.0:
            var tween := player.create_tween()
            tween.tween_property(player, ^"volume_linear", 0.0, fade)
            tween.tween_callback(player.queue_free)
        else:
            player.queue_free()


func music(on: bool) -> void:
    if on == (_music != null):
        return
    if on:
        _music = _own_player(&"ambient_intro", stream(&"ambient_intro"))
        _music.volume_linear = 0.0
        _music.play()
        _music_gain = 0.0
        _music_rise = create_tween()
        _music_rise.tween_property(self, ^"_music_gain", 1.0, float(SOUNDS[&"ambient_intro"]["rise"]))
    else:
        var player := _music
        _music = null
        _music_rise.kill()
        var tween := player.create_tween()
        tween.tween_property(player, ^"volume_linear", 0.0, float(SOUNDS[&"ambient_intro"]["fade"]))
        tween.tween_callback(player.queue_free)


## seconds includes the "fade". Started again in that time, it lasts from then on.
func loop_for(sound: StringName, seconds: float) -> void:
    loop(sound, true)
    var run: int = int(_runs.get(sound, 0)) + 1
    _runs[sound] = run
    var fade: float = SOUNDS[sound].get("fade", 0.0)
    await get_tree().create_timer(maxf(seconds - fade, 0.0), false).timeout
    if _runs[sound] == run:
        loop(sound, false)


## Ends every sound that goes on, but for the breathing.
func hush() -> void:
    for sound: StringName in _loops.keys():
        if sound != _breath:
            loop(sound, false)


func _looping_player(sound: StringName) -> AudioStreamPlayer:
    return _own_player(sound, _loop_stream(sound))


## One per sound for all its players: a browser keeps a copy of every stream.
func _loop_stream(sound: StringName) -> AudioStreamWAV:
    if not _loop_streams.has(sound):
        var wav := stream(sound).duplicate() as AudioStreamWAV
        wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
        wav.loop_begin = roundi(float(SOUNDS[sound].get("intro", 0.0)) * wav.mix_rate)
        # Godot still plays the sample at loop_end: the last one, not one past it.
        wav.loop_end = roundi(wav.get_length() * wav.mix_rate) - 1
        _loop_streams[sound] = wav
    return _loop_streams[sound]


func play_on(node: Node, sound: StringName) -> void:
    var player := AudioStreamPlayer.new()
    player.stream = _next(sound)
    player.volume_db = float(SOUNDS[sound].get("db", 0.0)) + _volume_db(RunState.world_stats.sfx_volume)
    node.add_child(player)
    player.play()


func _own_player(sound: StringName, its_stream: AudioStream) -> AudioStreamPlayer:
    var player := AudioStreamPlayer.new()
    player.stream = its_stream
    player.volume_db = SOUNDS[sound].get("db", 0.0)
    player.bus = SOUNDS[sound].get("bus", &"Master")
    player.pitch_scale = SOUNDS[sound].get("pitch", 1.0)
    add_child(player)
    return player


func _process(_delta: float) -> void:
    var world := RunState.world_stats
    _ambient.volume_db = float(SOUNDS[&"ambient"]["db"]) + _volume_db(world.music_volume)
    if _music != null:
        _music.volume_db = float(SOUNDS[&"ambient_intro"]["db"]) + _volume_db(world.music_volume * _music_gain)
    AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BREATH_BUS), _volume_db(world.breath_volume))
    var paused := get_tree().paused
    for sound: StringName in _loops:
        var player: AudioStreamPlayer = _loops[sound]
        # Only when it changes: in a browser each of these is a call into the page.
        if player.stream_paused != paused:
            player.stream_paused = paused
        # A sound with a bus of its own gets its loudness from that bus.
        if not SOUNDS[sound].has("bus"):
            player.volume_db = float(SOUNDS[sound]["db"]) + _volume_db(world.sfx_volume)


## 0..1 as a change in dB.
func _volume_db(volume: float) -> float:
    return linear_to_db(maxf(volume, 0.0001))
