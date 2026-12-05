extends RefCounted
class_name Library

## Library - what a person keeps to use on every note (next/library.md): one root, `user://library/`, a folder per shelf -
## `things/` (props, [ThingLibrary]) and `pictures/` (a prop's picture, named by the hash of what it is, [PropStudio]).
## `voices/`: voices kept for every note, each beside its sample ([VoiceLibrary]).
## Moved aside under test ([member root]), so a test never writes the author's library; what is removed goes to the system
## trash, as a note does ([method trash]).

const ROOT := "user://library"

## Where the library lives.
static var root := ROOT
## Where a removed entry goes: the system trash when unset; a test hands its own (`(path) -> String`, "" done, else why not:
## [method Files.remove_tree]).
static var discard: Callable = Callable()


## Whether this process may write the library: one moved aside ([member root], a test's own) always; the author's only from a
## session that may write the author's things - the Settings autoload where it runs, and never from a process without it.
static func writable() -> bool:
	return root != ROOT or Files.authors_writable()


## The folder of shelf [param name], absolute.
static func shelf(name: String) -> String:
	return ProjectSettings.globalize_path(root.path_join(name))


## The file or folder at [param path] (absolute) taken off its shelf: to the system trash, or the test's [member discard]. An
## error, OK for done.
static func trash(path: String) -> int:
	if not FileAccess.file_exists(path) and not DirAccess.dir_exists_absolute(path):
		return ERR_FILE_NOT_FOUND
	var why := String(discard.call(path)) if discard.is_valid() else Files.trash(path)
	return OK if why.is_empty() else FAILED
