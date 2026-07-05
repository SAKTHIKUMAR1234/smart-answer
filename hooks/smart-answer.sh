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
