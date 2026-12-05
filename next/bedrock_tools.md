# Bedrock taking tools

**Status.** Built: Bedrock is a writer (`TextGen.Bedrock`) and a painter (`ImageGen.Bedrock`), each a `bedrock-runtime` call a
step through the AWS CLI, run from `AgentJobs.pump`. The writer takes tools (`takes_tools`): a job's `tools_url` becomes
`toolConfig` (the toolset's descriptors as `toolSpec`s, its instructions after the system prompt), and a reply ending `tool_use`
is a step done inside the app (`Bedrock.tool_turn`, the job `away` until every tool has answered): each `toolUse` goes through
`AgentTools`' second door (`listed`, `answer`: typed, counted against `MAX_CALLS`, kept in `tools.jsonl` and `look_NN.jpg`, the
checkpoint saved), and the model's turn and a `toolResult` turn join `turns`, the whole conversation rewritten into the next
request file. A picture a tool returns is inside its answer for Nova and Claude, else after the turn's answers and named in its
words. With tools, a cache point follows the system prompt, and for Nova the first message (it takes one only after words) and
for Claude the tools and the conversation's end. A model that refuses tools fails its job saying so, and the catalog marks it
for the picker (`(no tools)`) and for `takes_tools(model)`, so its next job is asked in one reply. `tests/agent/bedrock_unit.gd`
holds the loop with `true` in the CLI's place; `agent_tools_bedrock_probe.gd` runs it on the account (two short calls of an
Amazon model).

## Next

- **Tools on the painter.** The Bedrock painter is a director (Nova) writing one paragraph for an image model that cannot read
  instructions; the director given `paint` (the image model's call, a CLI step a tool waits on) and `look` (a picture back to it)
  is the painter other backends already are, and the roadmap's vision pass on a painter follows from it. It waits on the first
  Open item: `look` is worth only what the director sees.

## Not used: an agent framework

AWS's Strands Agents SDK (Python, Apache 2.0) was weighed for this and is not the path:

- It adds nothing Bedrock cannot do: it calls the same Converse API, so the same models, the same per-token bill and the same
  models that cannot take tools. The loop it brings is the one `AgentTools` and the step machine already hold.
- It needs a new `Deps` venv (boto3, mcp, pydantic, OpenTelemetry) and a host process speaking to the app, beside the AWS CLI that
  the catalog and the painter still use: two AWS stacks, one credential path each. Its MCP client would call the server ghost
  already runs, so the one tool-call log, the call cap and the resume stay ghost's and Strands runs a loop inside a loop.
- Its other providers (Anthropic, OpenAI, Ollama) are agents ghost already reaches through their own CLIs and logins.
- It gives no painter: its Bedrock `generate_image` tool is archived with the rest of `strands-agents-tools`, a wrapper over
  `InvokeModel` for Stability AI that ghost's painter already is.

Revisit if a Bedrock model needs what the CLI cannot do (a response stream, a bearer-token login) or the loop outgrows the steps
(parallel tool calls, a conversation too long for a file rewritten each turn).

## Open

- In the probe Nova 2 Lite names its green swatch red, the picture inside the tool's answer or after it, though the picture sent
  decodes green: whether Nova reads a picture sent through the CLI at all (a first message's too, which the card table's writer
  sends) is the next run of the probe to say, with `--model amazon.nova-lite-v1:0` beside it.
- Which catalog models take tools: learned from a refusal, not asked of the account (`list-foundation-models` does not say).
- Nova 2 Lite as a set dresser: whether it holds a long tool conversation or the open models are the ones to offer.
- What the cache saves on a real set dresser's run: the probe's second call reads its system prompt and first message from it.
