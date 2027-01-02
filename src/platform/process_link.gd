extends RefCounted
class_name ProcessLink

## ProcessLink - two processes of Ghost Notes on one machine speaking in events, over a socket of this machine alone. NOTHING HERE
## EVER WAITS: what is sent is put in a queue and what came is taken from one, a thread at each end of the socket doing the rest,
## so a process that hangs holds nobody up.
##
##   var link := ProcessLink.new()
##   var err := link.listen()                    # the one that starts the other: its address goes by the environment
##   OS.set_environment(ProcessLink.AT, link.address())      # (LinkedProcess does both, and starts it)
##   ...
##   var link := ProcessLink.joined()            # in the process started: null where nobody started it so
##   link.send(&"building", {"part": 0.4})       # an event: a word, and plain data with it
##   for e: Array in link.take(): ...            # what came since the last: [word, data], in order
##   link.send_picture(image)                    # the newest alone is kept on the way, so a slow reader is never behind
##   var now := link.picture()                   # the newest that came, null where none has since the last
##   link.close()
##
## EVENTS ARE KEPT, PICTURES ARE NOT: every event arrives, in order; of pictures only the newest waiting does, whole. An event
## goes before any picture waiting. Data is what `var_to_bytes` writes, read with no objects. A picture's head carries its size,
## so its bytes go straight into the image with no cut made of them.
##
## The address holds a word only the two know, said first by the one that joins: anything else on the machine that connects is
## shut out. A socket and not a window of one in the other, which no system but X11 does the same way.
##
## Test: tests/platform/process_link_check.gd.

## Where the process started finds the address, in its environment.
const AT := "GHOST_LINK"
## The longest one message may be (bytes): a picture of 8K.
const MOST := 200 << 20
## How much of a long one is offered to the socket at a time (bytes): a picture crosses in few rounds.
const PIECE := 1 << 21
const EVENT := 0
const PICTURE := 1
## How long a thread with nothing to do rests (usec), and how long the one that joins may take to say the word (ms): a picture
## crosses in rounds, and a millisecond's rest each empty round is milliseconds a picture.
const REST := 100
const JOIN_MS := 5000

var _server: TCPServer = null
var _port := 0
var _word := ""
var _joins := false
var _thread: Thread = null
var _writer: Thread = null
var _lock := Mutex.new()
var _wake := Semaphore.new()
# held under the lock: what is to go, what came, and how it stands
var _out: Array[PackedByteArray] = []
var _out_picture: Image = null
var _in: Array = []
var _in_picture: Image = null
var _open := false
var _ended := false
var _closing := false


## Listen for the one to be started: "" done, else why not.
func listen() -> String:
	_server = TCPServer.new()
	var err := _server.listen(0, "127.0.0.1")
	if err != OK:
		return "no socket of this machine could be opened (error %d)" % err
	_port = _server.get_local_port()
	_word = Crypto.new().generate_random_bytes(16).hex_encode()
	_begin()
	return ""


## What the one started is told, in [constant AT].
func address() -> String:
	return "%d:%s" % [_port, _word]


## The link to the process that started this one, null where none did. The address is forgotten, so nothing this one starts has
## it.
static func joined() -> ProcessLink:
	var at := OS.get_environment(AT)
	OS.unset_environment(AT)
	if at.count(":") != 1:
		return null
	var link := ProcessLink.new()
	link._port = int(at.get_slice(":", 0))
	link._word = at.get_slice(":", 1)
	link._joins = true
	link._begin()
	return link


func _begin() -> void:
	_thread = Thread.new()
	_thread.start(_run)


## Whether both ends are there.
func is_open() -> bool:
	_lock.lock()
	var on := _open
	_lock.unlock()
	return on


## Whether it was open and is no more: the other end is gone.
func has_ended() -> bool:
	_lock.lock()
	var on := _ended
	_lock.unlock()
	return on


## Event [param word] with [param what] on its way, kept until the other end is there.
func send(word: StringName, what: Dictionary = {}) -> void:
	var bytes := var_to_bytes([word, what])
	_lock.lock()
	if not _ended:
		_out.append(bytes)
	_lock.unlock()
	_wake.post()


## Picture [param image] on its way in place of one still waiting. It is the link's from here on.
func send_picture(image: Image) -> void:
	_lock.lock()
	if not _ended:
		_out_picture = image
	_lock.unlock()
	_wake.post()


## The events come since the last time, each `[word: StringName, what: Dictionary]`.
func take() -> Array:
	_lock.lock()
	var got := _in
	_in = []
	_lock.unlock()
	return got


## The newest picture come since the last time, null for none.
func picture() -> Image:
	_lock.lock()
	var got := _in_picture
	_in_picture = null
	_lock.unlock()
	return got


## Both threads told to end, and waited for: each looks between its pieces, whatever the other end does. What was sent and has not
## gone is dropped.
func close() -> void:
	_lock.lock()
	_closing = true
	_lock.unlock()
	_wake.post()
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _thread != null:
		push_error("ProcessLink: let go while open - close() it first")


# --- its threads --------------------------------------------------------------------------------------------------------------

