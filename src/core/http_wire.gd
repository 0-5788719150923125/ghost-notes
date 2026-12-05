extends RefCounted
class_name HttpWire

## HttpWire - a local server's wire, pure: an HTTP request read out of the bytes come so far ([method parse_request]), the
## response that goes back ([method http_response]), whether a page's origin is this machine ([method local_origin]), and
## JSON-RPC's envelopes ([method rpc_result], [method rpc_error], [method rpc_fault]). Ghost's agent tool server ([AgentTools])
## and an upload site's sign-in listener (src/export/oauth.gd) answer through it.
##
## What a status is called ([constant REASONS]) and JSON-RPC's own errors ([constant RPC_ERRORS]) are HTTP's and JSON-RPC's
## names, sent as their specifications give them: never words of ghost's to change.

## The largest request read (bytes): one larger is answered 413.
const MAX_REQUEST := 8 * 1024 * 1024
## Each status answered, by the reason HTTP gives it; another is said "Error".
const REASONS := {200: "OK", 202: "Accepted", 400: "Bad Request", 403: "Forbidden", 404: "Not Found",
	405: "Method Not Allowed", 413: "Content Too Large", 431: "Request Header Fields Too Large"}
## JSON-RPC's own errors, by code, each with the message its specification gives it.
const RPC_ERRORS := {-32700: "Parse error", -32600: "Invalid Request", -32601: "Method not found"}


## A complete HTTP request out of [param buf]: `{method, path, headers (lowercase names), body}`;
## `{error: status}` for one that cannot be served; empty while more is still to come.
static func parse_request(buf: PackedByteArray) -> Dictionary:
	var end := -1
	for i in range(0, buf.size() - 3):
		if buf[i] == 13 and buf[i + 1] == 10 and buf[i + 2] == 13 and buf[i + 3] == 10:
			end = i
			break
	if end < 0:
		return {"error": 431} if buf.size() > 65536 else {}
	var head := buf.slice(0, end).get_string_from_utf8().split("\r\n")
	var first := String(head[0]).split(" ")
	if first.size() < 2:
		return {"error": 400}
	var headers := {}
	for i in range(1, head.size()):
		var line := String(head[i])
		var colon := line.find(":")
		if colon > 0:
			headers[line.substr(0, colon).strip_edges().to_lower()] = line.substr(colon + 1).strip_edges()
	var rest := buf.slice(end + 4)
	var body := PackedByteArray()
	if String(headers.get("transfer-encoding", "")).to_lower().contains("chunked"):
		var at := 0
		while true:
			var nl := -1
			for i in range(at, rest.size() - 1):
				if rest[i] == 13 and rest[i + 1] == 10:
					nl = i
					break
			if nl < 0:
				return {}
			var size_text := rest.slice(at, nl).get_string_from_ascii().get_slice(";", 0).strip_edges()
			if not size_text.is_valid_hex_number():
				return {"error": 400}
			var size := size_text.hex_to_int()
			if size == 0:
				break
			if rest.size() < nl + 2 + size + 2:
				return {}
			body.append_array(rest.slice(nl + 2, nl + 2 + size))
			if body.size() > MAX_REQUEST:
				return {"error": 413}
			at = nl + 2 + size + 2
	else:
		var length := int(String(headers.get("content-length", "0")))
		if length > MAX_REQUEST:
			return {"error": 413}
		if rest.size() < length:
			return {}
		body = rest.slice(0, length)
	return {"method": String(first[0]).to_upper(), "path": String(first[1]), "headers": headers, "body": body}


## An HTTP response, every connection closed after it.
static func http_response(status: int, body: String, headers: Dictionary = {}) -> PackedByteArray:
	var bytes := body.to_utf8_buffer()
	var lines := PackedStringArray(["HTTP/1.1 %d %s" % [status, String(REASONS.get(status, "Error"))]])
	for k: Variant in headers:
		lines.append("%s: %s" % [String(k), String(headers[k])])
	lines.append("Content-Length: %d" % bytes.size())
	lines.append("Connection: close")
	var out := ("\r\n".join(lines) + "\r\n\r\n").to_utf8_buffer()
	out.append_array(bytes)
	return out


## Whether [param origin] is this machine (a page anywhere else may not call a local server).
static func local_origin(origin: String) -> bool:
	var host := origin.get_slice("://", 1).get_slice("/", 0)
	if host.begins_with("["):
		host = host.get_slice("]", 0) + "]"
	else:
		host = host.get_slice(":", 0)
	return host in ["127.0.0.1", "localhost", "[::1]"]


static func rpc_result(id: Variant, result: Variant) -> Dictionary:
	return {"jsonrpc": "2.0", "id": _id(id), "result": result}


static func rpc_error(id: Variant, code: int, message: String) -> Dictionary:
	return {"jsonrpc": "2.0", "id": _id(id), "error": {"code": code, "message": message}}


## A JSON-RPC error of its own [param code] (a key of [constant RPC_ERRORS]), its message the one JSON-RPC gives it, with
## [param about] after it where one is given (the method not found).
static func rpc_fault(id: Variant, code: int, about: Variant = null) -> Dictionary:
	var said := String(RPC_ERRORS[code])
	return rpc_error(id, code, said if about == null else "%s: %s" % [said, str(about)])


## A request's id as it came: JSON reads every number as a float, and a client keyed on the integer
## it sent must get that integer back.
static func _id(id: Variant) -> Variant:
	if id is float and is_equal_approx(id, roundf(id)) and absf(id) < 9.0e15:
		return int(id)
	return id
