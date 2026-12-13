class_name GhostTypeData
extends Resource
## Data resource defining a paranormal ghost archetype, its matching evidence
## traits, and dynamic investigation clues for each clue object in the house.

@export var ghost_id: String = "echo_shade"
@export var display_name: String = "Echo Shade"
@export_multiline var summary: String = ""
@export var matching_evidence: PackedStringArray = PackedStringArray()
@export_range(1, 5) var max_emf_level: int = 5
@export_multiline var briefing_clue: String = ""
@export_multiline var emf_clue: String = ""
@export_multiline var tape_clue: String = ""

@export_group("AI Behavior Profile")
@export var roam_speed: float = 1.65
@export var hunt_speed: float = 2.85
@export var idle_duration_min: float = 2.0
@export var idle_duration_max: float = 4.5
@export var event_cooldown_min: float = 8.0
@export var event_cooldown_max: float = 15.0
@export_range(0.0, 1.0) var hunt_chance: float = 0.22
@export var emf_emission_range: float = 6.5
@export_range(1, 5) var emf_roam_level: int = 2
@export_range(1, 5) var emf_event_level: int = 5
@export_range(0.0, 1.0) var light_event_weight: float = 0.34
@export_range(0.0, 1.0) var door_event_weight: float = 0.33
@export_range(0.0, 1.0) var sound_event_weight: float = 0.33
@export var manifest_color: Color = Color(0.52, 0.85, 1.0, 1.0)
