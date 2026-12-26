class_name WholeFile
extends RefCounted
## Writes a file so that what was there is only replaced by one that is whole. On a full disk a file can end
## up cut off without an error: the last part waits in memory until flush() or close(), and neither says
## whether the disk took it. So this reads the new file back instead of asking. That finds what the disk
## refused, not what a power cut loses just after: Godot has no way to wait for the disk itself.


## Puts `bytes` in the file at `path`, by way of another file beside it. On an error, the file at `path` is
## as it was.
static func write(path: String, bytes: PackedByteArray) -> Error:
	var fresh := path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(bytes)
	file.close()
	return put_in_place(fresh, path, bytes)


## Renames `fresh` to `path` if it holds all of `bytes`. If not, or if it can't be renamed, deletes `fresh`,
## or it would go on filling a full disk.
static func put_in_place(fresh: String, path: String, bytes: PackedByteArray) -> Error:
	var error := ERR_FILE_CANT_WRITE
	if FileAccess.get_file_as_bytes(fresh) == bytes:
		error = DirAccess.rename_absolute(fresh, path)
	if error != OK:
		DirAccess.remove_absolute(fresh)
	return error
