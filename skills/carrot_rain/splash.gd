extends Sprite3D
## What a carrot of the Rain throws up where it lands: its print's frames one after the other, then gone.

## How long each frame shows, in seconds.
@export var frame_time := 0.07


func _ready() -> void:
	var play := create_tween()
	for i in hframes:
		play.tween_callback(set_frame.bind(i))
		play.tween_interval(frame_time)
	play.tween_callback(queue_free)
