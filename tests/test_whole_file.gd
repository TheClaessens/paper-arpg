extends GutTest
## WholeFile: a file is only replaced by one that is whole. No test here fills a disk: they hand
## put_in_place() the cut-off file that a full disk leaves.

const FOLDER := "user://test_whole_file"
const PATH := FOLDER + "/kept.txt"
const FRESH := PATH + ".new"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)


func after_each() -> void:
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	DirAccess.remove_absolute(FOLDER)


func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_replaces_the_file_and_leaves_nothing_beside_it() -> void:
	_put(PATH, "old")
	_put(FRESH, "a longer one, left by a game that was stopped halfway")
	assert_eq(WholeFile.write(PATH, "nieuw, één".to_utf8_buffer()), OK)
	assert_eq(FileAccess.get_file_as_string(PATH), "nieuw, één")
	assert_eq(DirAccess.get_files_at(FOLDER), PackedStringArray(["kept.txt"]))


func test_a_cut_off_file_never_replaces_the_old_one() -> void:
	for cut_off: String in ["", "ne", "ne\u0001"]: # nothing, a part, and as long but not the same
		_put(PATH, "old")
		_put(FRESH, cut_off)
		assert_eq(WholeFile.put_in_place(FRESH, PATH, "new".to_utf8_buffer()), ERR_FILE_CANT_WRITE)
		assert_eq(FileAccess.get_file_as_string(PATH), "old")
		assert_false(FileAccess.file_exists(FRESH), "it takes no room")


func test_a_file_that_cannot_be_put_in_place_is_deleted() -> void:
	DirAccess.make_dir_absolute(PATH) # a file can't take the place of a folder
	assert_ne(WholeFile.write(PATH, "new".to_utf8_buffer()), OK)
	assert_true(DirAccess.dir_exists_absolute(PATH))
	assert_false(FileAccess.file_exists(FRESH))
	DirAccess.remove_absolute(PATH)
