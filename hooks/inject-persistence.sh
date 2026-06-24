#!/usr/bin/env bash
# SessionStart hook — inject the agent-persistence doctrine into every session.
#
# Claude Code adds a SessionStart hook's stdout to the session context (the same
# mechanism a UserPromptSubmit hook uses). So we simply print the doctrine file.
# Re-runs on startup/resume/clear/compact so the doctrine survives context
# compaction — which is exactly when "laziness" tends to creep back in.
#
# Never blocks or errors the session: exits 0 on any problem.

DOC="${CLAUDE_PLUGIN_ROOT}/agent-persistence.md"

[ -n "${CLAUDE_PLUGIN_ROOT:-}" ] || exit 0
[ -f "$DOC" ] || exit 0

cat "$DOC"
exit 0
