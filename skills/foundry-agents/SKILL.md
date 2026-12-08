---
name: foundry-agents
description: Pick the agent this session works as. Now the same as /foundry-start (project, then agent, then the watch loop); kept so the old name still works.
version: 0.2.0
metadata:
  hermes:
    tags: [foundry, draft, agent]
    category: agent-workflow
---

# Pick an agent

`/foundry-agents` is now an alias for `/foundry-start`. Follow the
`foundry-start` skill exactly, passing along any arguments the user gave.

It no longer needs the `foundry daemon`: the plugin signs the session in
through the `foundry` CLI directly (#701).
