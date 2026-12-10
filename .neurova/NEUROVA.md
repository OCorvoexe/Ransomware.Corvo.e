# NEUROVA.md

This file is per-workdir memory for CyberNeurova. It's prepended to
every chat's system context, so anything you put here is visible to the
agent without needing to re-explain it.

## What lives here

- Project conventions (naming, layout, test pattern)
- Key files + entrypoints
- Build / run commands
- Known gotchas the agent should avoid
- Anything you'd otherwise have to repeat at the start of each chat

## What does NOT belong here

- Secrets, API keys, tokens (this file is not encrypted)
- Long generated dumps (the agent has tools for that)
- Notes that change every session (use the chat itself)

Edit freely. The agent can also propose updates to this file when you
say things like "add this to project memory".

## Per-tab personas (opt-in)

Drop a markdown file at `.neurova/agents/<tab>.md` (one of
`chat.md`, `code.md`, `cowork.md`, `research.md`) to override the
agent's role / voice on that surface. The file is read fresh on every
turn; live edits take effect immediately on the next message.

Examples of what to put in a persona file:

- Code:     "You are a terse senior reviewer. Prefer diffs over prose."
- Research: "You are an OSINT analyst. Always cite sources inline."

The persona is layered on top of the built-in CyberNeurova persona: it
sets a role and a voice, and it can't grant permissions.

The app asks you to read these files before they first load, and again
when one changes.
