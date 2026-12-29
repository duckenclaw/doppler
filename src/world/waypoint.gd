@tool
class_name Waypoint
extends Marker2D
## A stop on a PlacedEnemy's route. Add these as its children, in walking order.
## Creatures that walk use the floor below the marker.

@export_range(0.0, 60.0, 0.1, "or_greater", "suffix:s") var wait := 0.0  ## how long to stay here
