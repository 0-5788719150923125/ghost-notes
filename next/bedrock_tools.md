# Bedrock taking tools

**Status.** Built: Bedrock is a writer (`TextGen.Bedrock`) and a painter (`ImageGen.Bedrock`), each one `bedrock-runtime` call a
job through the AWS CLI, run as steps from `AgentJobs.pump`. Not built: tools. Claude, Codex and Grok reach `AgentTools` over MCP
(`takes_tools`); Bedrock is asked one-shot, so a job with a `tools_url` (the set dresser, a writer's chat) is not offered it.

## Next

- **A tool loop in the Converse steps, no agent framework.** Converse has tool use itself: the request carries `toolConfig`, a reply
  ending `stopReason: tool_use` carries `toolUse` blocks, and the next request appends the model's turn and a `toolResult` turn.
  `Bedrock.advance` already runs a job as steps (one CLI process each); a tool turn is one more step:
  - the toolset is called in-process (`list_tools` for `toolConfig`, `call_tool` for each `toolUse`), with no MCP hop and no
    token: `AgentTools` takes a second door beside its server, keeping its argument typing (`typed`), `MAX_CALLS`, `tools.jsonl`
    and `look_NN.jpg`;
  - the conversation is kept in the job's folder (`AgentResume`'s checkpoint) and rewritten whole into each request file;
  - `takes_tools()` answers true only for a model the catalog marks as taking tools (a model that does not fails with "This model
    doesn't support tool use"), and the picker says so.
- **A cache point** after the system prompt and the tools in the request (Nova and Claude models take one): every tool turn
  re-sends the whole conversation, and it is the one cost a loop adds.
- **A picture a tool returns.** The API allows an `image` block inside a `toolResult` for Amazon Nova and Claude 3 and 4 models
  only. For a model without it, the picture comes as the next user turn's image block, after a text `toolResult` saying so.
- **Tools on the painter.** The Bedrock painter is a director (Nova) writing one paragraph for an image model that cannot read
  instructions; the director given `paint` (the image model's call) and `look` (a picture back to it) is the painter other
  backends already are, and the roadmap's vision pass on a painter follows from it.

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

- Which catalog models take tools, and which of them take a picture in a tool's answer: asked of the account, not a list in code.
- Nova 2 Lite as a set dresser: whether it holds a long tool conversation or the open models are the ones to offer.
- Whether a cache point lowers a real set dresser run's bill enough to matter.
