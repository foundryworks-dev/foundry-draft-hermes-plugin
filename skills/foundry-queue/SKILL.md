---
name: foundry-queue
description: Show the Foundry/Draft agent queue — a read-only snapshot of the stories waiting to be worked, without claiming or modifying anything.
version: 0.1.0
metadata:
  hermes:
    tags: [foundry, draft, project-management, tickets]
    category: agent-workflow
---

# Show the Draft queue

Read-only. Does not claim, start, or modify any story.

The `foundry` MCP server (registered in `~/.hermes/config.yaml`) exposes
its tools under the `mcp_foundry_*` prefix — Hermes namespaces a
registered server's tools as `mcp_<server>_<tool>`.

## Steps

1. Call `mcp_foundry_queue`. It uses a `FOUNDRY_API_KEY` from the
   server's `env:` block if there is one, otherwise the agent this session
   picked with `/foundry-start`. If it reports "No Foundry agent
   selected", tell the user to run `/foundry-start`, and stop.
2. Summarize the stories that still need work (i.e. not yet finished
   or accepted): story number, type, state, points, and title — in the
   queue's priority order.
3. Stop there. To actually pick something up, the user runs
   `/foundry-work`.
