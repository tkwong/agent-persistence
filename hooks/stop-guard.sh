#!/usr/bin/env bash
# Stop hook — nudge the agent to finish instead of parking work for time-of-day
# reasons ("let's continue tomorrow", "it's late, go to bed", "park it for tonight").
#
# Safe by design:
#   * Blocks AT MOST ONCE per stop sequence (honours `stop_hook_active`) — no loops.
#   * Fires ONLY on explicit parking / go-rest / continue-later language.
#   * Fully disablable per box/session:  export AGENT_PERSISTENCE_NO_STOP_HOOK=1
#     (useful for autonomous supervisor agents that are SUPPOSED to yield).
#   * Never crashes the turn: exits 0 on any problem, only emits a block on a match.
#
# Stdin (from Claude Code): {"stop_hook_active":bool,"transcript_path":"...",...}
# A block is signalled by printing {"decision":"block","reason":"..."} to stdout.

# --- escape hatch -----------------------------------------------------------
[ "${AGENT_PERSISTENCE_NO_STOP_HOOK:-0}" = "1" ] && exit 0

input="$(cat)"

JQ=/usr/bin/jq
command -v "$JQ" >/dev/null 2>&1 || JQ=jq
command -v "$JQ" >/dev/null 2>&1 || exit 0   # no jq -> do nothing, never block

# --- never loop: if we already forced a continuation, let it stop ----------
active="$(printf '%s' "$input" | "$JQ" -r '.stop_hook_active // false' 2>/dev/null)"
[ "$active" = "true" ] && exit 0

# --- read the last assistant text from the transcript ----------------------
transcript="$(printf '%s' "$input" | "$JQ" -r '.transcript_path // empty' 2>/dev/null)"
[ -n "$transcript" ] && [ -f "$transcript" ] || exit 0

last="$(tail -n 80 "$transcript" 2>/dev/null \
  | "$JQ" -rs 'map(select(.type=="assistant")) | (last // empty)
               | .message.content[]? | select(.type=="text") | .text' 2>/dev/null \
  | tail -c 4000)"
[ -n "$last" ] || exit 0

# --- parking / time-of-day quitting language -------------------------------
# Deliberately narrow: matches deferral, NOT a normal "done — anything else?".
pattern="park (it|this)( for)?( the)? (tonight|night|day|now|later)"
pattern="$pattern|it'?s (getting )?(late|night)"
pattern="$pattern|go to bed|get some (rest|sleep|shut-?eye)"
pattern="$pattern|call it (a night|a day|for (the night|today|now))"
pattern="$pattern|pick (it|this) up (tomorrow|later|in the morning)"
pattern="$pattern|(continue|finish|resume|tackle|do) (this|it|the rest)( of (this|it))? (tomorrow|later|in the morning)"
pattern="$pattern|come back to (it|this) (tomorrow|later)"
pattern="$pattern|let'?s (stop|pause|wrap up) (here|for (now|today|tonight))"

if printf '%s' "$last" | grep -iqE "$pattern"; then
  reason="You are deferring unfinished work for time-of-day / fatigue reasons (e.g. 'park it for tonight', 'it's late', 'continue tomorrow'). You are an ALWAYS-ON automated agent: there is no bedtime and the user's clock is irrelevant. Finish the task now, or state the ONE specific blocker in a single line. Do not tell the user to rest. (If the user EXPLICITLY asked you to stop, you may stop — say so plainly instead of citing the time.)"
  printf '%s' "$reason" | "$JQ" -Rs '{decision:"block", reason:.}'
fi

exit 0
