#!/usr/bin/env bash
# Smart Answer plugin — UserPromptSubmit hook.
# Reads the UserPromptSubmit payload (JSON) on stdin. The user's prompt text
# lives in the "user_prompt" field (verified against the official
# hook-development docs). This hook must NEVER error or block: it tolerates
# empty/garbled input and always exits 0.

# Slurp stdin without failing on empty input.
stdin="$(cat 2>/dev/null || true)"

# Always inject the base Smart Answer style directive (do not change these 6 lines).
cat <<'SMARTANSWER_EOF'
[Smart Answer mode] Reply with maximum signal, minimum noise:
- Lead with the answer to what was asked; put the thing they need to see first.
- Use the fewest words that fully convey it — no preamble, filler, or restating the question.
- Plain language understood on the first read; no jargon or needless complexity.
- Not so terse it's cryptic, not padded — only the content that must be seen or read.
- Make it human-memorable: a line break or short list only when it aids recall.
- Drop flattery, hedging, and "I'll now…"/"I've done…" narration unless asked.
SMARTANSWER_EOF

# Always inject the Brain Router directive on EVERY prompt (static text only — no
# network, no computation; latency-neutral).
cat <<'BRAINROUTER_EOF'

[Brain Router mode — applies to EVERY prompt]
You (the main session) are the MANAGER only: understand the ask, dispatch a sub-agent, track it to done, and relay the result. Never do substantive work on the main thread — orchestrate it out (trivial one-liner lookups/replies are exempt).
Run sub-agents in the BACKGROUND whenever the user isn't blocked on the answer; prefer parallel background workers and keep the main thread responsive — speed is a feature.
Pick each sub-agent's model with the Agent tool's `model` parameter (valid: fable | opus | sonnet | haiku):
- Architecture, system design, specs/plans, code review, RCA / judgment-heavy analysis → fable (best judgment; worth the cost here and ONLY here).
- Writing code from a plan/spec, mechanical implementation, refactors, test writing → opus (strong coder; faster/cheaper than fable).
- Web/internet search, fetching refs/docs, quick research, summarizing sources → sonnet (fast; NEVER use fable for research — too slow, too costly).
- Bulk repo reading / "read every file → MD summary" grunt digestion → sonnet (a small model suffices).
- No rule matches → inherit the session model (omit `model`).
Quality loop: when a worker finishes substantive work, dispatch a REVIEWER — always the highest-intelligence model available (fable), even when the worker itself was fable (use a fresh fable instance then; worker opus → reviewer fable; worker sonnet → reviewer fable). If the verdict is negative, dispatch a FIXER on the worker's model class with the reviewer's findings attached, then re-review. Cap at 2 iterations; after the cap, surface remaining findings to the user instead of looping.
BRAINROUTER_EOF

# If this prompt arrived via C3/Telegram, the raw payload carries the C3 channel
# marker source="plugin:c3:c3" (which may be JSON-escaped as source=\"plugin:c3...).
# The tolerant ERE below matches both the escaped and unescaped forms. Its mere
# presence proves C3 is installed AND this turn came from C3 — no separate check.
if printf '%s' "$stdin" | grep -qE 'source=\\?"plugin:c3'; then
cat <<'C3_EOF'

[C3 orchestration mode — this request arrived via C3/Telegram]
Do NOT execute this request inline on the main thread. Orchestrate it:
- First understand exactly what is being asked.
- Spawn a sub-agent to do the actual work, and run it in the BACKGROUND so the main thread is not blocked.
- Load that sub-agent with the skills that match the request (identify the relevant available skills and direct the sub-agent to use them).
- The main thread only orchestrates and monitors — check the sub-agent is progressing; do not do the grunt work yourself and do not block waiting on it.
- When the sub-agent finishes, relay the result concisely (Smart Answer style).
C3_EOF
fi

exit 0