func _stops() -> bool:
	_lock.lock()
	var on := _closing
	_lock.unlock()
	return on


func _run() -> void:
	var peer := _reach() if _joins else _await_one()
	if peer != null:
		peer.set_no_delay(true)
		_lock.lock()
		_open = true
		_lock.unlock()
		_writer = Thread.new()
		_writer.start(_write.bind(peer))
		_read(peer)
		_lock.lock()
		_open = false
		_ended = true
		_lock.unlock()
		_wake.post()
		_writer.wait_to_finish()
		peer.disconnect_from_host()
	_lock.lock()
	_ended = true
	_out.clear()
	_out_picture = null
	_lock.unlock()


# The one that joins: there, and the word said.
func _reach() -> StreamPeerTCP:
	var peer := StreamPeerTCP.new()
	if peer.connect_to_host("127.0.0.1", _port) != OK:
		return null
	var until := Time.get_ticks_msec() + JOIN_MS
	while peer.get_status() == StreamPeerTCP.STATUS_CONNECTING and Time.get_ticks_msec() < until and not _stops():
		OS.delay_usec(REST)
		peer.poll()
	if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED or not _given(peer, _word.to_ascii_buffer()):
		return null
	return peer


# The one that says the word; any other is shut out.
func _await_one() -> StreamPeerTCP:
	while not _stops():
		if not _server.is_connection_available():
			OS.delay_usec(REST * 4)
			continue
		var peer := _server.take_connection()
		var said := _gotten(peer, _word.length(), Time.get_ticks_msec() + JOIN_MS)
		if said == _word.to_ascii_buffer():
			_server.stop()
			return peer
		peer.disconnect_from_host()
	_server.stop()
	return null


func _read(peer: StreamPeerTCP) -> void:
	while true:
		var head := _gotten(peer, 5)
		if head.is_empty():
			return
		var length := head.decode_u32(0)
		if length < 1 or length > MOST:
			return
		if head[4] == PICTURE:
			var dim := _gotten(peer, 8)
			if dim.size() != 8:
				return
			var wide := dim.decode_u32(0)
			var high := dim.decode_u32(4)
			if wide < 1 or high < 1 or wide * high * 4 != length:
				return
			var pixels := _gotten(peer, length)
			if pixels.size() != length:
				return
			var image := Image.create_from_data(wide, high, false, Image.FORMAT_RGBA8, pixels)
			_lock.lock()
			_in_picture = image
			_lock.unlock()
			continue
		var body := _gotten(peer, length)
		if body.is_empty():
			return
		var said: Variant = bytes_to_var(body)
		if said is Array and (said as Array).size() == 2 and said[0] is StringName and said[1] is Dictionary:
			_lock.lock()
			_in.append(said)
			_lock.unlock()


func _write(peer: StreamPeerTCP) -> void:
	while true:
		_wake.wait()
		while true:
			_lock.lock()
			var ends := _closing or _ended
			var event: PackedByteArray = _out.pop_front() if not _out.is_empty() else PackedByteArray()
			var image: Image = null
			if event.is_empty():
				image = _out_picture
				_out_picture = null
			_lock.unlock()
			if ends:
				return
			if event.is_empty() and image == null:
				break
			if not _give_message(peer, event, image):
				return


func _give_message(peer: StreamPeerTCP, event: PackedByteArray, image: Image) -> bool:
	var head := PackedByteArray()
	if image == null:
		head.resize(5)
		head.encode_u32(0, event.size())
		head[4] = EVENT
		return _given(peer, head) and _given(peer, event)
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	var data := image.get_data()
	head.resize(13)
	head.encode_u32(0, data.size())
	head[4] = PICTURE
	head.encode_u32(5, image.get_width())
	head.encode_u32(9, image.get_height())
	return _given(peer, head) and _given(peer, data)


# [param bytes] gone whole; false where the other end went or this one closes first.
func _given(peer: StreamPeerTCP, bytes: PackedByteArray) -> bool:
	var at := 0
	while at < bytes.size():
		if _stops():
			return false
		var put := peer.put_partial_data(bytes if at == 0 and bytes.size() <= PIECE else bytes.slice(at, at + PIECE))
		if int(put[0]) != OK:
			return false
		at += int(put[1])
		if int(put[1]) == 0:
			OS.delay_usec(REST)
	return true


# [param n] bytes come, none where the other end went, this one closes or [param until] (ms, 0 for never) is past.
func _gotten(peer: StreamPeerTCP, n: int, until := 0) -> PackedByteArray:
	peer.poll()
	if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED and peer.get_available_bytes() >= n:
		var whole := peer.get_data(n)
		if int(whole[0]) == OK:
			return whole[1] as PackedByteArray
	var out := PackedByteArray()
	while out.size() < n:
		if _stops() or (until > 0 and Time.get_ticks_msec() > until):
			return PackedByteArray()
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			return PackedByteArray()
		var there := peer.get_available_bytes()
		if there <= 0:
			OS.delay_usec(REST)
			continue
		var got := peer.get_data(mini(there, n - out.size()))
		if int(got[0]) != OK:
			return PackedByteArray()
		out.append_array(got[1] as PackedByteArray)
	return out
