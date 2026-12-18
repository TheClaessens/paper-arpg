class_name GearPose
extends Resource
## One printed pose of a playable Character that wears Gear, and where each area of its Appearance
## sits on it. Points are in the pose illustration's own pixels; GearBody explains the units.

## The Standee animation this pose prints: idle, walk, gather, release, swing or hit.
@export var animation: StringName
## The body without its casting paw, tail or Headwear.
@export var texture: Texture2D
## The point between the feet, which lands on the print's foot.
@export var foot := Vector2.ZERO
## How much the pose is scaled to stand as tall as the others.
@export var scale := 1.0
## Where Headwear sits (x, y) and its turn in degrees (z).
@export var crown := Vector3.ZERO
## Where the casting paw meets the sleeve (x, y) and its turn in degrees (z).
@export var wrist := Vector3.ZERO
## The paw is drawn reflected about the wrist, winding back (the Gather).
@export var wrist_reflected := false
## The Fireball shows behind the casting paw (the Gather).
@export var fireball := false
## What of the Back shows, a polygon from the print's foot in print pixels: clear of the legs. Empty:
## all of it.
@export var back_mask: PackedVector2Array
