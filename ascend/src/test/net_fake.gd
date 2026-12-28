extends RefCounted
## A small stand-in for the server (server/src), for the tests and the pictures of Net's pages: the same words and the same answers for what the app
## asks, in memory, and it can be told to misbehave. What the real one does beyond that (limits, plausibility, names) its own tests look
## at; net_check runs against the real one, too (--server).
##
##   Net.wire = fake.serve

var accts: Dictionary = {}                   # id -> {"tokens", "login", "pw", "code", "name", "rev", "doc", "runs", "scores"}
var log: Array[String] = []                  # "PUT /v1/save" ...
var faults: Array[StringName] = []           # what goes wrong with the next requests, one each: &"down" | &"500" | &"cut" | &"kinds" | &"hotel" | &"lost" | &""
var frames: int = 1                          # how long an answer takes
var before_put := Callable()                 # called once, just before a save is written: another phone is quicker
var board: Array = []                        # the rows of the ranking (rank)
var around: Array = []
var own: Dictionary = {}                     # ... and his own
var reported: Array[String] = []             # nicknames somebody has reported
var doubts: bool = false                     # it does not believe the runs that are sent: kept, and not shown
var _n: int = 0


func serve(method: String, path: String, body: String, token: String) -> Array:
	for i in frames:
		await Engine.get_main_loop().process_frame
	log.append("%s %s" % [method, path.get_slice("?", 0)])
	var fault: StringName = faults.pop_front() if not faults.is_empty() else &""
	match fault:
		&"down": return [0, ""]
		&"500": return [500, '{"now":%f,"error":"server"}' % _now()]
		&"hotel": return [200, "<html><body>Welcome to our Wi-Fi</body></html>"]
		&"kinds": return [200, '{"now":%f,"rev":"seven","doc":[1,2],"same":"no","id":5,"token":{},"rows":{"a":1},"me":3,"around":[1,"x",{"place":"1"},{"place":2,"job":7,"secs":"x"}]}' % _now()]
	var a: Array = _answer(method, path, body, token)
	var words := JSON.stringify((a[1] as Dictionary).merged({"now": _now()}))
	if fault == &"cut":
		words = words.left(words.length() / 2)
	return [0, ""] if fault == &"lost" else [a[0], words]


func _now() -> float:
	return Time.get_unix_time_from_system()


func _who(token: String) -> Dictionary:
	for id: String in accts:
		if token != "" and token in accts[id].tokens:
			return accts[id]
	return {}


func _enter(a: Dictionary, more: Dictionary = {}) -> Array:
	_n += 1
	var token := "token_%d" % _n
	a.tokens.append(token)
	return [200, {"id": a.id, "token": token, "login": a.login, "name": a.name, "name_next": 0}.merged(more)]


func _answer(method: String, path: String, body: String, token: String) -> Array:
	var b: Dictionary = JSON.parse_string(body) if body != "" else {}
	var a := _who(token)
	var what := "%s %s" % [method, path.get_slice("?", 0)]
	match what:
		"POST /v1/guest":
			_n += 1
			var id := "acct%d" % _n
			accts[id] = {"id": id, "tokens": [], "login": "", "pw": "", "code": "", "name": "", "rev": 0, "doc": {}, "runs": {}, "scores": {}}
			var r := _enter(accts[id])
			return [201, r[1]]
		"POST /v1/login", "POST /v1/recover":
			for id: String in accts:
				var x: Dictionary = accts[id]
				if x.login != "" and x.login.to_lower() == String(b.login).to_lower():
					if what == "POST /v1/login" and x.pw == b.password:
						return _enter(x)
					if what == "POST /v1/recover" and x.code == b.code:
						x.pw = b.password
						x.tokens.clear()
						x.code = "WXYZ-WXYZ-WXYZ-WXYZ-%04d" % _n
						return _enter(x, {"recovery": x.code})
			return [403, {"error": "wrong"}]
		"GET /v1/rank":
			return [200, {"rows": board, "around": around, "me": null if own.is_empty() else own}]
	if a.is_empty():
		return [401, {"error": "no_account"}]
	match what:
		"GET /v1/account":
			return [200, {"id": a.id, "login": a.login, "name": a.name, "name_next": 0}]
		"POST /v1/link":
			if a.login != "" and a.login.to_lower() != String(b.login).to_lower():
				return [409, {"error": "linked"}]
			if a.login != "" and a.pw != b.password:
				return [403, {"error": "wrong"}]
			if a.login == "" and b.get("of14") != true:
				return [400, {"error": "age"}]
			for id: String in accts:
				if id != a.id and accts[id].login.to_lower() == String(b.login).to_lower():
					return [409, {"error": "taken"}]
			_n += 1
			a.login = b.login
			a.pw = b.password
			a.code = "ABCD-EFGH-JKMN-PQRS-%04d" % _n
			return [200, {"login": a.login, "recovery": a.code}]
		"POST /v1/logout":
			a.tokens.erase(token)
			return [200, {"ok": true}]
		"DELETE /v1/account":
			accts.erase(a.id)
			return [200, {"ok": true}]
		"POST /v1/report":
			reported.append(b.name)
			return [200, {"ok": true}]
		"PUT /v1/name":
			for id: String in accts:
				if id != a.id and accts[id].name == b.name:
					return [409, {"error": "name_taken"}]
			if a.login == "" and a.name == "" and b.get("of14") != true:
				return [400, {"error": "age"}]
			a.name = b.name
			return [200, {"login": a.login, "name": a.name, "name_next": _now() + 604800.0, "name_hid": false}]
		"GET /v1/save":
			if a.rev > 0 and path.get_slice("have=", 1) == str(a.rev):
				return [200, {"rev": a.rev, "same": true}]
			return [200, {"rev": a.rev, "doc": a.doc} if a.rev > 0 else {"rev": 0}]
		"PUT /v1/save":
			if before_put.is_valid():
				var f := before_put
				before_put = Callable()
				f.call(a)
			if int(b.rev) != a.rev:
				return [409, {"error": "stale", "rev": a.rev, "doc": a.doc}]
			a.rev += 1
			a.doc = b.doc
			return [200, {"rev": a.rev}]
		"POST /v1/run":
			a.runs[b.rid] = b
			return [200, {"ok": true}]
		"POST /v1/score":
			a.scores[b.rid] = b
			return [200, {"ok": true, "shown": not doubts, "timed": a.runs.has(b.rid)}]
	return [404, {"error": "no_such_place"}]
