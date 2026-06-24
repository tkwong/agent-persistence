---
name: persistence
description: Use to restate the agent-persistence doctrine on demand, or to explain how to tune/disable the Stop-hook backstop. The doctrine is also auto-injected into every session by this plugin's SessionStart hook.
---

# Agent Persistence

This plugin keeps the agent from three failure modes:

1. **Parking work for time-of-day reasons** — "it's late, go to bed", "let's
   continue tomorrow", "park it for tonight".
2. **Leaving the job half-done** — TODO stubs, placeholders, "the rest is
   similar", or claiming "done" without verifying.
3. **Silently overriding an explicit rule by assumption** — then admitting "I
   ignored the rule because I assumed it didn't apply".

The full doctrine lives in `agent-persistence.md` at the plugin root and is
injected into every session automatically (SessionStart hook). A Stop hook adds a
mechanical backstop that nudges the agent to finish instead of deferring.

## Tuning

- **Disable the Stop-hook backstop** for a box or session (e.g. an autonomous
  supervisor agent that is *supposed* to yield): `export
  AGENT_PERSISTENCE_NO_STOP_HOOK=1`. The SessionStart doctrine injection still
  applies.
- **Edit the doctrine**: change `agent-persistence.md` — it is the single source
  of truth (the SessionStart hook just prints it).
- **Adjust the quitting-phrase detector**: edit the regex in
  `hooks/stop-guard.sh`.
