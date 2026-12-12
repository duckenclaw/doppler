@tool
extends DialogicIndexer
## Registers Doppler's custom Dialogic events (folder set in
## project setting dialogic/extensions_folder).


func _get_events() -> Array:
	return [this_folder.path_join("event_actor.gd")]
