extends RefCounted
class_name WebAsk

## WebAsk - one HTTP exchange with a site's own interface, the frames going on meanwhile ([method send]): what the upload sites
## (src/export/) and [GitHub] ask through. A file fetched by its address is [UrlCache]'s.


## One HTTP exchange, its request a child of [param owner] (in the tree): `{code, headers, body, json}` (`json` when the body
## parses), or `{error}` when no answer came at all.
static func send(owner: Node, url: String, headers: PackedStringArray, method: HTTPClient.Method, body: PackedByteArray,
		timeout: float) -> Dictionary:
	var h := HTTPRequest.new()
	h.use_threads = true
	h.timeout = timeout
	var proxy := Provision.https_proxy()
	if not proxy.is_empty():
		h.set_https_proxy(String(proxy[0]), int(proxy[1]))
	owner.add_child(h)
	var all := PackedStringArray(["User-Agent: Ghost Notes (Godot %s)" % str(Engine.get_version_info().get("string", "4"))])
	all.append_array(headers)
	var err := h.request_raw(url, all, method, body)
	if err != OK:
		h.queue_free()
		return {"error": "the request could not start (%s)" % error_string(err)}
	var r: Array = await h.request_completed
	h.queue_free()
	if int(r[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"error": result_text(int(r[0]))}
	var out := {"code": int(r[1]), "headers": r[2] as PackedStringArray, "body": r[3] as PackedByteArray}
	var j := JSON.new()
	if j.parse((r[3] as PackedByteArray).get_string_from_utf8()) == OK:
		out["json"] = j.data
	return out


static func result_text(result: int) -> String:
	match result:
		HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CANT_RESOLVE:
			return "no connection"
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "a secure connection could not be made"
		HTTPRequest.RESULT_TIMEOUT:
			return "it timed out"
		HTTPRequest.RESULT_CONNECTION_ERROR, HTTPRequest.RESULT_NO_RESPONSE:
			return "the connection dropped"
	return "error %d" % result
