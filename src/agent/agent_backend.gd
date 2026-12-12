extends RefCounted
class_name AgentBackend

## AgentBackend - what [AgentJobs] asks of every agent that runs a job, a writer ([TextGen]) or a painter ([ImageGen]): it starts
## the job's process, takes the next step where it works in steps, says what it is doing and what it made or why not. It does
## nothing itself; a backend that forgets a method fails visibly (no pid, nothing made).
##
## Test: tests/agent/agent_activity_unit.gd.


func available() -> bool:
	return false


## Whether a job's `tools_url` reaches this agent as tools it can call, on [param _model] (its default where "").
func takes_tools(_model := "") -> bool:
	return false


## Whether a job that asks for the web (`web`) may search it here.
func searches() -> bool:
	return false


## Whether this agent keeps a job's `session` and resumes it.
func sessions() -> bool:
	return false


## After the run: the id of the session it kept, "" for none.
func session_of(_job: Dictionary) -> String:
	return ""


## After the run: what it cost, as far as its stream says: `{fresh, cached, made, out, usd}` (tokens read new, read from the
## cache, written to the cache, written out; dollars), each 0 where it says nothing.
func usage_of(_job: Dictionary) -> Dictionary:
	return {}


## The models a picker offers for this agent: `[{key, label}]`, the default (key "") first.
static func models() -> Array:
	return [{"key": "", "label": "Default"}]


## The reasoning efforts a picker offers for this agent running [param model]: `[{key, label}]`, its own default (key "") first,
## and alone where it takes no such setting. A job's `effort` is one of the keys.
static func efforts(_model := "") -> Array:
	return [{"key": "", "label": "Default"}]


func start(_job: Dictionary) -> int:
	return -1


func resolve(_job: Dictionary) -> String:
	return ""


func failure(job: Dictionary) -> String:
	return String(job.get("error", "the agent made nothing"))


## An agent that works in steps starts the next one here once a step's process has ended, and returns its pid; 0 when there is
## no next step ([AgentJobs]).
func advance(_job: Dictionary) -> int:
	return 0


## What the agent is doing now ([method TextGen.now_of]), read off what its run has written so far. One that writes no stream is
## "working".
func activity(job: Dictionary) -> Dictionary:
	return TextGen.now_of(job, "working")
